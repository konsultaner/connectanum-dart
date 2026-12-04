@TestOn('vm')
// ignore_for_file: unnecessary_library_name
library router_worker_session_test;

import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:cbor/cbor.dart' as cbor;
import 'package:connectanum_core/connectanum_core.dart';
import 'package:connectanum_core/connectanum_core.dart' as wamp_core show Error;
import 'package:connectanum_core/json_serializer.dart' as json_serializer;
import 'package:connectanum_core/src/serializer/cbor/serializer.dart'
    as cbor_serializer;
import 'package:connectanum_core/src/serializer/flatbuffers/serializer.dart'
    as flatbuffers_serializer;
import 'package:connectanum_core/src/message/goodbye.dart' as goodbye_msg;
import 'package:connectanum_core/src/message/publish.dart' as publish_msg;
import 'package:connectanum_core/src/message/event.dart' as event_msg;
import 'package:connectanum_core/src/message/call.dart' as call_msg;
import 'package:connectanum_core/src/message/cancel.dart' as cancel_msg;
import 'package:connectanum_core/src/message/invocation.dart' as invocation_msg;
import 'package:connectanum_core/src/message/interrupt.dart' as interrupt_msg;
import 'package:connectanum_core/src/message/yield.dart' as yield_msg;
import 'package:connectanum_core/src/message/result.dart' as result_msg;
import 'package:connectanum_core/src/message/error.dart' as error_msg;
import 'package:connectanum_core/src/message/register.dart' as register_msg;
import 'package:connectanum_core/src/message/subscribe.dart' as subscribe_msg;
import 'package:connectanum_core/src/message/unregister.dart' as unregister_msg;
import 'package:connectanum_core/src/message/unsubscribe.dart'
    as unsubscribe_msg;
import 'package:connectanum_router/src/native/runtime.dart';
import 'package:connectanum_router/src/router/models/endpoint.dart';
import 'package:connectanum_router/src/router/models/tls_mode.dart';
import 'package:connectanum_router/src/router/router_instance.dart';
import 'package:connectanum_router/src/router/state/commands.dart';
import 'package:connectanum_router/src/router/state/session.dart';
import 'package:connectanum_router/src/router/state/snapshot.dart';
import 'package:connectanum_router/src/router/state/store.dart';
import 'package:connectanum_router/src/router/state/subscription.dart';
import 'package:test/test.dart';

part 'support/worker_publish_failure_cases.dart';

final bool _forwardNativePublishEventsEnabled = forwardNativePublishEvents;
final String? _nativePublishSkipReason = _forwardNativePublishEventsEnabled
    ? null
    : 'CONNECTANUM_FORWARD_NATIVE_PUBLISH not enabled (zero-copy publish forwarding disabled).';
const _zeroCopyPublishTag = 'zero_copy_publish';

void _sendScratchEvents(List<Object> arguments) {
  final target = arguments[0] as SendPort;
  final serializer = NativeMessageSerializer.values[arguments[1] as int];
  for (var index = 0; index < 3; index++) {
    final storage = Uint8List.fromList(
      List.generate(65544, (i) => (i + index) % 251),
    );
    final bytes = Uint8List.sublistView(storage, 3, 65539);
    final details = event_msg.EventDetails()
      ..custom['mqtt_topic'] = 'sensors/µ';
    sendWorkerMessagePayload(
      target,
      serializer,
      event_msg.Event(1, 2, details, arguments: [bytes]),
      {'index': index},
    );
    storage.fillRange(0, storage.length, 0);
  }
}

Future<List<Map>> _captureScratchFrames(
  NativeMessageSerializer serializer,
  List<AbstractMessage> messages,
) async {
  final reply = ReceivePort();
  try {
    final values = reply.take(messages.length).toList();
    for (var index = 0; index < messages.length; index++) {
      sendWorkerMessagePayload(reply.sendPort, serializer, messages[index], {
        'index': index,
      });
    }
    final frames = (await values.timeout(
      const Duration(seconds: 10),
    )).cast<Map>();
    for (final frame in frames) {
      final payload = frame['payload'];
      if (payload is TransferableTypedData) {
        frame['payload'] = payload.materialize().asUint8List();
      }
    }
    return frames;
  } finally {
    reply.close();
  }
}

void _sendSharedFlatBufferFrames(SendPort target) {
  final body = Uint8List.fromList(List.generate(65536, (i) => i % 251));
  final batch = WorkerFrameBatch(target);
  for (var recipient = 0; recipient < 4; recipient++) {
    sendWorkerMessagePayload(
      target,
      NativeMessageSerializer.flatbuffers,
      event_msg.Event(
        recipient + 1,
        19,
        event_msg.EventDetails(),
        arguments: [body],
      ),
      {'connectionId': recipient + 1},
      frameBatch: batch,
    );
  }
  batch.flush();
  body.fillRange(0, body.length, 0);
  batch.flush();
}

void _sendSharedJsonFrames(SendPort target) {
  final body = Uint8List.fromList(List.generate(65536, (i) => i % 251));
  final batch = WorkerFrameBatch(target, shareImmutableJsonBodies: true);
  for (var generation = 0; generation < 2; generation++) {
    for (var recipient = 0; recipient < 4; recipient++) {
      final details = event_msg.EventDetails(topic: 'sensors/µ/$recipient')
        ..custom['recipient'] = recipient;
      sendWorkerMessagePayload(
        target,
        NativeMessageSerializer.json,
        event_msg.Event(
          recipient + 1,
          generation + 19,
          details,
          arguments: [body],
        ),
        {'connectionId': recipient + 1},
        frameBatch: batch,
      );
    }
    batch.flush();
    body.fillRange(0, body.length, 0);
  }
  batch.flush();
}

void main() {
  test(
    'large lazy Event with another codec keeps the decoding fallback',
    () async {
      var decoded = 0;
      final text = 'a' * 32768;
      final event = event_msg.Event(17, 19, event_msg.EventDetails())
        ..setLazyPayload(
          argumentsBytes: Uint8List.fromList([
            0x81,
            0x79,
            0x80,
            0x00,
            ...List.filled(32768, 0x61),
          ]),
          argumentsDecoder: (_) {
            decoded++;
            return [text];
          },
          encoding: LazyPayloadEncoding.cbor,
        );
      final target = ReceivePort();
      try {
        final pending = target.first;
        sendWorkerMessagePayload(
          target.sendPort,
          NativeMessageSerializer.json,
          event,
          {'connectionId': 23},
        );
        final frame = await pending as Map;
        final wire = (frame['payload'] as TransferableTypedData)
            .materialize()
            .asUint8List();
        expect(json.decode(utf8.decode(wire)), [
          36,
          17,
          19,
          {},
          [text],
        ]);
        expect(decoded, 1);
        expect(frame['connectionId'], 23);
      } finally {
        target.close();
      }
    },
  );
  for (final codec in [
    NativeMessageSerializer.json,
    NativeMessageSerializer.cbor,
  ]) {
    for (final ack in [false, true]) {
      test(
        'large lazy Event snapshot preserves $codec wire and ACK=$ack',
        () async {
          final jsonArgs = ' [ "${'a' * 32768}", "\\u0061" ] ';
          const jsonKwargs = ' { "worker" : 1 } ';
          final args = codec == NativeMessageSerializer.json
              ? Uint8List.fromList(utf8.encode(jsonArgs))
              : Uint8List.fromList([
                  0x9f,
                  0x79,
                  0x80,
                  0x00,
                  ...List.filled(32768, 0x61),
                  0x61,
                  0x61,
                  0xff,
                ]);
          final kwargs = codec == NativeMessageSerializer.json
              ? Uint8List.fromList(utf8.encode(jsonKwargs))
              : Uint8List.fromList([
                  0xbf,
                  0x66,
                  ...'worker'.codeUnits,
                  0x18,
                  0x01,
                  0xff,
                ]);
          final expected = codec == NativeMessageSerializer.json
              ? utf8.encode('[36,17,19,{},$jsonArgs,$jsonKwargs]')
              : <int>[0x86, 0x18, 0x24, 0x11, 0x13, 0xa0, ...args, ...kwargs];
          final event = event_msg.Event(17, 19, event_msg.EventDetails())
            ..setLazyPayload(
              argumentsBytes: args,
              argumentsDecoder: (_) => fail('arguments decoded'),
              argumentsKeywordsBytes: kwargs,
              argumentsKeywordsDecoder: (_) => fail('keywords decoded'),
              encoding: codec == NativeMessageSerializer.json
                  ? LazyPayloadEncoding.json
                  : LazyPayloadEncoding.cbor,
            );
          final target = ReceivePort();
          final accepted = ReceivePort();
          try {
            final pending = target.first;
            sendWorkerMessagePayload(target.sendPort, codec, event, {
              'type': 'worker_send',
              'connectionId': 23,
              'listenerId': 29,
              if (ack) 'acceptedReply': accepted.sendPort,
            });
            args.fillRange(0, args.length, 0);
            kwargs.fillRange(0, kwargs.length, 0);
            final frame = await pending as Map;
            expect(frame['connectionId'], 23);
            expect(frame['listenerId'], 29);
            expect(frame['acceptedReply'], ack ? accepted.sendPort : isNull);
            expect(frame['payload'], isA<TransferableTypedData>());
            expect(
              (frame['payload'] as TransferableTypedData)
                  .materialize()
                  .asUint8List(),
              expected,
            );
            expect(event.hasLazyArguments, isTrue);
            expect(event.hasLazyArgumentsKeywords, isTrue);
          } finally {
            target.close();
            accepted.close();
          }
        },
      );
    }
  }
  test('immutable JSON batch transfers each encoded body once', () async {
    final port = ReceivePort();
    try {
      final pending = port.first;
      final body = Uint8List.fromList(List.generate(65536, (i) => i % 251));
      final batch = WorkerFrameBatch(
        port.sendPort,
        shareImmutableJsonBodies: true,
      );
      for (var recipient = 0; recipient < 4; recipient++) {
        sendWorkerMessagePayload(
          port.sendPort,
          NativeMessageSerializer.json,
          event_msg.Event(
            recipient + 1,
            19,
            event_msg.EventDetails(),
            arguments: [body],
          ),
          {'connectionId': recipient + 1},
          frameBatch: batch,
        );
      }
      batch.flush();
      body.fillRange(0, body.length, 0);
      final message = await pending.timeout(const Duration(seconds: 5)) as Map;
      expect(message['transferredJsonBodies'], isTrue);
      final frames = message['messages'] as List;
      final transferred = [
        for (final frame in frames) (frame['fragments'] as List)[1],
      ];
      expect(transferred, everyElement(isA<TransferableTypedData>()));
      expect(
        transferred.every((part) => identical(part, transferred.first)),
        isTrue,
      );
      WorkerFrameBatch.materialize(message);
      WorkerFrameBatch.materialize(message);
      final materialized = [
        for (final frame in frames)
          (frame['fragments'] as List)[1] as Uint8List,
      ];
      expect(
        materialized.every((part) => identical(part, materialized.first)),
        isTrue,
      );
      expect(
        base64.decode(ascii.decode(materialized.first)),
        List.generate(65536, (i) => i % 251),
      );
      final forwarded = ReceivePort();
      try {
        final next = forwarded.first;
        forwarded.sendPort.send(message);
        final copied = await next as Map;
        WorkerFrameBatch.materialize(copied);
        final part =
            (((copied['messages'] as List).first as Map)['fragments']
                    as List)[1]
                as Uint8List;
        expect(
          base64.decode(ascii.decode(part)),
          List.generate(65536, (i) => i % 251),
        );
      } finally {
        forwarded.close();
      }
    } finally {
      port.close();
    }
  });
  test('immutable JSON fanout shares one encoded binary body', () async {
    final port = ReceivePort();
    try {
      final received = port.take(2).toList();
      await Isolate.spawn(_sendSharedJsonFrames, port.sendPort);
      final batches = await received.timeout(const Duration(seconds: 5));
      final bodies = <Uint8List>[];
      for (var generation = 0; generation < 2; generation++) {
        final batch = batches[generation] as Map;
        WorkerFrameBatch.materialize(batch);
        expect(batch['type'], 'worker_send_batch');
        final frames = batch['messages'] as List;
        expect(frames.map((f) => f['connectionId']), [1, 2, 3, 4]);
        final expected = generation == 0
            ? List.generate(65536, (i) => i % 251)
            : List.filled(65536, 0);
        final encodedBodies = <Uint8List>[];
        for (var recipient = 0; recipient < 4; recipient++) {
          final frame = frames[recipient] as Map;
          expect(frame.containsKey('payload'), isFalse);
          final fragments = (frame['fragments'] as List).cast<Uint8List>();
          expect(fragments.length, 3);
          final encoded = fragments[1];
          expect(encoded.length, ((65536 + 2) ~/ 3) * 4);
          expect(base64.decode(ascii.decode(encoded)), expected);
          encodedBodies.add(encoded);
          final bytes = BytesBuilder(copy: false);
          fragments.forEach(bytes.add);
          final event =
              json_serializer.Serializer().deserializeFromString(
                    utf8.decode(bytes.takeBytes()),
                  )
                  as event_msg.Event;
          expect(event.subscriptionId, recipient + 1);
          expect(event.publicationId, generation + 19);
          expect(event.details.topic, 'sensors/µ/$recipient');
          expect(event.details.custom['recipient'], recipient);
          expect(event.arguments!.single, expected);
        }
        expect(
          encodedBodies.every((b) => identical(b, encodedBodies.first)),
          isTrue,
        );
        bodies.add(encodedBodies.first);
      }
      expect(identical(bodies[0], bodies[1]), isFalse);
    } finally {
      port.close();
    }
  });
  test('immutable JSON fanout retains the original byte bound', () async {
    final port = ReceivePort();
    try {
      final pending = port.take(2).toList();
      final body = Uint8List(16384);
      final batch = WorkerFrameBatch(
        port.sendPort,
        shareImmutableJsonBodies: true,
      );
      for (var index = 0; index < 60; index++) {
        sendWorkerMessagePayload(
          port.sendPort,
          NativeMessageSerializer.json,
          event_msg.Event(
            index + 1,
            19,
            event_msg.EventDetails(),
            arguments: [body],
          ),
          {'connectionId': index + 1},
          frameBatch: batch,
        );
      }
      batch.flush();
      final batches = await pending.timeout(const Duration(seconds: 5));
      final recipients = <int>[];
      for (final value in batches) {
        final event = value as Map;
        WorkerFrameBatch.materialize(event);
        expect(event['type'], 'worker_send_batch');
        final frames = event['messages'] as List;
        expect(frames.length, lessThanOrEqualTo(64));
        var bytes = 0;
        for (final frame in frames) {
          final fragments = (frame['fragments'] as List).cast<Uint8List>();
          bytes += fragments.fold<int>(0, (n, part) => n + part.length);
          final wire = BytesBuilder(copy: false);
          fragments.forEach(wire.add);
          final message =
              json_serializer.Serializer().deserializeFromString(
                    utf8.decode(wire.takeBytes()),
                  )
                  as event_msg.Event;
          recipients.add(frame['connectionId'] as int);
          expect(message.subscriptionId, frame['connectionId']);
          expect(message.arguments!.single, body);
        }
        expect(bytes, lessThanOrEqualTo(1024 * 1024));
      }
      expect(recipients, List.generate(60, (index) => index + 1));
    } finally {
      port.close();
    }
  });

  for (final fallback in [
    'control',
    'keywords',
    'lazy',
    'ppt',
    'profile',
    'oversize',
  ]) {
    test('immutable JSON fanout preserves $fallback fallback order', () async {
      final port = ReceivePort();
      final accepted = ReceivePort();
      try {
        final pending = port.take(3).toList();
        final body = Uint8List(16384);
        final batch = WorkerFrameBatch(
          port.sendPort,
          shareImmutableJsonBodies: true,
        );
        void send(
          int connection,
          AbstractMessage message, {
          bool reply = false,
        }) {
          sendWorkerMessagePayload(
            port.sendPort,
            NativeMessageSerializer.json,
            message,
            {
              'connectionId': connection,
              if (reply) 'acceptedReply': accepted.sendPort,
            },
            frameBatch: batch,
          );
        }

        send(
          1,
          event_msg.Event(1, 19, event_msg.EventDetails(), arguments: [body]),
        );
        final AbstractMessage message = switch (fallback) {
          'control' => goodbye_msg.Goodbye(null, 'wamp.close.normal'),
          'keywords' => event_msg.Event(
            2,
            20,
            event_msg.EventDetails(),
            arguments: [body],
            argumentsKeywords: {'key': 1},
          ),
          'lazy' =>
            event_msg.Event(2, 20, event_msg.EventDetails())..setLazyPayload(
              argumentsBytes: Uint8List.fromList(utf8.encode('[3]')),
              argumentsDecoder: (_) =>
                  throw StateError('unexpected materialization'),
              encoding: LazyPayloadEncoding.json,
            ),
          'ppt' => event_msg.Event(
            2,
            20,
            event_msg.EventDetails(pptScheme: 'mqtt', pptSerializer: 'cbor'),
          )..transparentBinaryPayload = body,
          'oversize' => event_msg.Event(
            2,
            20,
            event_msg.EventDetails(),
            arguments: [Uint8List((1024 * 1024 ~/ 4) * 3 + 1)],
          ),
          _ => event_msg.Event(
            2,
            20,
            event_msg.EventDetails(),
            arguments: [body],
          ),
        };
        final expectedWire = jsonDecode(
          json_serializer.Serializer().serialize(message),
        );
        send(2, message, reply: fallback == 'profile');
        // The fallback flushed the first immutable graph. Reusing the batch
        // after changing the input must not reuse its previous Base64 body.
        body.fillRange(0, body.length, 7);
        send(
          3,
          event_msg.Event(3, 21, event_msg.EventDetails(), arguments: [body]),
        );
        batch.flush();
        final outputs = await pending.timeout(const Duration(seconds: 5));
        final before = outputs[0] as Map,
            direct = outputs[1] as Map,
            after = outputs[2] as Map;
        WorkerFrameBatch.materialize(before);
        WorkerFrameBatch.materialize(after);
        expect(before['type'], 'worker_send_batch');
        expect((before['messages'] as List).single['connectionId'], 1);
        expect(direct['connectionId'], 2);
        expect(direct.containsKey('fragments'), isFalse);
        final transferred = direct['payload'];
        final bytes = transferred is TransferableTypedData
            ? transferred.materialize().asUint8List()
            : transferred as Uint8List;
        expect(
          jsonDecode(utf8.decode(bytes)),
          expectedWire,
        );
        if (fallback == 'profile') {
          expect(direct['acceptedReply'], accepted.sendPort);
        }
        expect(after['type'], 'worker_send_batch');
        final finalFrame = (after['messages'] as List).single as Map;
        expect(finalFrame['connectionId'], 3);
        final oldFragments =
            ((before['messages'] as List).single['fragments'] as List)
                .cast<Uint8List>();
        final newFragments = (finalFrame['fragments'] as List)
            .cast<Uint8List>();
        expect(
          base64.decode(ascii.decode(oldFragments[1])),
          List.filled(16384, 0),
        );
        expect(
          base64.decode(ascii.decode(newFragments[1])),
          List.filled(16384, 7),
        );
        expect(identical(oldFragments[1], newFragments[1]), isFalse);
      } finally {
        port.close();
        accepted.close();
      }
    });
  }

  test('CBOR fragment batch snapshots bytes before caller mutation', () async {
    final port = ReceivePort();
    try {
      final pending = port.first;
      final body = Uint8List.fromList(List.generate(65536, (i) => i % 251));
      final batch = WorkerFrameBatch(port.sendPort);
      sendWorkerMessagePayload(
        port.sendPort,
        NativeMessageSerializer.cbor,
        event_msg.Event(17, 19, event_msg.EventDetails(), arguments: [body]),
        {'connectionId': 23},
        frameBatch: batch,
      );
      batch.flush();
      body.fillRange(0, body.length, 0);
      final received = await pending.timeout(const Duration(seconds: 5)) as Map;
      expect(received['type'], 'worker_send_batch');
      final frame = (received['messages'] as List).single as Map;
      expect(frame['connectionId'], 23);
      expect(frame.containsKey('payload'), isFalse);
      final bytes = BytesBuilder(copy: false);
      for (final part in frame['fragments'] as List) {
        bytes.add(part as Uint8List);
      }
      final event =
          cbor_serializer.Serializer().deserialize(bytes.takeBytes())
              as event_msg.Event;
      expect(event.subscriptionId, 17);
      expect(event.publicationId, 19);
      expect(event.arguments!.single, List.generate(65536, (i) => i % 251));
    } finally {
      port.close();
    }
  });

  test('FlatBuffers fanout shares one independent binary snapshot', () async {
    final port = ReceivePort();
    try {
      final received = port.first;
      await Isolate.spawn(_sendSharedFlatBufferFrames, port.sendPort);
      final event = await received.timeout(const Duration(seconds: 5)) as Map;
      expect(event['type'], 'worker_send_batch');
      final frames = event['messages'] as List;
      expect(frames.map((f) => f['connectionId']), [1, 2, 3, 4]);
      final bodies = [
        for (final frame in frames)
          (frame['fragments'] as List).singleWhere((p) => p.length == 65536)
              as Uint8List,
      ];
      expect(bodies.every((body) => identical(body, bodies.first)), isTrue);
      expect(bodies.first, List.generate(65536, (i) => i % 251));
    } finally {
      port.close();
    }
  });

  for (final bytes in [1, 512 * 1024]) {
    test(
      'outgoing batches bound and reset ${bytes == 1 ? '64 frames' : 'one MiB'}',
      () async {
        final port = ReceivePort();
        try {
          final received = port.take(2).toList();
          final batch = WorkerFrameBatch(port.sendPort);
          final count = bytes == 1 ? 65 : 3;
          final body = Uint8List(bytes);
          for (var i = 0; i < count; i++) {
            expect(batch.add({'connectionId': i}, [body]), isTrue);
          }
          batch.flush();
          batch.flush();
          final messages = await received.timeout(const Duration(seconds: 5));
          expect(
            [
              (messages.first as Map)['messages'].length,
              (messages.last as Map)['messages'].length,
            ],
            [count - 1, 1],
          );
        } finally {
          port.close();
        }
      },
    );
  }

  for (final fallback in [
    'small',
    'oversize',
    'control',
    'profile',
    'json',
    'cbor',
    'msgpack',
    'keywords',
    'empty',
    'lazy',
    'ppt',
  ]) {
    test('outgoing batch flush preserves $fallback frame order', () async {
      final port = ReceivePort();
      final accepted = ReceivePort();
      try {
        final received = port.take(2).toList();
        final batch = WorkerFrameBatch(port.sendPort);
        final body = Uint8List(16384);
        sendWorkerMessagePayload(
          port.sendPort,
          NativeMessageSerializer.flatbuffers,
          event_msg.Event(1, 2, event_msg.EventDetails(), arguments: [body]),
          {'connectionId': 1},
          frameBatch: batch,
        );
        final AbstractMessage message = switch (fallback) {
          'small' => event_msg.Event(
            2,
            3,
            event_msg.EventDetails(),
            arguments: [Uint8List(16383)],
          ),
          'oversize' => event_msg.Event(
            2,
            3,
            event_msg.EventDetails(),
            arguments: [Uint8List(1024 * 1024 + 1)],
          ),
          'control' => goodbye_msg.Goodbye(null, 'wamp.close.normal'),
          'keywords' => event_msg.Event(
            2,
            3,
            event_msg.EventDetails(),
            arguments: [body],
            argumentsKeywords: {'key': 1},
          ),
          'empty' => event_msg.Event(2, 3, event_msg.EventDetails()),
          'lazy' =>
            event_msg.Event(2, 3, event_msg.EventDetails())..setLazyPayload(
              argumentsBytes: Uint8List.fromList([0x81, 0x40]),
              argumentsDecoder: (_) =>
                  throw StateError('unexpected materialization'),
              encoding: LazyPayloadEncoding.cbor,
            ),
          'ppt' => event_msg.Event(
            2,
            3,
            event_msg.EventDetails(pptScheme: 'mqtt', pptSerializer: 'cbor'),
          )..transparentBinaryPayload = body,
          _ => event_msg.Event(
            2,
            3,
            event_msg.EventDetails(),
            arguments: [body],
          ),
        };
        sendWorkerMessagePayload(
          port.sendPort,
          switch (fallback) {
            'json' => NativeMessageSerializer.json,
            'cbor' => NativeMessageSerializer.cbor,
            'msgpack' => NativeMessageSerializer.messagePack,
            _ => NativeMessageSerializer.flatbuffers,
          },
          message,
          {
            'connectionId': 2,
            if (fallback == 'profile') 'acceptedReply': accepted.sendPort,
          },
          frameBatch: batch,
        );
        batch.flush();
        final messages = await received.timeout(const Duration(seconds: 5));
        expect((messages.first as Map)['type'], 'worker_send_batch');
        expect((messages.first as Map)['messages'].single['connectionId'], 1);
        final Map frame;
        if (fallback == 'cbor') {
          expect((messages.last as Map)['type'], 'worker_send_batch');
          frame = ((messages.last as Map)['messages'] as List).single as Map;
          expect(frame.containsKey('payload'), isFalse);
        } else {
          frame = messages.last as Map;
          expect(frame.containsKey('fragments'), isFalse);
        }
        expect(frame['connectionId'], 2);
        final fragments = frame['fragments'] as List?;
        final payload = fragments == null
            ? frame['payload']
            : Uint8List.fromList(
                fragments.expand((part) => part as Uint8List).toList(),
              );
        expect(
          payload is TransferableTypedData
              ? payload.materialize().asUint8List()
              : payload,
          encodeMessage(
            switch (fallback) {
              'json' => NativeMessageSerializer.json,
              'cbor' => NativeMessageSerializer.cbor,
              'msgpack' => NativeMessageSerializer.messagePack,
              _ => NativeMessageSerializer.flatbuffers,
            },
            message,
          ),
        );
      } finally {
        accepted.close();
        port.close();
      }
    });
  }
  for (final serializer in [
    NativeMessageSerializer.cbor,
  ]) {
    test(
      'reused ${serializer.name} worker buffers keep each isolate snapshot',
      () async {
        final reply = ReceivePort();
        try {
          final frames = reply.take(3).toList();
          await Isolate.spawn(_sendScratchEvents, <Object>[
            reply.sendPort,
            serializer.index,
          ]);
          final values = await frames.timeout(const Duration(seconds: 10));
          for (var index = 0; index < values.length; index++) {
            final frame = values[index] as Map;
            final details = event_msg.EventDetails()
              ..custom['mqtt_topic'] = 'sensors/µ';
            final bytes = Uint8List.fromList(
              List.generate(65536, (i) => (i + index + 3) % 251),
            );
            expect(frame['index'], index);
            expect(
              frame['payload'] is TransferableTypedData
                  ? (frame['payload'] as TransferableTypedData)
                        .materialize()
                        .asUint8List()
                  : frame['payload'],
              encodeMessage(
                serializer,
                event_msg.Event(1, 2, details, arguments: [bytes]),
              ),
            );
          }
        } finally {
          reply.close();
        }
      },
    );
    test(
      '${serializer.name} scratch frame sizes never expose cached tail bytes',
      () async {
        final messages = <AbstractMessage>[
          for (final size in [
            16383,
            16384,
            65536,
            16384,
            17000,
            18000,
            19000,
            20000,
          ])
            event_msg.Event(
              1,
              2,
              event_msg.EventDetails(),
              arguments: [
                Uint8List.fromList(List.generate(size, (i) => i % 251)),
              ],
            ),
        ];
        final frames = await _captureScratchFrames(serializer, messages);
        for (var i = 0; i < messages.length; i++) {
          expect(frames[i]['payload'], encodeMessage(serializer, messages[i]));
        }
        expect(
          workerFrameScratchMetricsForTest['buffers'],
          lessThanOrEqualTo(4),
        );
        expect(
          workerFrameScratchMetricsForTest['bytes'],
          lessThanOrEqualTo(1024 * 1024),
        );
      },
    );
  }
  test(
    'worker scratch cache stays bounded and bypasses oversized frames',
    () async {
      for (final size in [300000, 310000, 320000, 330000, 340000]) {
        final message = event_msg.Event(
          1,
          2,
          event_msg.EventDetails(),
          arguments: [Uint8List(size)],
        );
        final frames = await _captureScratchFrames(
          NativeMessageSerializer.cbor,
          [message],
        );
        expect(
          frames.single['payload'],
          encodeMessage(NativeMessageSerializer.cbor, message),
        );
        expect(
          workerFrameScratchMetricsForTest['buffers'],
          lessThanOrEqualTo(4),
        );
        expect(
          workerFrameScratchMetricsForTest['bytes'],
          lessThanOrEqualTo(1024 * 1024),
        );
      }
      final before = workerFrameScratchMetricsForTest;
      final message = event_msg.Event(
        1,
        2,
        event_msg.EventDetails(),
        arguments: [Uint8List(1024 * 1024)],
      );
      final frames = await _captureScratchFrames(NativeMessageSerializer.cbor, [
        message,
      ]);
      expect(
        frames.single['payload'],
        encodeMessage(NativeMessageSerializer.cbor, message),
      );
      expect(workerFrameScratchMetricsForTest, before);
    },
  );
  test(
    'scratch sending preserves PPT, lazy, kwargs and ordinary messages',
    () async {
      final bytes = Uint8List(65536);
      final lazy = event_msg.Event(1, 2, event_msg.EventDetails())
        ..setLazyPayload(
          argumentsBytes: Uint8List.fromList([0x81, 0x40]),
          argumentsDecoder: (_) =>
              throw StateError('unexpected materialization'),
          encoding: LazyPayloadEncoding.cbor,
        );
      final messages = <AbstractMessage>[
        lazy,
        event_msg.Event(1, 2, event_msg.EventDetails()),
        event_msg.Event(1, 2, event_msg.EventDetails(), arguments: ['text']),
        event_msg.Event(
          1,
          2,
          event_msg.EventDetails(),
          arguments: [bytes],
          argumentsKeywords: {'key': 1},
        ),
        result_msg.Result(1, result_msg.ResultDetails(), arguments: [bytes]),
        event_msg.Event(
          1,
          2,
          event_msg.EventDetails(pptScheme: 'mqtt', pptSerializer: 'cbor'),
        )..transparentBinaryPayload = bytes,
      ];
      final before = workerFrameScratchMetricsForTest;
      final frames = await _captureScratchFrames(
        NativeMessageSerializer.cbor,
        messages,
      );
      for (var i = 0; i < messages.length; i++) {
        expect(
          frames[i]['payload'],
          encodeMessage(NativeMessageSerializer.cbor, messages[i]),
        );
      }
      expect(workerFrameScratchMetricsForTest, before);
      final reply = ReceivePort();
      try {
        expect(
          () => sendWorkerMessagePayload(
            reply.sendPort,
            NativeMessageSerializer.ubjson,
            event_msg.Event(1, 2, event_msg.EventDetails(), arguments: [bytes]),
            {},
          ),
          throwsUnsupportedError,
        );
      } finally {
        reply.close();
      }
    },
  );
  test('other codecs preserve owned-frame sending without caching', () async {
    for (final serializer in [
      NativeMessageSerializer.json,
      NativeMessageSerializer.messagePack,
      NativeMessageSerializer.flatbuffers,
    ]) {
      final bytes = Uint8List.fromList(List.generate(65536, (i) => i % 251));
      final message = event_msg.Event(
        1,
        2,
        event_msg.EventDetails(),
        arguments: [bytes],
      );
      final expected = encodeMessage(serializer, message);
      final before = workerFrameScratchMetricsForTest;
      final pending = _captureScratchFrames(serializer, [message]);
      bytes.fillRange(0, bytes.length, 0);
      final frames = await pending;
      final payload = frames.single['payload'];
      expect(
        payload is TransferableTypedData
            ? payload.materialize().asUint8List()
            : payload,
        expected,
      );
      expect(workerFrameScratchMetricsForTest, before);
    }
  });
  test(
    'FlatBuffers worker owns binary frames and supports control fallback',
    () {
      final codec = flatbuffers_serializer.Serializer();
      final payload = Uint8List.fromList(List.generate(65536, (i) => i % 251));
      final expected = Uint8List.fromList(payload);
      final encoded = encodeMessage(
        NativeMessageSerializer.flatbuffers,
        event_msg.Event(1, 2, event_msg.EventDetails(), arguments: [payload]),
      );
      payload.fillRange(0, payload.length, 0);
      encodeMessage(
        NativeMessageSerializer.flatbuffers,
        event_msg.Event(3, 4, event_msg.EventDetails(), arguments: [payload]),
      );
      final decoded = codec.deserialize(encoded) as event_msg.Event;
      expect(decoded.subscriptionId, 1);
      expect(decoded.publicationId, 2);
      expect(decoded.arguments, [expected]);
      final goodbye = goodbye_msg.Goodbye(null, 'wamp.close.normal');
      expect(codec.serializeFragments(goodbye), isNull);
      final control =
          codec.deserialize(
                encodeMessage(NativeMessageSerializer.flatbuffers, goodbye),
              )
              as goodbye_msg.Goodbye;
      expect(control.reason, goodbye.reason);
    },
  );
  test(
    'large JSON worker events retain exact owned bytes across later encodes',
    () {
      final payload = Uint8List.fromList(List.generate(65536, (i) => i % 251));
      final details = event_msg.EventDetails()
        ..custom['mqtt_topic'] = 'sensors/µ';
      final expected = utf8.encode(
        jsonEncode([
          36,
          1,
          2,
          {'mqtt_topic': 'sensors/µ'},
          ['\u0000${base64Encode(payload)}'],
        ]),
      );
      final encoded = encodeMessage(
        NativeMessageSerializer.json,
        event_msg.Event(1, 2, details, arguments: [payload]),
      );
      payload.fillRange(0, payload.length, 0);
      final later = encodeMessage(
        NativeMessageSerializer.json,
        event_msg.Event(3, 4, event_msg.EventDetails(), arguments: [payload]),
      );
      expect(encoded, expected);
      expect(later, isNot(equals(encoded)));
      expect(utf8.decode(encoded), utf8.decode(expected));
    },
  );
  late RouterSettings routerSettings;
  late RouterStateStore stateStore;

  setUp(() {
    routerSettings = _buildRouterSettings();
    stateStore = RouterStateStore(settings: routerSettings)..start();
  });

  tearDown(() {
    stateStore.dispose();
  });

  _workerPublishFailureCases(() => routerSettings, () => stateStore);

  group('Router worker session handling', () {
    test('connection removal closes session and cleans state', () async {
      final listener = _buildListener();
      final workerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      workerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 512;

      _openSession(
        stateStore,
        sessionId: 512,
        listener: listener,
        connectionId: 901,
      );
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      final context = realmContexts.contextFor('realm1');

      final subscriptionId = await context.addSubscription(
        sessionId: 512,
        topic: 'com.example.topic',
        matchPolicy: TopicMatchPolicy.prefix,
        details: const {},
      );
      final registrationId = await context.registerProcedure(
        sessionId: 512,
        procedure: 'com.example.proc',
        details: const {},
      );

      await Future<void>.delayed(Duration.zero);
      var snapshot = await _fetchSnapshot(stateStore.commandPort);
      expect(snapshot.sessions, hasLength(1));
      expect(
        snapshot.subscriptions.map((entry) => entry.id),
        contains(subscriptionId),
      );
      expect(
        snapshot.registrations.map((entry) => entry.registrationId),
        contains(registrationId),
      );

      final connections = <int, int>{901: listener.listenerId};
      final connectionStates = <int, WorkerConnectionState>{901: workerState};

      await handleRemoveConnectionForTest(
        connectionId: 901,
        connections: connections,
        connectionStates: connectionStates,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
      );

      await Future<void>.delayed(const Duration(milliseconds: 10));

      snapshot = await _fetchSnapshot(stateStore.commandPort);
      expect(snapshot.sessions, isEmpty);
      expect(snapshot.subscriptions, isEmpty);
      expect(snapshot.registrations, isEmpty);

      expect(workerState.sessionId, isNull);
      expect(workerState.phase, equals(HandshakePhase.aborted));
      expect(connections, isEmpty);
      expect(connectionStates, isEmpty);
    });

    test('responds to GOODBYE and closes session', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final workerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      workerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 42;

      _openSession(stateStore, sessionId: 42, listener: listener);
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      final goodbye = goodbye_msg.Goodbye(
        goodbye_msg.GoodbyeMessage('shutting down'),
        'wamp.close.system_shutdown',
      );

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: workerState,
        message: goodbye,
        connectionId: 7,
      );

      await Future<void>.delayed(Duration.zero);

      final workerSend = _extractWorkerSend(bossMessages);
      final payload = workerSend['payload'] as Uint8List;
      final frame = jsonDecode(utf8.decode(payload)) as List<dynamic>;
      expect(frame.first, equals(MessageTypes.codeGoodbye));
      expect(frame[2], equals('wamp.close.goodbye_and_out'));

      final snapshot = await _fetchSnapshot(stateStore.commandPort);
      expect(snapshot.sessions, isEmpty);
      expect(workerState.sessionId, isNull);
      expect(workerState.phase, equals(HandshakePhase.aborted));
    });

    test('server initiated GOODBYE sends system shutdown reason', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final workerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      workerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 43;

      _openSession(stateStore, sessionId: 43, listener: listener);
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );

      await initiateServerGoodbyeForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: workerState,
        connectionId: 8,
        reason: 'wamp.close.system_shutdown',
      );

      await Future<void>.delayed(Duration.zero);

      final workerSend = _extractWorkerSend(bossMessages);
      final payload = workerSend['payload'] as Uint8List;
      final frame = jsonDecode(utf8.decode(payload)) as List<dynamic>;
      expect(frame.first, equals(MessageTypes.codeGoodbye));
      expect(frame[2], equals('wamp.close.system_shutdown'));

      final snapshot = await _fetchSnapshot(stateStore.commandPort);
      expect(snapshot.sessions, isEmpty);
      expect(workerState.sessionId, isNull);
      expect(workerState.phase, equals(HandshakePhase.aborted));
    });

    test(
      'handles CANCEL killnowait by interrupting callee and notifying caller',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final callerState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        callerState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 761;
        final calleeState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        calleeState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 762;

        _openSession(
          stateStore,
          sessionId: 761,
          listener: listener,
          connectionId: 121,
        );
        _openSession(
          stateStore,
          sessionId: 762,
          listener: listener,
          connectionId: 122,
        );
        await Future<void>.delayed(Duration.zero);

        final registerReply = ReceivePort();
        stateStore.commandPort.send(
          ProcedureRegisterCommand(
            realmUri: 'realm1',
            sessionId: 762,
            procedure: 'com.example.cancelable',
            details: const {},
            replyPort: registerReply.sendPort,
          ),
        );
        await registerReply.first;
        registerReply.close();

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );
        final call = call_msg.Call(9701, 'com.example.cancelable');

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callerState,
          message: call,
          connectionId: 121,
        );
        await Future<void>.delayed(Duration.zero);

        final invocationForward = _extractForwardMessages(bossMessages);
        expect(invocationForward, hasLength(1));
        final invocationEnvelope = invocationForward.single;
        expect(invocationEnvelope['connectionId'], equals(122));
        final invocation =
            invocationEnvelope['message'] as invocation_msg.Invocation;
        final invocationId = invocation.requestId;
        bossMessages.clear();

        final cancelOptions = cancel_msg.CancelOptions()
          ..mode = cancel_msg.CancelOptions.modeKillNoWait;
        final cancel = cancel_msg.Cancel(9701, options: cancelOptions);

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callerState,
          message: cancel,
          connectionId: 121,
        );
        await Future<void>.delayed(Duration.zero);

        final interruptForward = _extractForwardMessages(bossMessages);
        expect(interruptForward, hasLength(1));
        final interruptEnvelope = interruptForward.single;
        expect(interruptEnvelope['connectionId'], equals(122));
        final interrupt =
            interruptEnvelope['message'] as interrupt_msg.Interrupt;
        expect(interrupt.requestId, equals(invocationId));
        expect(
          interrupt.options?.mode,
          equals(cancel_msg.CancelOptions.modeKillNoWait),
        );

        final workerSends = _collectWorkerSends(bossMessages);
        expect(workerSends, hasLength(1));
        final cancelFrame =
            jsonDecode(utf8.decode(workerSends.single['payload'] as Uint8List))
                as List<dynamic>;
        expect(cancelFrame.first, equals(MessageTypes.codeError));
        expect(cancelFrame[1], equals(MessageTypes.codeCall));
        expect(cancelFrame[2], equals(9701));
        expect(cancelFrame[4], equals(error_msg.Error.errorInvocationCanceled));

        final remainingInvocation = await realmContexts
            .contextFor('realm1')
            .getInvocation(invocationId);
        expect(remainingInvocation, isNull);

        bossMessages.clear();
        final lateYield = yield_msg.Yield(invocationId);

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: calleeState,
          message: lateYield,
          connectionId: 122,
        );
        await Future<void>.delayed(Duration.zero);

        final calleeError = _collectWorkerSends(bossMessages);
        expect(calleeError, hasLength(1));
        final calleeFrame =
            jsonDecode(utf8.decode(calleeError.single['payload'] as Uint8List))
                as List<dynamic>;
        expect(calleeFrame.first, equals(MessageTypes.codeError));
        expect(calleeFrame[1], equals(MessageTypes.codeInvocation));
        expect(calleeFrame[2], equals(invocationId));
        expect(calleeFrame[4], equals(wamp_core.Error.noSuchInvocation));
      },
    );

    test(
      'rejects unsupported CANCEL killall without interrupting callee',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final callerState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        callerState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 781;
        final calleeState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        calleeState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 782;

        _openSession(
          stateStore,
          sessionId: 781,
          listener: listener,
          connectionId: 141,
        );
        _openSession(
          stateStore,
          sessionId: 782,
          listener: listener,
          connectionId: 142,
        );
        await Future<void>.delayed(Duration.zero);

        final registerReply = ReceivePort();
        stateStore.commandPort.send(
          ProcedureRegisterCommand(
            realmUri: 'realm1',
            sessionId: 782,
            procedure: 'com.example.cancelable',
            details: const {},
            replyPort: registerReply.sendPort,
          ),
        );
        await registerReply.first;
        registerReply.close();

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );
        final call = call_msg.Call(9711, 'com.example.cancelable');

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callerState,
          message: call,
          connectionId: 141,
        );
        await Future<void>.delayed(Duration.zero);

        final invocationForward = _extractForwardMessages(bossMessages);
        expect(invocationForward, hasLength(1));
        final invocation =
            invocationForward.single['message'] as invocation_msg.Invocation;
        final invocationId = invocation.requestId;
        bossMessages.clear();

        final cancelOptions = cancel_msg.CancelOptions()..mode = 'killall';
        final cancel = cancel_msg.Cancel(9711, options: cancelOptions);

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callerState,
          message: cancel,
          connectionId: 141,
        );
        await Future<void>.delayed(Duration.zero);

        expect(_extractForwardMessages(bossMessages), isEmpty);
        final workerSends = _collectWorkerSends(bossMessages);
        expect(workerSends, hasLength(1));
        final cancelFrame =
            jsonDecode(utf8.decode(workerSends.single['payload'] as Uint8List))
                as List<dynamic>;
        expect(cancelFrame.first, equals(MessageTypes.codeError));
        expect(cancelFrame[1], equals(MessageTypes.codeCancel));
        expect(cancelFrame[2], equals(9711));
        expect(cancelFrame[4], equals(wamp_core.Error.invalidArgument));
        final details = cancelFrame[3] as Map<String, Object?>;
        expect(details['message'], contains('Unsupported cancel mode'));

        final remainingInvocation = await realmContexts
            .contextFor('realm1')
            .getInvocation(invocationId);
        expect(remainingInvocation, isNotNull);
      },
    );

    for (final nativeEncrypted in [false, true]) {
      test(
        'dispatches calls across workers and returns result to caller nativeEncrypted=$nativeEncrypted',
        () async {
          final bossMessages = <Map<String, Object?>>[];
          final bossPort = ReceivePort()
            ..listen((dynamic message) {
              if (message is Map<String, Object?>) {
                bossMessages.add(message);
              }
            });
          addTearDown(bossPort.close);

          final listener = _buildListener();
          final calleeState =
              createWorkerStateForTest(
                    listener: listener,
                    listenerSettings: routerSettings.listeners.first,
                  )
                  as WorkerConnectionState;
          calleeState
            ..serializer = NativeMessageSerializer.json
            ..phase = HandshakePhase.open
            ..realmUri = 'realm1'
            ..realmSettings = routerSettings.realms.first
            ..sessionId = 901;

          final callerState =
              createWorkerStateForTest(
                    listener: listener,
                    listenerSettings: routerSettings.listeners.first,
                  )
                  as WorkerConnectionState;
          callerState
            ..serializer = NativeMessageSerializer.json
            ..phase = HandshakePhase.open
            ..realmUri = 'realm1'
            ..realmSettings = routerSettings.realms.first
            ..sessionId = 902;

          _openSession(
            stateStore,
            sessionId: calleeState.sessionId!,
            listener: listener,
            connectionId: 31,
          );
          _openSession(
            stateStore,
            sessionId: callerState.sessionId!,
            listener: listener,
            connectionId: 32,
          );
          await Future<void>.delayed(Duration.zero);
          final connectionStates = <int, WorkerConnectionState>{
            31: calleeState,
            32: callerState,
          };

          final realmContexts = RealmContextCache(
            statePort: stateStore.commandPort,
          );

          final register = register_msg.Register(2101, 'com.parallel.proc');
          await handleSessionMessageForTest(
            bossPort: bossPort.sendPort,
            statePort: stateStore.commandPort,
            realmContexts: realmContexts,
            connectionStates: connectionStates,
            state: calleeState,
            message: register,
            connectionId: 31,
          );
          await Future<void>.delayed(Duration.zero);
          bossMessages.clear();

          final call = call_msg.Call(
            2102,
            'com.parallel.proc',
            arguments: ['input'],
          );
          final callIncoming = NativeIncomingMessage.test(
            serializer: NativeMessageSerializer.json,
            message: call,
            handle: 321,
            onRetain: (handle) => handle,
          );
          await handleSessionMessageForTest(
            bossPort: bossPort.sendPort,
            statePort: stateStore.commandPort,
            realmContexts: realmContexts,
            connectionStates: connectionStates,
            state: callerState,
            message: call,
            connectionId: 32,
            incomingMessage: callIncoming,
          );
          await Future<void>.delayed(Duration.zero);

          final invocationCommands = bossMessages.where(
            (message) => message['type'] == 'worker_forward_native_invocation',
          );
          expect(invocationCommands.length, equals(1));
          final invocationCommand = invocationCommands.single;
          expect(invocationCommand['connectionId'], equals(31));
          expect(invocationCommand['handle'], equals(321));
          final invocationId = invocationCommand['invocationId'] as int;
          bossMessages.clear();

          final yieldMessage = yield_msg.Yield(
            invocationId,
            arguments: ['result'],
          );
          final yieldIncoming = NativeIncomingMessage.test(
            serializer: NativeMessageSerializer.json,
            message: yieldMessage,
            handle: 322,
            onRetain: (handle) => handle,
          );
          await handleSessionMessageForTest(
            bossPort: bossPort.sendPort,
            statePort: stateStore.commandPort,
            realmContexts: realmContexts,
            connectionStates: connectionStates,
            state: calleeState,
            message: yieldMessage,
            connectionId: 31,
            incomingMessage: yieldIncoming,
          );
          await Future<void>.delayed(Duration.zero);

          final resultCommands = bossMessages.where(
            (message) => message['type'] == 'worker_forward_native_result',
          );
          expect(resultCommands.length, equals(1));
          final resultCommand = resultCommands.single;
          expect(resultCommand['connectionId'], equals(32));
          expect(resultCommand['handle'], equals(322));
          expect(resultCommand['progress'], isFalse);

          expect(
            bossMessages.where(
              (message) => message['type'] == 'worker_forward_message',
            ),
            isEmpty,
          );

          bossMessages.clear();
          if (nativeEncrypted) {
            callerState.serializer = NativeMessageSerializer.cbor;
            calleeState.serializer = NativeMessageSerializer.cbor;
          }
          final encryptedPayload = Uint8List.fromList(
            List<int>.generate(64, (index) => index),
          );
          final e2eeCall = call_msg.Call(
            2103,
            'com.parallel.proc',
            options: call_msg.CallOptions(
              pptScheme: 'wamp',
              pptSerializer: 'cbor',
              pptCipher: 'aes256gcm',
              pptKeyId: 'benchmark-key',
            ),
          );
          final encodedEncryptedArguments = Uint8List.fromList(
            cbor.cborEncode(cbor.CborValue([encryptedPayload])),
          );
          e2eeCall.setLazyPayload(
            argumentsBytes: encodedEncryptedArguments,
            argumentsDecoder: (_) => nativeEncrypted
                ? throw StateError(
                    'native encrypted forwarding must not decode',
                  )
                : [encryptedPayload],
            encoding: LazyPayloadEncoding.cbor,
          );
          final e2eeCallTakenHandles = <int>[];
          final e2eeCallIncoming = NativeIncomingMessage.test(
            serializer: nativeEncrypted
                ? NativeMessageSerializer.cbor
                : NativeMessageSerializer.json,
            message: e2eeCall,
            handle: nativeEncrypted ? 323 : 0,
            onTake: (handle) {
              e2eeCallTakenHandles.add(handle);
              return handle;
            },
          );
          await handleSessionMessageForTest(
            bossPort: bossPort.sendPort,
            statePort: stateStore.commandPort,
            realmContexts: realmContexts,
            connectionStates: connectionStates,
            state: callerState,
            message: e2eeCall,
            connectionId: 32,
            incomingMessage: e2eeCallIncoming,
          );
          await Future<void>.delayed(Duration.zero);
          final int e2eeInvocationId;
          if (nativeEncrypted) {
            expect(e2eeCallTakenHandles, [323]);
            final command = bossMessages.singleWhere(
              (message) =>
                  message['type'] == 'worker_forward_native_invocation',
            );
            expect(command['handle'], 323);
            expect(command['connectionId'], 31);
            expect(command['procedure'], 'com.parallel.proc');
            e2eeInvocationId = command['invocationId'] as int;
            expect(_extractForwardMessages(bossMessages), isEmpty);
            expect(
              e2eeCall.debugEncodedArgumentsBytes,
              same(encodedEncryptedArguments),
            );
          } else {
            expect(e2eeCallTakenHandles, isEmpty);
            expect(
              bossMessages.where(
                (message) =>
                    message['type'] == 'worker_forward_native_invocation',
              ),
              isEmpty,
            );
            final e2eeInvocation =
                _extractForwardMessages(bossMessages).single['message']
                    as invocation_msg.Invocation;
            expect(
              e2eeInvocation.toLazyPayload().packedPayloadBytes,
              orderedEquals(encryptedPayload),
            );
            e2eeInvocationId = e2eeInvocation.requestId;
          }
          bossMessages.clear();

          final e2eeYield = yield_msg.Yield(
            e2eeInvocationId,
            options: yield_msg.YieldOptions(
              pptScheme: 'wamp',
              pptSerializer: 'cbor',
              pptCipher: 'aes256gcm',
              pptKeyId: 'benchmark-key',
            ),
          );
          e2eeYield.setLazyPayload(
            argumentsBytes: encodedEncryptedArguments,
            argumentsDecoder: (_) => nativeEncrypted
                ? throw StateError(
                    'native encrypted forwarding must not decode',
                  )
                : [encryptedPayload],
            encoding: LazyPayloadEncoding.cbor,
          );
          final e2eeTakenHandles = <int>[];
          final e2eeIncoming = NativeIncomingMessage.test(
            serializer: nativeEncrypted
                ? NativeMessageSerializer.cbor
                : NativeMessageSerializer.json,
            message: e2eeYield,
            handle: nativeEncrypted ? 324 : 0,
            onTake: (handle) {
              e2eeTakenHandles.add(handle);
              return handle;
            },
          );

          await handleSessionMessageForTest(
            bossPort: bossPort.sendPort,
            statePort: stateStore.commandPort,
            realmContexts: realmContexts,
            connectionStates: connectionStates,
            state: calleeState,
            message: e2eeYield,
            connectionId: 31,
            incomingMessage: e2eeIncoming,
          );
          await Future<void>.delayed(Duration.zero);

          if (nativeEncrypted) {
            expect(e2eeTakenHandles, [324]);
            final command = bossMessages.singleWhere(
              (message) => message['type'] == 'worker_forward_native_result',
            );
            expect(command['connectionId'], 32);
            expect(command['handle'], 324);
            expect(command['requestId'], 2103);
            expect(command['progress'], isFalse);
            expect(_extractForwardMessages(bossMessages), isEmpty);
            expect(
              e2eeYield.debugEncodedArgumentsBytes,
              same(encodedEncryptedArguments),
            );
          } else {
            expect(e2eeTakenHandles, isEmpty);
            expect(
              bossMessages.where(
                (message) => message['type'] == 'worker_forward_native_result',
              ),
              isEmpty,
            );
            final e2eeForward = _extractForwardMessages(bossMessages).single;
            final e2eeResult = e2eeForward['message'] as result_msg.Result;
            expect(e2eeResult.details.pptScheme, equals('wamp'));
            expect(e2eeResult.details.pptCipher, equals('aes256gcm'));
            expect(e2eeResult.wireArguments, hasLength(1));
            expect(
              e2eeResult.toLazyPayload().packedPayloadBytes,
              orderedEquals(encryptedPayload),
            );
            final forwardedPayload = e2eeResult.wireArguments!.single;
            expect(
              forwardedPayload is TransferableTypedData
                  ? forwardedPayload.materialize().asUint8List()
                  : forwardedPayload,
              orderedEquals(encryptedPayload),
            );
            final outerSerializer = cbor_serializer.Serializer();
            final decodedE2eeResult =
                outerSerializer.deserialize(
                      outerSerializer.serialize(e2eeResult),
                    )!
                    as result_msg.Result;
            expect(decodedE2eeResult.wireArguments, hasLength(1));
            expect(
              decodedE2eeResult.wireArguments!.single,
              orderedEquals(encryptedPayload),
            );
          }
        },
      );
    }

    test(
      'reuses retained native CALL payload for exact internal lazy result',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final invocationPort = ReceivePort();
        addTearDown(invocationPort.close);
        var returnExactPayload = true;
        var malformedReply = false;
        Object? seenTransferredPayload;
        invocationPort.listen((dynamic rawMessage) {
          final message = (rawMessage as Map).cast<String, Object?>();
          seenTransferredPayload = message['lazyPayload'];
          final replyPort = message['replyPort'] as SendPort;
          if (malformedReply) {
            replyPort.send({'type': 'result', 'arguments': 'invalid'});
          } else if (returnExactPayload) {
            replyPort.send({
              'type': 'result',
              'lazyPayload': message['lazyPayload'],
            });
          } else {
            replyPort.send({
              'type': 'result',
              'arguments': const ['modified'],
            });
          }
        });

        final listener = _buildListener();
        final callerState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        callerState
          ..serializer = NativeMessageSerializer.messagePack
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 925;
        _openSession(
          stateStore,
          sessionId: 925,
          listener: listener,
          connectionId: 51,
        );
        _openSession(
          stateStore,
          sessionId: 926,
          listener: listener,
          connectionId: -1,
          internalSendPort: invocationPort.sendPort,
        );
        await Future<void>.delayed(Duration.zero);

        final registerReply = ReceivePort();
        stateStore.commandPort.send(
          ProcedureRegisterCommand(
            realmUri: 'realm1',
            sessionId: 926,
            procedure: 'com.example.native.internal.echo',
            details: const {},
            replyPort: registerReply.sendPort,
          ),
        );
        await registerReply.first;
        registerReply.close();

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );
        addTearDown(realmContexts.dispose);
        final encodedArguments = Uint8List.fromList(
          const [0x91, 0xa7, 0x70, 0x61, 0x79, 0x6c, 0x6f, 0x61, 0x64],
        );
        final releasedHandles = <int>[];
        final call = call_msg.Call(
          9201,
          'com.example.native.internal.echo',
        );
        call.setLazyPayload(
          argumentsBytes: encodedArguments,
          argumentsDecoder: (_) => const ['payload'],
          encoding: LazyPayloadEncoding.messagePack,
        );
        final incoming = NativeIncomingMessage.test(
          serializer: NativeMessageSerializer.messagePack,
          message: call,
          handle: 411,
          argumentsBytes: encodedArguments,
          onRetain: (_) => 412,
          onRelease: releasedHandles.add,
        );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callerState,
          message: call,
          connectionId: 51,
          incomingMessage: incoming,
        );
        await (() async {
          while (!bossMessages.any(
            (e) => e['type'] == 'worker_forward_native_internal_result',
          )) {
            await Future<void>.delayed(Duration.zero);
          }
        })().timeout(const Duration(seconds: 2));

        final transferred = seenTransferredPayload as Map;
        expect(transferred.values.whereType<Uint8List>(), isEmpty);
        final nativeResults = bossMessages.where(
          (message) =>
              message['type'] == 'worker_forward_native_internal_result',
        );
        expect(nativeResults, hasLength(1));
        expect(nativeResults.single['connectionId'], 51);
        expect(nativeResults.single['handle'], 412);
        expect(nativeResults.single['requestId'], 9201);
        expect(releasedHandles, isEmpty);

        bossMessages.clear();
        returnExactPayload = false;
        final fallbackCall = call_msg.Call(
          9202,
          'com.example.native.internal.echo',
        );
        fallbackCall.setLazyPayload(
          argumentsBytes: encodedArguments,
          argumentsDecoder: (_) => const ['payload'],
          encoding: LazyPayloadEncoding.messagePack,
        );
        final fallbackIncoming = NativeIncomingMessage.test(
          serializer: NativeMessageSerializer.messagePack,
          message: fallbackCall,
          handle: 413,
          argumentsBytes: encodedArguments,
          onRetain: (_) => 414,
          onRelease: releasedHandles.add,
        );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callerState,
          message: fallbackCall,
          connectionId: 51,
          incomingMessage: fallbackIncoming,
        );
        await (() async {
          while (_extractForwardMessages(bossMessages).isEmpty) {
            await Future<void>.delayed(Duration.zero);
          }
        })().timeout(const Duration(seconds: 2));

        expect(
          bossMessages.where(
            (message) =>
                message['type'] == 'worker_forward_native_internal_result',
          ),
          isEmpty,
        );
        final fallback = _extractForwardMessages(bossMessages).single;
        final fallbackResult = fallback['message'] as result_msg.Result;
        expect(fallbackResult.arguments, const ['modified']);
        expect(releasedHandles, [414]);

        malformedReply = true;
        for (final serializer in [
          NativeMessageSerializer.messagePack,
          NativeMessageSerializer.ubjson,
        ]) {
          bossMessages.clear();
          callerState.serializer = serializer;
          await handleSessionMessageForTest(
            bossPort: bossPort.sendPort,
            statePort: stateStore.commandPort,
            realmContexts: realmContexts,
            state: callerState,
            message: call_msg.Call(
              9300 + serializer.index,
              'com.example.native.internal.echo',
            ),
            connectionId: 51,
          );
          await (() async {
            while (!bossMessages.any(
              (e) => e['type'] == 'worker_send' || e.containsKey('error'),
            )) {
              await Future<void>.delayed(Duration.zero);
            }
          })().timeout(const Duration(seconds: 2));
          expect(
            bossMessages.any(
              (e) => e['type'] == 'worker_send' || e.containsKey('error'),
            ),
            isTrue,
          );
        }
      },
    );

    test('closing session removes subscriptions and registrations', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final workerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      workerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 915;

      _openSession(
        stateStore,
        sessionId: workerState.sessionId!,
        listener: listener,
        connectionId: 41,
      );
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );

      final subscribe = subscribe_msg.Subscribe(1301, 'com.cleanup.topic');
      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: workerState,
        message: subscribe,
        connectionId: 41,
      );
      await Future<void>.delayed(Duration.zero);
      bossMessages.clear();

      final register = register_msg.Register(1302, 'com.cleanup.proc');
      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: workerState,
        message: register,
        connectionId: 41,
      );
      await Future<void>.delayed(Duration.zero);
      bossMessages.clear();

      var snapshot = await _fetchSnapshot(stateStore.commandPort);
      expect(snapshot.subscriptions, hasLength(1));
      expect(snapshot.registrations, hasLength(1));

      final goodbye = goodbye_msg.Goodbye(
        goodbye_msg.GoodbyeMessage('bye'),
        'wamp.close.goodbye_and_out',
      );
      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: workerState,
        message: goodbye,
        connectionId: 41,
      );
      await Future<void>.delayed(Duration.zero);

      snapshot = await _fetchSnapshot(stateStore.commandPort);
      expect(snapshot.sessions, isEmpty);
      expect(snapshot.subscriptions, isEmpty);
      expect(snapshot.registrations, isEmpty);
    });

    test('handles CANCEL kill by waiting for callee acknowledgement', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final callerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      callerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 771;
      final calleeState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      calleeState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 772;

      _openSession(
        stateStore,
        sessionId: 771,
        listener: listener,
        connectionId: 131,
      );
      _openSession(
        stateStore,
        sessionId: 772,
        listener: listener,
        connectionId: 132,
      );
      await Future<void>.delayed(Duration.zero);

      final registerReply = ReceivePort();
      stateStore.commandPort.send(
        ProcedureRegisterCommand(
          realmUri: 'realm1',
          sessionId: 772,
          procedure: 'com.example.killable',
          details: const {},
          replyPort: registerReply.sendPort,
        ),
      );
      await registerReply.first;
      registerReply.close();

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      final call = call_msg.Call(9801, 'com.example.killable');

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: callerState,
        message: call,
        connectionId: 131,
      );
      await Future<void>.delayed(Duration.zero);

      final invocationForward = _extractForwardMessages(bossMessages);
      expect(invocationForward, hasLength(1));
      final invocationEnvelope = invocationForward.single;
      expect(invocationEnvelope['connectionId'], equals(132));
      final invocation =
          invocationEnvelope['message'] as invocation_msg.Invocation;
      final invocationId = invocation.requestId;
      bossMessages.clear();

      final cancelOptions = cancel_msg.CancelOptions()
        ..mode = cancel_msg.CancelOptions.modeKill;
      final cancel = cancel_msg.Cancel(9801, options: cancelOptions);

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: callerState,
        message: cancel,
        connectionId: 131,
      );
      await Future<void>.delayed(Duration.zero);

      final interruptForward = _extractForwardMessages(bossMessages);
      expect(interruptForward, hasLength(1));
      final interruptEnvelope = interruptForward.single;
      expect(interruptEnvelope['connectionId'], equals(132));
      final interrupt = interruptEnvelope['message'] as interrupt_msg.Interrupt;
      expect(
        interrupt.options?.mode,
        equals(cancel_msg.CancelOptions.modeKill),
      );

      final cancelAckMessages = _collectWorkerSends(bossMessages);
      expect(cancelAckMessages, isEmpty);
      bossMessages.clear();

      final cancelAckFromCallee = error_msg.Error(
        MessageTypes.codeInvocation,
        invocationId,
        const {},
        error_msg.Error.errorInvocationCanceled,
      );

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: calleeState,
        message: cancelAckFromCallee,
        connectionId: 132,
      );
      await Future<void>.delayed(Duration.zero);

      final forwarded = _extractForwardMessages(bossMessages);
      expect(forwarded, hasLength(1));
      final callerEnvelope = forwarded.single;
      expect(callerEnvelope['connectionId'], equals(131));
      final routedError = callerEnvelope['message'] as error_msg.Error;
      expect(routedError.requestTypeId, equals(MessageTypes.codeCall));
      expect(routedError.requestId, equals(9801));
      expect(
        routedError.error,
        equals(error_msg.Error.errorInvocationCanceled),
      );
    });

    test('returns no_such_invocation on CANCEL store failure', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final callerState =
          createWorkerStateForTest(
                listener: _buildListener(),
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      callerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 8801;

      final snapshot = RealmSnapshot(
        realmUri: 'realm1',
        version: 1,
        sessions: [
          SessionInfo(
            id: 8801,
            authId: null,
            authRole: null,
            roles: const {},
            workerId: 1,
            connectionId: 301,
            lastActivity: DateTime.fromMillisecondsSinceEpoch(0),
          ),
          SessionInfo(
            id: 8802,
            authId: null,
            authRole: null,
            roles: const {},
            workerId: 1,
            connectionId: 302,
            lastActivity: DateTime.fromMillisecondsSinceEpoch(0),
          ),
        ],
        subscriptions: const [],
        registrations: const [],
      );

      final context = _StateErrorRealmContext(
        realmUri: 'realm1',
        statePort: stateStore.commandPort,
        snapshot: snapshot,
        invocationId: 9901,
        registrationId: 551,
        callerRequestId: 7101,
        callerSessionId: 8801,
        calleeSessionId: 8802,
        calleeConnectionId: 302,
        allowProgress: false,
        cancelThrows: true,
        cancelFailureMessage: 'cancel failure',
      );
      final realmContexts = _StaticRealmContextCache(
        statePort: stateStore.commandPort,
        overrides: {'realm1': context},
      );

      final cancelOptions = cancel_msg.CancelOptions()
        ..mode = cancel_msg.CancelOptions.modeKill;
      final cancel = cancel_msg.Cancel(7101, options: cancelOptions);

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: callerState,
        message: cancel,
        connectionId: 301,
      );
      await Future<void>.delayed(Duration.zero);

      final workerSend = _extractWorkerSend(bossMessages);
      final payload = workerSend['payload'] as Uint8List;
      final frame = jsonDecode(utf8.decode(payload)) as List<dynamic>;
      expect(frame.first, equals(MessageTypes.codeError));
      expect(frame[1], equals(MessageTypes.codeCancel));
      expect(frame[2], equals(7101));
      expect(frame[4], equals(wamp_core.Error.noSuchInvocation));
      final details = frame[3] as Map<String, Object?>;
      expect(details['message'], contains('cancel failure'));
    });

    test(
      'uses native forwarding for yield responses when handle is present',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final callerState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        callerState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 9811;

        final calleeState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        calleeState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 9812;

        _openSession(
          stateStore,
          sessionId: 9811,
          listener: listener,
          connectionId: 141,
        );
        _openSession(
          stateStore,
          sessionId: 9812,
          listener: listener,
          connectionId: 142,
        );
        await Future<void>.delayed(Duration.zero);
        final connectionStates = <int, WorkerConnectionState>{
          141: callerState,
          142: calleeState,
        };

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          connectionStates: connectionStates,
          state: calleeState,
          message: register_msg.Register(9813, 'com.zero.result'),
          connectionId: 142,
        );
        await Future<void>.delayed(Duration.zero);
        bossMessages.clear();

        final call = call_msg.Call(
          9814,
          'com.zero.result',
          arguments: ['start'],
        );
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          connectionStates: connectionStates,
          state: callerState,
          message: call,
          connectionId: 141,
        );
        await Future<void>.delayed(Duration.zero);
        final invocationForward = _extractForwardMessages(bossMessages);
        expect(invocationForward, hasLength(1));
        final invocationMessage =
            invocationForward.single['message'] as invocation_msg.Invocation;
        final invocationId = invocationMessage.requestId;
        bossMessages.clear();

        final yieldMessage = yield_msg.Yield(
          invocationId,
          arguments: ['finished'],
        );
        final takenHandles = <int>[];
        final incoming = NativeIncomingMessage.test(
          serializer: NativeMessageSerializer.json,
          message: yieldMessage,
          handle: 105,
          onTake: (handle) {
            takenHandles.add(handle);
            return handle;
          },
        );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          connectionStates: connectionStates,
          state: calleeState,
          message: yieldMessage,
          connectionId: 142,
          incomingMessage: incoming,
        );

        await Future<void>.delayed(Duration.zero);

        final nativeCommands = bossMessages
            .where(
              (message) => message['type'] == 'worker_forward_native_result',
            )
            .toList();
        expect(takenHandles, equals([105]));
        expect(bossMessages, isNotEmpty);
        expect(nativeCommands, hasLength(1));
        expect(nativeCommands.single['handle'], equals(105));
        expect(nativeCommands.single['progress'], isFalse);
        expect(
          bossMessages.where(
            (message) => message['type'] == 'worker_forward_message',
          ),
          isEmpty,
        );
      },
    );

    test(
      'uses native forwarding for invocation errors when handle is present',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final callerState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        callerState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 9911;

        final calleeState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        calleeState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 9912;

        _openSession(
          stateStore,
          sessionId: 9911,
          listener: listener,
          connectionId: 151,
        );
        _openSession(
          stateStore,
          sessionId: 9912,
          listener: listener,
          connectionId: 152,
        );
        await Future<void>.delayed(Duration.zero);
        final connectionStates = <int, WorkerConnectionState>{
          151: callerState,
          152: calleeState,
        };

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          connectionStates: connectionStates,
          state: calleeState,
          message: register_msg.Register(9913, 'com.zero.error'),
          connectionId: 152,
        );
        await Future<void>.delayed(Duration.zero);
        bossMessages.clear();

        final call = call_msg.Call(9914, 'com.zero.error', arguments: ['call']);
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          connectionStates: connectionStates,
          state: callerState,
          message: call,
          connectionId: 151,
        );
        await Future<void>.delayed(Duration.zero);
        final invocationForward = _extractForwardMessages(bossMessages);
        expect(invocationForward, hasLength(1));
        final invocationMessage =
            invocationForward.single['message'] as invocation_msg.Invocation;
        bossMessages.clear();

        final errorMessage = error_msg.Error(
          MessageTypes.codeInvocation,
          invocationMessage.requestId,
          const {'detail': 'oops'},
          wamp_core.Error.runtimeError,
          arguments: ['fail'],
        );
        final takenHandles = <int>[];
        final incoming = NativeIncomingMessage.test(
          serializer: NativeMessageSerializer.json,
          message: errorMessage,
          handle: 115,
          onTake: (handle) {
            takenHandles.add(handle);
            return handle;
          },
        );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          connectionStates: connectionStates,
          state: calleeState,
          message: errorMessage,
          connectionId: 152,
          incomingMessage: incoming,
        );

        await Future<void>.delayed(Duration.zero);

        final nativeCommands = bossMessages
            .where(
              (message) => message['type'] == 'worker_forward_native_error',
            )
            .toList();
        expect(takenHandles, equals([115]));
        expect(bossMessages, isNotEmpty);
        expect(nativeCommands, hasLength(1));
        expect(nativeCommands.single['handle'], equals(115));
        expect(
          bossMessages.where(
            (message) => message['type'] == 'worker_forward_message',
          ),
          isEmpty,
        );
      },
    );

    test(
      'releases publish handles when boss forwarding throws',
      () async {
        final listener = _buildListener();
        final subscriberOne =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        subscriberOne
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 9901;
        final subscriberTwo =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        subscriberTwo
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 9902;
        final publisherState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        publisherState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 9903;

        _openSession(
          stateStore,
          sessionId: subscriberOne.sessionId!,
          listener: listener,
          connectionId: 71,
        );
        _openSession(
          stateStore,
          sessionId: subscriberTwo.sessionId!,
          listener: listener,
          connectionId: 72,
        );
        _openSession(
          stateStore,
          sessionId: publisherState.sessionId!,
          listener: listener,
          connectionId: 73,
        );
        await Future<void>.delayed(Duration.zero);

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );

        final setupBossMessages = <Map<String, Object?>>[];
        final setupBoss = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              setupBossMessages.add(message);
            }
          });
        addTearDown(setupBoss.close);

        await handleSessionMessageForTest(
          bossPort: setupBoss.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: subscriberOne,
          message: subscribe_msg.Subscribe(7101, 'com.throw.topic'),
          connectionId: 71,
        );
        await Future<void>.delayed(Duration.zero);
        setupBossMessages.clear();

        await handleSessionMessageForTest(
          bossPort: setupBoss.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: subscriberTwo,
          message: subscribe_msg.Subscribe(7102, 'com.throw.topic'),
          connectionId: 72,
        );
        await Future<void>.delayed(Duration.zero);
        setupBossMessages.clear();

        final takeOrder = <int>[];
        final retainOrder = <int>[];
        final releasedHandles = <int>[];
        final forwardedCommands = <Object?>[];
        final throwPort = _ThrowingSendPort(onSend: forwardedCommands.add);

        final publish =
            publish_msg.Publish(
                7103,
                'com.throw.topic',
                arguments: const ['hello'],
              )
              ..options = publish_msg.PublishOptions(
                acknowledge: false,
                discloseMe: true,
              );
        final incoming = NativeIncomingMessage.test(
          serializer: NativeMessageSerializer.json,
          message: publish,
          handle: 901,
          onTake: (handle) {
            takeOrder.add(handle);
            return handle;
          },
          onRetain: (handle) {
            final retainedHandle = handle + retainOrder.length + 1;
            retainOrder.add(retainedHandle);
            return retainedHandle;
          },
          onRelease: releasedHandles.add,
        );

        await expectLater(
          handleSessionMessageForTest(
            bossPort: throwPort,
            statePort: stateStore.commandPort,
            realmContexts: realmContexts,
            state: publisherState,
            message: publish,
            connectionId: 73,
            incomingMessage: incoming,
          ),
          throwsA(isA<StateError>()),
        );

        final nativeCommands = forwardedCommands
            .whereType<Map<String, Object?>>()
            .where(
              (command) => command['type'] == 'worker_forward_native_event',
            )
            .toList();
        final eventCommand = nativeCommands.single;
        expect(eventCommand['type'], equals('worker_forward_native_event'));
        expect(eventCommand['handle'], equals(901));
        expect(takeOrder, equals([901]));
        expect(retainOrder, equals([902]));
        expect(releasedHandles, equals([901, 902]));
      },
      tags: _zeroCopyPublishTag,
      skip: _nativePublishSkipReason,
    );

    test(
      'releases invocation handle when zero-copy boss send fails',
      () async {
        final listener = _buildListener();
        final callerState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        callerState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 12001;
        final calleeState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        calleeState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 12002;

        _openSession(
          stateStore,
          sessionId: callerState.sessionId!,
          listener: listener,
          connectionId: 81,
        );
        _openSession(
          stateStore,
          sessionId: calleeState.sessionId!,
          listener: listener,
          connectionId: 82,
        );
        await Future<void>.delayed(Duration.zero);
        final connectionStates = <int, WorkerConnectionState>{
          81: callerState,
          82: calleeState,
        };

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );
        final setupBossMessages = <Map<String, Object?>>[];
        final setupBoss = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              setupBossMessages.add(message);
            }
          });
        addTearDown(setupBoss.close);

        await handleSessionMessageForTest(
          bossPort: setupBoss.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          connectionStates: connectionStates,
          state: calleeState,
          message: register_msg.Register(12003, 'com.zero.copy.fail'),
          connectionId: 82,
        );
        await Future<void>.delayed(Duration.zero);
        setupBossMessages.clear();

        final taken = <int>[];
        final released = <int>[];
        final forwarded = <Object?>[];
        final throwingBoss = _ThrowingSendPort(onSend: forwarded.add);

        final call = call_msg.Call(
          12004,
          'com.zero.copy.fail',
          arguments: const ['payload'],
        );
        final incoming = NativeIncomingMessage.test(
          serializer: NativeMessageSerializer.json,
          message: call,
          handle: 120,
          onTake: (handle) {
            taken.add(handle);
            return handle;
          },
          onRelease: released.add,
        );

        await expectLater(
          handleSessionMessageForTest(
            bossPort: throwingBoss,
            statePort: stateStore.commandPort,
            realmContexts: realmContexts,
            connectionStates: connectionStates,
            state: callerState,
            message: call,
            connectionId: 81,
            incomingMessage: incoming,
          ),
          throwsA(isA<StateError>()),
        );

        final invocationCommands = forwarded
            .whereType<Map<String, Object?>>()
            .where(
              (command) =>
                  command['type'] == 'worker_forward_native_invocation',
            )
            .toList();
        final invocationCommand = invocationCommands.single;
        expect(
          invocationCommand['type'],
          equals('worker_forward_native_invocation'),
        );
        expect(taken, equals([120]));
        expect(released, equals([120]));
      },
      tags: _zeroCopyPublishTag,
      skip: _nativePublishSkipReason,
    );

    test('releases yield handle when boss send fails', () async {
      final listener = _buildListener();
      final callerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      callerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 13001;
      final calleeState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      calleeState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 13002;

      _openSession(
        stateStore,
        sessionId: callerState.sessionId!,
        listener: listener,
        connectionId: 83,
      );
      _openSession(
        stateStore,
        sessionId: calleeState.sessionId!,
        listener: listener,
        connectionId: 84,
      );
      await Future<void>.delayed(Duration.zero);
      final connectionStates = <int, WorkerConnectionState>{
        83: callerState,
        84: calleeState,
      };

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      final setupBossMessages = <Map<String, Object?>>[];
      final setupBoss = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            setupBossMessages.add(message);
          }
        });
      addTearDown(setupBoss.close);

      await handleSessionMessageForTest(
        bossPort: setupBoss.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        connectionStates: connectionStates,
        state: calleeState,
        message: register_msg.Register(13003, 'com.zero.copy.yield'),
        connectionId: 84,
      );
      await Future<void>.delayed(Duration.zero);
      setupBossMessages.clear();

      final call = call_msg.Call(13004, 'com.zero.copy.yield');
      await handleSessionMessageForTest(
        bossPort: setupBoss.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        connectionStates: connectionStates,
        state: callerState,
        message: call,
        connectionId: 83,
      );
      await Future<void>.delayed(Duration.zero);

      final invocationForward = setupBossMessages
          .where((message) => message['type'] == 'worker_forward_message')
          .toList();
      expect(invocationForward, hasLength(1));
      final invocation =
          invocationForward.single['message'] as invocation_msg.Invocation;
      final invocationId = invocation.requestId;
      setupBossMessages.clear();

      final taken = <int>[];
      final released = <int>[];
      final forwarded = <Object?>[];
      final throwingBoss = _ThrowingSendPort(onSend: forwarded.add);

      final yieldMessage = yield_msg.Yield(
        invocationId,
        arguments: const ['done'],
      );
      final incoming = NativeIncomingMessage.test(
        serializer: NativeMessageSerializer.json,
        message: yieldMessage,
        handle: 130,
        onTake: (handle) {
          taken.add(handle);
          return handle;
        },
        onRelease: released.add,
      );

      await expectLater(
        handleSessionMessageForTest(
          bossPort: throwingBoss,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          connectionStates: connectionStates,
          state: calleeState,
          message: yieldMessage,
          connectionId: 84,
          incomingMessage: incoming,
        ),
        throwsA(isA<StateError>()),
      );

      final resultCommand = forwarded
          .whereType<Map<String, Object?>>()
          .where((command) => command['type'] == 'worker_forward_native_result')
          .single;
      expect(resultCommand['type'], equals('worker_forward_native_result'));
      expect(taken, equals([130]));
      expect(released, equals([130]));
    });

    test('releases invocation error handle when boss send fails', () async {
      final listener = _buildListener();
      final callerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      callerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 14001;
      final calleeState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      calleeState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 14002;

      _openSession(
        stateStore,
        sessionId: callerState.sessionId!,
        listener: listener,
        connectionId: 85,
      );
      _openSession(
        stateStore,
        sessionId: calleeState.sessionId!,
        listener: listener,
        connectionId: 86,
      );
      await Future<void>.delayed(Duration.zero);
      final connectionStates = <int, WorkerConnectionState>{
        85: callerState,
        86: calleeState,
      };

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      final setupBossMessages = <Map<String, Object?>>[];
      final setupBoss = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            setupBossMessages.add(message);
          }
        });
      addTearDown(setupBoss.close);

      await handleSessionMessageForTest(
        bossPort: setupBoss.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        connectionStates: connectionStates,
        state: calleeState,
        message: register_msg.Register(14003, 'com.zero.copy.error'),
        connectionId: 86,
      );
      await Future<void>.delayed(Duration.zero);
      setupBossMessages.clear();

      final call = call_msg.Call(14004, 'com.zero.copy.error');
      await handleSessionMessageForTest(
        bossPort: setupBoss.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        connectionStates: connectionStates,
        state: callerState,
        message: call,
        connectionId: 85,
      );
      await Future<void>.delayed(Duration.zero);

      final invocationForward = setupBossMessages
          .where((message) => message['type'] == 'worker_forward_message')
          .toList();
      expect(invocationForward, hasLength(1));
      final invocation =
          invocationForward.single['message'] as invocation_msg.Invocation;
      final invocationId = invocation.requestId;
      setupBossMessages.clear();

      final taken = <int>[];
      final released = <int>[];
      final forwarded = <Object?>[];
      final throwingBoss = _ThrowingSendPort(onSend: forwarded.add);

      final errorMessage = error_msg.Error(
        MessageTypes.codeInvocation,
        invocationId,
        const {},
        'com.failure',
      );
      final incoming = NativeIncomingMessage.test(
        serializer: NativeMessageSerializer.json,
        message: errorMessage,
        handle: 140,
        onTake: (handle) {
          taken.add(handle);
          return handle;
        },
        onRelease: released.add,
      );

      await expectLater(
        handleSessionMessageForTest(
          bossPort: throwingBoss,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          connectionStates: connectionStates,
          state: calleeState,
          message: errorMessage,
          connectionId: 86,
          incomingMessage: incoming,
        ),
        throwsA(isA<StateError>()),
      );

      final errorCommand = forwarded
          .whereType<Map<String, Object?>>()
          .where((command) => command['type'] == 'worker_forward_native_error')
          .single;
      expect(errorCommand['type'], equals('worker_forward_native_error'));
      expect(taken, equals([140]));
      expect(released, equals([140]));
    });

    test('returns no_such_invocation when YIELD completion fails', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final calleeState =
          createWorkerStateForTest(
                listener: _buildListener(),
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      calleeState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 9301;

      final snapshot = RealmSnapshot(
        realmUri: 'realm1',
        version: 1,
        sessions: [
          SessionInfo(
            id: 9301,
            authId: null,
            authRole: null,
            roles: const {},
            workerId: 1,
            connectionId: 411,
            lastActivity: DateTime.fromMillisecondsSinceEpoch(0),
          ),
          SessionInfo(
            id: 9302,
            authId: null,
            authRole: null,
            roles: const {},
            workerId: 1,
            connectionId: 412,
            lastActivity: DateTime.fromMillisecondsSinceEpoch(0),
          ),
        ],
        subscriptions: const [],
        registrations: const [],
      );

      final context = _StateErrorRealmContext(
        realmUri: 'realm1',
        statePort: stateStore.commandPort,
        snapshot: snapshot,
        invocationId: 12001,
        registrationId: 901,
        callerRequestId: 12002,
        callerSessionId: 9302,
        calleeSessionId: 9301,
        calleeConnectionId: 411,
        allowProgress: false,
        completeThrows: true,
        completeFailureMessage: 'completion failure',
      );

      final realmContexts = _StaticRealmContextCache(
        statePort: stateStore.commandPort,
        overrides: {'realm1': context},
      );

      final yieldMessage = yield_msg.Yield(12001, arguments: const ['payload']);

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: calleeState,
        message: yieldMessage,
        connectionId: 411,
      );
      await Future<void>.delayed(Duration.zero);

      final workerSend = _extractWorkerSend(bossMessages);
      final payload = workerSend['payload'] as Uint8List;
      final frame = jsonDecode(utf8.decode(payload)) as List<dynamic>;
      expect(frame.first, equals(MessageTypes.codeError));
      expect(frame[1], equals(MessageTypes.codeInvocation));
      expect(frame[2], equals(12001));
      expect(frame[4], equals(wamp_core.Error.noSuchInvocation));
      final details = frame[3] as Map<String, Object?>;
      expect(details['message'], contains('completion failure'));
    });

    test(
      'returns no_such_invocation when invocation ERROR completion fails',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final calleeState =
            createWorkerStateForTest(
                  listener: _buildListener(),
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        calleeState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 9401;

        final snapshot = RealmSnapshot(
          realmUri: 'realm1',
          version: 1,
          sessions: [
            SessionInfo(
              id: 9401,
              authId: null,
              authRole: null,
              roles: const {},
              workerId: 1,
              connectionId: 421,
              lastActivity: DateTime.fromMillisecondsSinceEpoch(0),
            ),
            SessionInfo(
              id: 9402,
              authId: null,
              authRole: null,
              roles: const {},
              workerId: 1,
              connectionId: 422,
              lastActivity: DateTime.fromMillisecondsSinceEpoch(0),
            ),
          ],
          subscriptions: const [],
          registrations: const [],
        );

        final context = _StateErrorRealmContext(
          realmUri: 'realm1',
          statePort: stateStore.commandPort,
          snapshot: snapshot,
          invocationId: 13001,
          registrationId: 902,
          callerRequestId: 13002,
          callerSessionId: 9402,
          calleeSessionId: 9401,
          calleeConnectionId: 421,
          allowProgress: false,
          completeThrows: true,
          completeFailureMessage: 'error completion failure',
        );

        final realmContexts = _StaticRealmContextCache(
          statePort: stateStore.commandPort,
          overrides: {'realm1': context},
        );

        final invocationError = error_msg.Error(
          MessageTypes.codeInvocation,
          13001,
          const {},
          'com.example.failure',
        );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: calleeState,
          message: invocationError,
          connectionId: 421,
        );
        await Future<void>.delayed(Duration.zero);

        final workerSend = _extractWorkerSend(bossMessages);
        final payload = workerSend['payload'] as Uint8List;
        final frame = jsonDecode(utf8.decode(payload)) as List<dynamic>;
        expect(frame.first, equals(MessageTypes.codeError));
        expect(frame[1], equals(MessageTypes.codeInvocation));
        expect(frame[2], equals(13001));
        expect(frame[4], equals(wamp_core.Error.noSuchInvocation));
        final details = frame[3] as Map<String, Object?>;
        expect(details['message'], contains('error completion failure'));
      },
    );

    test(
      'releases unsent publish handles when native boss sends fail',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final subscriberOne =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        subscriberOne
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 12101;
        final subscriberTwo =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        subscriberTwo
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 12102;
        final publisherState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        publisherState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 12103;

        _openSession(
          stateStore,
          sessionId: subscriberOne.sessionId!,
          listener: listener,
          connectionId: 121,
        );
        _openSession(
          stateStore,
          sessionId: subscriberTwo.sessionId!,
          listener: listener,
          connectionId: 122,
        );
        _openSession(
          stateStore,
          sessionId: publisherState.sessionId!,
          listener: listener,
          connectionId: 123,
        );
        await Future<void>.delayed(Duration.zero);

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: subscriberOne,
          message: subscribe_msg.Subscribe(12101, 'com.partial.fail'),
          connectionId: 121,
        );
        await Future<void>.delayed(Duration.zero);
        bossMessages.clear();

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: subscriberTwo,
          message: subscribe_msg.Subscribe(12102, 'com.partial.fail'),
          connectionId: 122,
        );
        await Future<void>.delayed(Duration.zero);
        bossMessages.clear();

        final forwarded = <Object?>[];
        final throwingBoss = _FailAfterNSendPort(
          failOnSendNumber: 3,
          onSend: forwarded.add,
        );

        final publish =
            publish_msg.Publish(
                12103,
                'com.partial.fail',
                arguments: const ['payload'],
              )
              ..options = publish_msg.PublishOptions(
                acknowledge: false,
                discloseMe: true,
              );

        final takenHandles = <int>[];
        final retainedHandles = <int>[];
        final releasedHandles = <int>[];
        final incoming = NativeIncomingMessage.test(
          serializer: NativeMessageSerializer.json,
          message: publish,
          handle: 950,
          onTake: (handle) {
            takenHandles.add(handle);
            return handle;
          },
          onRetain: (handle) {
            final retainedHandle = handle + 1;
            retainedHandles.add(retainedHandle);
            return retainedHandle;
          },
          onRelease: releasedHandles.add,
        );

        await expectLater(
          handleSessionMessageForTest(
            bossPort: throwingBoss,
            statePort: stateStore.commandPort,
            realmContexts: realmContexts,
            state: publisherState,
            message: publish,
            connectionId: 123,
            incomingMessage: incoming,
          ),
          throwsA(isA<StateError>()),
        );

        final nativeCommands = forwarded
            .whereType<Map<String, Object?>>()
            .where(
              (command) => command['type'] == 'worker_forward_native_event',
            )
            .toList();
        expect(nativeCommands, hasLength(2));
        expect(nativeCommands.first['handle'], equals(950));
        expect(nativeCommands.last['handle'], equals(951));
        expect(takenHandles, equals([950]));
        expect(retainedHandles, equals([951]));
        expect(releasedHandles, equals([951]));

        final firstForwarded = <Object?>[];
        final firstThrowingBoss = _FailAfterNSendPort(
          // The routed diagnostic is the first send; fail the first native
          // command after ownership has moved out of the incoming message.
          failOnSendNumber: 2,
          onSend: firstForwarded.add,
        );
        final firstReleasedHandles = <int>[];
        final firstIncoming = NativeIncomingMessage.test(
          serializer: NativeMessageSerializer.json,
          message: publish,
          handle: 960,
          onTake: (handle) => handle,
          onRetain: (handle) => handle + 1,
          onRelease: firstReleasedHandles.add,
        );

        await expectLater(
          handleSessionMessageForTest(
            bossPort: firstThrowingBoss,
            statePort: stateStore.commandPort,
            realmContexts: realmContexts,
            state: publisherState,
            message: publish,
            connectionId: 123,
            incomingMessage: firstIncoming,
          ),
          throwsA(isA<StateError>()),
        );
        expect(
          firstForwarded.whereType<Map<String, Object?>>().where(
            (command) => command['type'] == 'worker_forward_native_event',
          ),
          hasLength(1),
        );
        expect(firstReleasedHandles, equals([960, 961]));
      },
      tags: _zeroCopyPublishTag,
      skip: _nativePublishSkipReason,
    );

    test('handles SUBSCRIBE by registering subscription', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final workerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      workerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 21;

      _openSession(stateStore, sessionId: 21, listener: listener);
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      final subscribe = subscribe_msg.Subscribe(1001, 'com.myapp.topic');
      subscribe.options = subscribe_msg.SubscribeOptions(
        match: subscribe_msg.SubscribeOptions.matchPrefix,
      );

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: workerState,
        message: subscribe,
        connectionId: 11,
      );
      await Future<void>.delayed(Duration.zero);

      final workerSend = _extractWorkerSend(bossMessages);
      final payload = workerSend['payload'] as Uint8List;
      final frame = jsonDecode(utf8.decode(payload)) as List<dynamic>;
      expect(frame.first, equals(MessageTypes.codeSubscribed));
      expect(frame[1], equals(1001));
      final subscriptionId = frame[2] as int;
      expect(subscriptionId, isPositive);

      final snapshot = await _fetchSnapshot(stateStore.commandPort);
      expect(snapshot.subscriptions, hasLength(1));
      expect(snapshot.subscriptions.single.id, equals(subscriptionId));
    });

    test('accepts prefix SUBSCRIBE topics ending with a dot', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final workerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      workerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 27;

      _openSession(stateStore, sessionId: 27, listener: listener);
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      final subscribe = subscribe_msg.Subscribe(
        1011,
        'com.myapp.service.',
        options: subscribe_msg.SubscribeOptions(
          match: subscribe_msg.SubscribeOptions.matchPrefix,
        ),
      );

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: workerState,
        message: subscribe,
        connectionId: 12,
      );
      await Future<void>.delayed(Duration.zero);

      final workerSend = _extractWorkerSend(bossMessages);
      final payload = workerSend['payload'] as Uint8List;
      final frame = jsonDecode(utf8.decode(payload)) as List<dynamic>;
      expect(frame.first, equals(MessageTypes.codeSubscribed));
      expect(frame[1], equals(1011));
    });

    test('returns error when SUBSCRIBE uses invalid URI', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final workerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      workerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 311;

      _openSession(stateStore, sessionId: 311, listener: listener);
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      final subscribe = subscribe_msg.Subscribe(4101, 'invalid uri spaces');

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: workerState,
        message: subscribe,
        connectionId: 44,
      );
      await Future<void>.delayed(Duration.zero);

      final workerSend = _extractWorkerSend(bossMessages);
      final payload = workerSend['payload'] as Uint8List;
      final frame = jsonDecode(utf8.decode(payload)) as List<dynamic>;
      expect(frame.first, equals(MessageTypes.codeError));
      expect(frame[1], equals(MessageTypes.codeSubscribe));
      expect(frame[2], equals(4101));
      expect(frame[4], equals(wamp_core.Error.errorInvalidUri));
    });

    test('rejects wildcard SUBSCRIBE using asterisk segments', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final workerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      workerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 312;

      _openSession(stateStore, sessionId: 312, listener: listener);
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      final subscribeOptions = subscribe_msg.SubscribeOptions();
      subscribeOptions.match = 'wildcard';
      final subscribe = subscribe_msg.Subscribe(4102, 'com.*.topic')
        ..options = subscribeOptions;

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: workerState,
        message: subscribe,
        connectionId: 45,
      );
      await Future<void>.delayed(Duration.zero);

      final workerSend = _extractWorkerSend(bossMessages);
      final payload = workerSend['payload'] as Uint8List;
      final frame = jsonDecode(utf8.decode(payload)) as List<dynamic>;
      expect(frame.first, equals(MessageTypes.codeError));
      expect(frame[1], equals(MessageTypes.codeSubscribe));
      expect(frame[2], equals(4102));
      expect(frame[4], equals(wamp_core.Error.errorInvalidUri));
    });

    test('returns error when SUBSCRIBE references unknown session', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final workerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      workerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 512;

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      final subscribe = subscribe_msg.Subscribe(5101, 'com.missing.session');

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: workerState,
        message: subscribe,
        connectionId: 45,
      );
      await Future<void>.delayed(Duration.zero);

      final workerSend = _extractWorkerSend(bossMessages);
      final payload = workerSend['payload'] as Uint8List;
      final frame = jsonDecode(utf8.decode(payload)) as List<dynamic>;
      expect(frame.first, equals(MessageTypes.codeError));
      expect(frame[1], equals(MessageTypes.codeSubscribe));
      expect(frame[2], equals(5101));
      expect(frame[4], equals(wamp_core.Error.noSuchSession));
      final details = frame[3] as Map<String, Object?>;
      expect(details['message'], contains('Session 512 not found'));
    });

    test('ignores Heartbeat session messages', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final workerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      workerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 512;

      _openSession(stateStore, sessionId: 512, listener: listener);
      await Future<void>.delayed(Duration.zero);

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: RealmContextCache(statePort: stateStore.commandPort),
        state: workerState,
        message: Heartbeat(details: const {'mode': 'ping'}, ping: 1),
        connectionId: 45,
      );
      await Future<void>.delayed(Duration.zero);

      expect(bossMessages, isEmpty);
    });

    test(
      'responds to UnknownMessage with a generic not_supported error',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final workerState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        workerState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 777;

        _openSession(stateStore, sessionId: 777, listener: listener);
        await Future<void>.delayed(Duration.zero);

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: RealmContextCache(statePort: stateStore.commandPort),
          state: workerState,
          message: UnknownMessage(
            777,
            fields: const [
              91,
              {'trace': 'edge'},
            ],
          ),
          connectionId: 45,
        );
        await Future<void>.delayed(Duration.zero);

        final workerSend = _extractWorkerSend(bossMessages);
        final payload = workerSend['payload'] as Uint8List;
        final frame = jsonDecode(utf8.decode(payload)) as List<dynamic>;
        expect(frame.first, equals(MessageTypes.codeError));
        expect(frame[1], equals(777));
        expect(frame[2], equals(91));
        expect(frame[4], equals('wamp.error.not_supported'));
      },
    );

    test('handles REGISTER by registering procedure', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final workerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      workerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 77;

      _openSession(stateStore, sessionId: 77, listener: listener);
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      final register = register_msg.Register(2001, 'com.myapp.procedure');
      register.options = register_msg.RegisterOptions(
        match: register_msg.RegisterOptions.matchPrefix,
        discloseCaller: true,
      );

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: workerState,
        message: register,
        connectionId: 14,
      );
      await Future<void>.delayed(Duration.zero);

      final workerSend = _extractWorkerSend(bossMessages);
      final payload = workerSend['payload'] as Uint8List;
      final frame = jsonDecode(utf8.decode(payload)) as List<dynamic>;
      expect(frame.first, equals(MessageTypes.codeRegistered));
      expect(frame[1], equals(2001));
      final registrationId = frame[2] as int;
      expect(registrationId, isPositive);

      final snapshot = await _fetchSnapshot(stateStore.commandPort);
      expect(snapshot.registrations, hasLength(1));
      expect(
        snapshot.registrations.single.registrationId,
        equals(registrationId),
      );
    });

    test('accepts prefix REGISTER procedures ending with a dot', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final workerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      workerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 78;

      _openSession(stateStore, sessionId: 78, listener: listener);
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      final register = register_msg.Register(
        2002,
        'com.myapp.services.',
        options: register_msg.RegisterOptions(
          match: register_msg.RegisterOptions.matchPrefix,
        ),
      );

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: workerState,
        message: register,
        connectionId: 15,
      );
      await Future<void>.delayed(Duration.zero);

      final workerSend = _extractWorkerSend(bossMessages);
      final payload = workerSend['payload'] as Uint8List;
      final frame = jsonDecode(utf8.decode(payload)) as List<dynamic>;
      expect(frame.first, equals(MessageTypes.codeRegistered));
      expect(frame[1], equals(2002));
    });

    test('routes CALL to prefix registration ending with a dot', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final calleeState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      calleeState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 801;

      final callerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      callerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 802;

      _openSession(
        stateStore,
        sessionId: calleeState.sessionId!,
        listener: listener,
        connectionId: 161,
      );
      _openSession(
        stateStore,
        sessionId: callerState.sessionId!,
        listener: listener,
        connectionId: 162,
      );
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      final register = register_msg.Register(
        3001,
        'com.services.',
        options: register_msg.RegisterOptions(
          match: register_msg.RegisterOptions.matchPrefix,
        ),
      );

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: calleeState,
        message: register,
        connectionId: 161,
      );
      await Future<void>.delayed(Duration.zero);
      bossMessages.clear();

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: callerState,
        message: call_msg.Call(3002, 'com.services.health'),
        connectionId: 162,
      );
      await Future<void>.delayed(Duration.zero);

      final forwards = _extractForwardMessages(bossMessages);
      expect(forwards, hasLength(1));
      final forward = forwards.single;
      expect(forward['connectionId'], equals(161));
      final invocation = forward['message'] as invocation_msg.Invocation;
      expect(invocation.details.procedure, equals('com.services.health'));
    });

    test('returns error when REGISTER uses invalid URI', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final workerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      workerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 207;

      _openSession(stateStore, sessionId: 207, listener: listener);
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );

      final register = register_msg.Register(2201, 'invalid procedure uri');

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: workerState,
        message: register,
        connectionId: 26,
      );
      await Future<void>.delayed(Duration.zero);

      final workerSend = _extractWorkerSend(bossMessages);
      final payload = workerSend['payload'] as Uint8List;
      final frame = jsonDecode(utf8.decode(payload)) as List<dynamic>;
      expect(frame.first, equals(MessageTypes.codeError));
      expect(frame[1], equals(MessageTypes.codeRegister));
      expect(frame[2], equals(2201));
      expect(frame[4], equals(wamp_core.Error.errorInvalidUri));
    });

    test('returns error when CALL targets missing procedure', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final callerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      callerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 701;

      _openSession(stateStore, sessionId: 701, listener: listener);
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );

      final call = call_msg.Call(4102, 'com.missing.proc');

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: callerState,
        message: call,
        connectionId: 45,
      );
      await Future<void>.delayed(Duration.zero);

      final workerSend = _extractWorkerSend(bossMessages);
      final payload = workerSend['payload'] as Uint8List;
      final frame = jsonDecode(utf8.decode(payload)) as List<dynamic>;
      expect(frame.first, equals(MessageTypes.codeError));
      expect(frame[1], equals(MessageTypes.codeCall));
      expect(frame[2], equals(4102));
      expect(frame[4], equals(wamp_core.Error.noSuchProcedure));
    });

    test('serves standard WAMP meta procedure calls directly', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final callerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      callerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 702;

      _openSession(
        stateStore,
        sessionId: 702,
        listener: listener,
        connectionId: 46,
      );
      await Future<void>.delayed(Duration.zero);

      final registerReply = ReceivePort();
      stateStore.commandPort.send(
        ProcedureRegisterCommand(
          realmUri: 'realm1',
          sessionId: 702,
          procedure: 'com.direct.meta.proc',
          details: const {},
          replyPort: registerReply.sendPort,
        ),
      );
      final registrationId = await registerReply.first as int;
      registerReply.close();

      final subscribeReply = ReceivePort();
      stateStore.commandPort.send(
        SubscriptionAddCommand(
          realmUri: 'realm1',
          sessionId: 702,
          topic: 'com.direct.meta.topic',
          matchPolicy: TopicMatchPolicy.exact,
          details: const {},
          replyPort: subscribeReply.sendPort,
        ),
      );
      final subscriptionId = await subscribeReply.first as int;
      subscribeReply.close();

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      addTearDown(realmContexts.dispose);

      Future<List<dynamic>> callMeta(call_msg.Call call) async {
        bossMessages.clear();
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callerState,
          message: call,
          connectionId: 46,
        );
        await Future<void>.delayed(Duration.zero);
        final workerSend = _extractWorkerSend(bossMessages);
        return jsonDecode(utf8.decode(workerSend['payload'] as Uint8List))
            as List<dynamic>;
      }

      final sessionCount = await callMeta(
        call_msg.Call(4201, 'wamp.session.count'),
      );
      expect(sessionCount.first, equals(MessageTypes.codeResult));
      expect(sessionCount[1], equals(4201));
      expect(sessionCount[3], equals([1]));

      final sessionList = await callMeta(
        call_msg.Call(4202, 'wamp.session.list'),
      );
      expect(
        sessionList[3],
        equals([
          [702],
        ]),
      );

      final sessionGet = await callMeta(
        call_msg.Call(4203, 'wamp.session.get', arguments: [702]),
      );
      expect(
        ((sessionGet[3] as List).single as Map<String, Object?>)['session'],
        equals(702),
      );

      final registrationList = await callMeta(
        call_msg.Call(4204, 'wamp.registration.list'),
      );
      expect(
        ((registrationList[3] as List).single as Map<String, Object?>)['exact'],
        contains(registrationId),
      );

      final registrationLookup = await callMeta(
        call_msg.Call(
          4205,
          'wamp.registration.lookup',
          argumentsKeywords: const {
            'procedure': 'com.direct.meta.proc',
            'match': 'exact',
          },
        ),
      );
      expect(registrationLookup[3], equals([registrationId]));

      final registrationMatch = await callMeta(
        call_msg.Call(
          4206,
          'wamp.registration.match',
          arguments: const ['com.direct.meta.proc'],
        ),
      );
      expect(registrationMatch[3], equals([registrationId]));

      final registrationGet = await callMeta(
        call_msg.Call(
          4207,
          'wamp.registration.get',
          arguments: [registrationId],
        ),
      );
      expect(
        ((registrationGet[3] as List).single as Map<String, Object?>)['uri'],
        equals('com.direct.meta.proc'),
      );
      expect(
        ((registrationGet[3] as List).single
            as Map<String, Object?>)['created'],
        isA<String>(),
      );

      final callees = await callMeta(
        call_msg.Call(
          4208,
          'wamp.registration.list_callees',
          arguments: [registrationId],
        ),
      );
      expect(
        callees[3],
        equals([
          [702],
        ]),
      );

      final calleeCount = await callMeta(
        call_msg.Call(
          4209,
          'wamp.registration.count_callees',
          arguments: [registrationId],
        ),
      );
      expect(calleeCount[3], equals([1]));

      final subscriptionList = await callMeta(
        call_msg.Call(4210, 'wamp.subscription.list'),
      );
      expect(
        ((subscriptionList[3] as List).single as Map<String, Object?>)['exact'],
        contains(subscriptionId),
      );

      final subscriptionLookup = await callMeta(
        call_msg.Call(
          4211,
          'wamp.subscription.lookup',
          argumentsKeywords: const {
            'topic': 'com.direct.meta.topic',
            'match': 'exact',
          },
        ),
      );
      expect(subscriptionLookup[3], equals([subscriptionId]));

      final subscriptionMatch = await callMeta(
        call_msg.Call(
          4212,
          'wamp.subscription.match',
          arguments: const ['com.direct.meta.topic'],
        ),
      );
      expect(
        subscriptionMatch[3],
        equals([
          [subscriptionId],
        ]),
      );

      final subscriptionGet = await callMeta(
        call_msg.Call(
          4213,
          'wamp.subscription.get',
          arguments: [subscriptionId],
        ),
      );
      expect(
        ((subscriptionGet[3] as List).single as Map<String, Object?>)['uri'],
        equals('com.direct.meta.topic'),
      );
      expect(
        ((subscriptionGet[3] as List).single
            as Map<String, Object?>)['created'],
        isA<String>(),
      );

      final subscribers = await callMeta(
        call_msg.Call(
          4214,
          'wamp.subscription.list_subscribers',
          arguments: [subscriptionId],
        ),
      );
      expect(
        subscribers[3],
        equals([
          [702],
        ]),
      );

      final subscriberCount = await callMeta(
        call_msg.Call(
          4215,
          'wamp.subscription.count_subscribers',
          arguments: [subscriptionId],
        ),
      );
      expect(subscriberCount[3], equals([1]));
    });

    test('rejects second REGISTER for non-shared procedure', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final firstState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      firstState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 601;

      final secondState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      secondState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 602;

      _openSession(stateStore, sessionId: 601, listener: listener);
      _openSession(stateStore, sessionId: 602, listener: listener);
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: firstState,
        message: register_msg.Register(6301, 'com.demo.proc'),
        connectionId: 31,
      );
      await Future<void>.delayed(Duration.zero);
      bossMessages.clear();

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: secondState,
        message: register_msg.Register(6302, 'com.demo.proc'),
        connectionId: 32,
      );
      await Future<void>.delayed(Duration.zero);

      final workerSend = _extractWorkerSend(bossMessages);
      final frame =
          jsonDecode(utf8.decode(workerSend['payload'] as Uint8List))
              as List<dynamic>;
      expect(frame.first, equals(MessageTypes.codeError));
      expect(frame[1], equals(MessageTypes.codeRegister));
      expect(frame[2], equals(6302));
      expect(frame[4], equals(wamp_core.Error.procedureAlreadyExists));
    });

    test('round-robin registrations alternate callees', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final calleeOne =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      calleeOne
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 703;

      final calleeTwo =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      calleeTwo
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 704;

      final callerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      callerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 705;

      _openSession(
        stateStore,
        sessionId: 703,
        listener: listener,
        connectionId: 41,
      );
      _openSession(
        stateStore,
        sessionId: 704,
        listener: listener,
        connectionId: 42,
      );
      _openSession(
        stateStore,
        sessionId: 705,
        listener: listener,
        connectionId: 43,
      );
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      final roundRobinOptions = register_msg.RegisterOptions(
        invoke: register_msg.RegisterOptions.invocationPolicyRoundRobin,
      );

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: calleeOne,
        message: register_msg.Register(
          6401,
          'com.shared.proc',
          options: roundRobinOptions,
        ),
        connectionId: 41,
      );
      await Future<void>.delayed(Duration.zero);
      bossMessages.clear();

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: calleeTwo,
        message: register_msg.Register(
          6402,
          'com.shared.proc',
          options: roundRobinOptions,
        ),
        connectionId: 42,
      );
      await Future<void>.delayed(Duration.zero);
      bossMessages.clear();

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: callerState,
        message: call_msg.Call(8401, 'com.shared.proc'),
        connectionId: 43,
      );
      await Future<void>.delayed(Duration.zero);

      var forwards = _extractForwardMessages(bossMessages);
      expect(forwards, hasLength(1));
      expect(forwards.single['connectionId'], equals(41));
      var invocation = forwards.single['message'] as invocation_msg.Invocation;
      final invocationIdFirst = invocation.requestId;
      bossMessages.clear();

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: calleeOne,
        message: yield_msg.Yield(invocationIdFirst),
        connectionId: 41,
      );
      await Future<void>.delayed(Duration.zero);
      bossMessages.clear();

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: callerState,
        message: call_msg.Call(8402, 'com.shared.proc'),
        connectionId: 43,
      );
      await Future<void>.delayed(Duration.zero);

      forwards = _extractForwardMessages(bossMessages);
      expect(forwards, hasLength(1));
      expect(forwards.single['connectionId'], equals(42));
      invocation = forwards.single['message'] as invocation_msg.Invocation;
      final invocationIdSecond = invocation.requestId;
      bossMessages.clear();

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: calleeTwo,
        message: yield_msg.Yield(invocationIdSecond),
        connectionId: 42,
      );
      await Future<void>.delayed(Duration.zero);
    });

    test(
      'uses native forwarding for invocations when handle is present',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final callerState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        callerState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 801;

        final calleeState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        calleeState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 802;

        _openSession(
          stateStore,
          sessionId: 801,
          listener: listener,
          connectionId: 21,
          authId: 'caller-native',
          authRole: 'operator',
        );
        _openSession(
          stateStore,
          sessionId: 802,
          listener: listener,
          connectionId: 22,
        );
        await Future<void>.delayed(Duration.zero);
        final connectionStates = <int, WorkerConnectionState>{
          21: callerState,
          22: calleeState,
        };

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );

        final register = register_msg.Register(7001, 'com.zero.proc')
          ..options = register_msg.RegisterOptions(discloseCaller: true);
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          connectionStates: connectionStates,
          state: calleeState,
          message: register,
          connectionId: 22,
        );
        await Future<void>.delayed(Duration.zero);
        bossMessages.clear();

        final call = call_msg.Call(8001, 'com.zero.proc', arguments: ['arg']);
        final takenHandles = <int>[];
        final incoming = NativeIncomingMessage.test(
          serializer: NativeMessageSerializer.json,
          message: call,
          handle: 88,
          onTake: (handle) {
            takenHandles.add(handle);
            return handle;
          },
        );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          connectionStates: connectionStates,
          state: callerState,
          message: call,
          connectionId: 21,
          incomingMessage: incoming,
        );

        await Future<void>.delayed(Duration.zero);

        final nativeCommands = bossMessages
            .where(
              (message) =>
                  message['type'] == 'worker_forward_native_invocation',
            )
            .toList();
        expect(nativeCommands, hasLength(1));
        final nativeCommand = nativeCommands.single;
        expect(nativeCommand['handle'], equals(88));
        expect(nativeCommand['callerSessionId'], equals(801));
        expect(nativeCommand['callerAuthId'], equals('caller-native'));
        expect(nativeCommand['callerAuthRole'], equals('operator'));
        expect(takenHandles, equals([88]));
        expect(
          bossMessages.where(
            (message) => message['type'] == 'worker_forward_message',
          ),
          isEmpty,
        );
      },
    );

    test(
      'uses native forwarding for complete E2EE progressive chunks',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final callerState =
            createWorkerStateForTest(
                    listener: listener,
                    listenerSettings: routerSettings.listeners.first,
                  )
                  as WorkerConnectionState
              ..serializer = NativeMessageSerializer.cbor
              ..phase = HandshakePhase.open
              ..realmUri = 'realm1'
              ..realmSettings = routerSettings.realms.first
              ..sessionId = 821;
        final calleeState =
            createWorkerStateForTest(
                    listener: listener,
                    listenerSettings: routerSettings.listeners.first,
                  )
                  as WorkerConnectionState
              ..serializer = NativeMessageSerializer.cbor
              ..phase = HandshakePhase.open
              ..realmUri = 'realm1'
              ..realmSettings = routerSettings.realms.first
              ..sessionId = 822;
        _openSession(
          stateStore,
          sessionId: 821,
          listener: listener,
          connectionId: 41,
        );
        _openSession(
          stateStore,
          sessionId: 822,
          listener: listener,
          connectionId: 42,
        );
        await Future<void>.delayed(Duration.zero);
        final connectionStates = <int, WorkerConnectionState>{
          41: callerState,
          42: calleeState,
        };
        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );
        addTearDown(realmContexts.dispose);

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          connectionStates: connectionStates,
          state: calleeState,
          message: register_msg.Register(7201, 'com.native.upload'),
          connectionId: 42,
        );
        await Future<void>.delayed(Duration.zero);
        bossMessages.clear();

        final takenHandles = <int>[];
        Future<Map<String, Object?>> sendChunk({
          required bool progress,
          required int handle,
        }) async {
          final call = call_msg.Call(
            8201,
            'com.native.upload',
            options: call_msg.CallOptions(
              progress: progress,
              pptScheme: 'wamp',
              pptSerializer: 'cbor',
              pptCipher: 'aes256gcm',
              pptKeyId: 'upload-key',
            ),
            arguments: [Uint8List(32)],
          );
          final incoming = NativeIncomingMessage.test(
            serializer: NativeMessageSerializer.cbor,
            message: call,
            handle: handle,
            onTake: (taken) {
              takenHandles.add(taken);
              return taken;
            },
          );
          await handleSessionMessageForTest(
            bossPort: bossPort.sendPort,
            statePort: stateStore.commandPort,
            realmContexts: realmContexts,
            connectionStates: connectionStates,
            state: callerState,
            message: call,
            connectionId: 41,
            incomingMessage: incoming,
          );
          await Future<void>.delayed(Duration.zero);
          final nativeCommands = bossMessages
              .where(
                (message) =>
                    message['type'] == 'worker_forward_native_invocation',
              )
              .toList();
          expect(nativeCommands, hasLength(1));
          expect(
            bossMessages.where(
              (message) => message['type'] == 'worker_forward_message',
            ),
            isEmpty,
          );
          bossMessages.clear();
          return nativeCommands.single;
        }

        final first = await sendChunk(progress: true, handle: 288);
        final last = await sendChunk(progress: false, handle: 289);
        expect(first['invocationId'], equals(last['invocationId']));
        expect(first['registrationId'], equals(last['registrationId']));
        expect(first['progress'], isTrue);
        expect(last['progress'], isFalse);
        expect(takenHandles, equals([288, 289]));
      },
    );

    test(
      'falls back to Dart forwarding for mixed-serializer invocations',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final callerState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        callerState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 811;

        final calleeState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        calleeState
          ..serializer = NativeMessageSerializer.messagePack
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 812;

        _openSession(
          stateStore,
          sessionId: 811,
          listener: listener,
          connectionId: 31,
        );
        _openSession(
          stateStore,
          sessionId: 812,
          listener: listener,
          connectionId: 32,
        );
        await Future<void>.delayed(Duration.zero);
        final connectionStates = <int, WorkerConnectionState>{
          31: callerState,
          32: calleeState,
        };

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          connectionStates: connectionStates,
          state: calleeState,
          message: register_msg.Register(7101, 'com.mixed.proc'),
          connectionId: 32,
        );
        await Future<void>.delayed(Duration.zero);
        bossMessages.clear();

        final payload = Uint8List.fromList(
          List<int>.generate(128, (index) => index),
        );
        final call = call_msg.Call(
          8101,
          'com.mixed.proc',
          arguments: [payload],
        );
        final incoming = NativeIncomingMessage.test(
          serializer: NativeMessageSerializer.json,
          message: call,
          handle: 188,
          onRetain: (handle) => handle,
        );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          connectionStates: connectionStates,
          state: callerState,
          message: call,
          connectionId: 31,
          incomingMessage: incoming,
        );

        await Future<void>.delayed(Duration.zero);

        expect(
          bossMessages.where(
            (message) => message['type'] == 'worker_forward_native_invocation',
          ),
          isEmpty,
        );
        final forwards = _extractForwardMessages(bossMessages);
        expect(forwards, hasLength(1));
        expect(forwards.single['connectionId'], equals(32));
        final invocation =
            forwards.single['message'] as invocation_msg.Invocation;
        expect(invocation.arguments, hasLength(1));
        final forwardedArgument = invocation.arguments!.first;
        final forwardedPayload = switch (forwardedArgument) {
          TransferableTypedData data => data.materialize().asUint8List(),
          Uint8List data => data,
          List<int> data => Uint8List.fromList(data),
          _ => fail(
            'Unexpected forwarded payload type: ${forwardedArgument.runtimeType}',
          ),
        };
        expect(forwardedPayload, equals(payload));
      },
    );

    test(
      'handles PUBLISH by routing events and acknowledging publisher',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final publisherState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        publisherState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 501;

        _openSession(
          stateStore,
          sessionId: 501,
          listener: listener,
          connectionId: 11,
        );
        _openSession(
          stateStore,
          sessionId: 502,
          listener: listener,
          connectionId: 21,
        );
        await Future<void>.delayed(Duration.zero);

        final subscribeReply = ReceivePort();
        stateStore.commandPort.send(
          SubscriptionAddCommand(
            realmUri: 'realm1',
            sessionId: 502,
            topic: 'com.example.topic',
            matchPolicy: TopicMatchPolicy.exact,
            details: const {},
            replyPort: subscribeReply.sendPort,
          ),
        );
        final subscriptionId = await subscribeReply.first as int;
        subscribeReply.close();

        final snapshotBeforePublish = await _fetchSnapshot(
          stateStore.commandPort,
        );
        final subscriptionRecord = snapshotBeforePublish.subscriptions
            .firstWhere((entry) => entry.id == subscriptionId);
        expect(
          subscriptionRecord.subscribers.map((record) => record.sessionId),
          contains(502),
        );

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );
        final publish =
            publish_msg.Publish(9001, 'com.example.topic', arguments: ['hello'])
              ..options = publish_msg.PublishOptions(
                acknowledge: true,
                discloseMe: true,
              );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: publisherState,
          message: publish,
          connectionId: 11,
        );
        await Future<void>.delayed(Duration.zero);

        final forwards = _extractForwardMessages(bossMessages);
        expect(forwards, hasLength(1));
        final forward = forwards.single;
        expect(forward['connectionId'], equals(21));
        final event = forward['message'] as event_msg.Event;
        expect(event.subscriptionId, equals(subscriptionId));
        expect(event.publicationId, isPositive);
        expect(event.arguments, equals(['hello']));
        expect(event.details.publisher, equals(501));
        expect(event.details.topic, isNull);

        final workerSend = _extractWorkerSend(bossMessages);
        final payload = workerSend['payload'] as Uint8List;
        final frame = jsonDecode(utf8.decode(payload)) as List<dynamic>;
        expect(frame.first, equals(MessageTypes.codePublished));
        expect(frame[1], equals(9001));
        expect(frame[2], equals(event.publicationId));
      },
    );

    test(
      'preserves lazy kwargs and custom details on Dart fallback',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final publisherState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        publisherState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 511;

        _openSession(
          stateStore,
          sessionId: 511,
          listener: listener,
          connectionId: 11,
        );
        _openSession(
          stateStore,
          sessionId: 512,
          listener: listener,
          connectionId: 21,
        );
        await Future<void>.delayed(Duration.zero);

        final subscribeReply = ReceivePort();
        stateStore.commandPort.send(
          SubscriptionAddCommand(
            realmUri: 'realm1',
            sessionId: 512,
            topic: 'com.example.lazy.topic',
            matchPolicy: TopicMatchPolicy.exact,
            details: const {},
            replyPort: subscribeReply.sendPort,
          ),
        );
        await subscribeReply.first;
        subscribeReply.close();

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );
        final kwargsBytes = _jsonFragmentBytes(const {'worker': 7});
        var decodeCount = 0;
        final publish = publish_msg.Publish(9011, 'com.example.lazy.topic');
        publish.options = publish_msg.PublishOptions(
          custom: const {'trace_id': 'trace-7'},
        );
        publish.setLazyPayload(
          argumentsKeywordsBytes: kwargsBytes,
          argumentsKeywordsDecoder: (_) {
            decodeCount += 1;
            return const {'worker': 7};
          },
          encoding: LazyPayloadEncoding.json,
        );
        var transferredNativeHandles = 0;
        final incoming = NativeIncomingMessage.test(
          serializer: NativeMessageSerializer.json,
          message: publish,
          handle: 79,
          onTake: (handle) {
            transferredNativeHandles += 1;
            return handle;
          },
          onRetain: (handle) {
            transferredNativeHandles += 1;
            return handle + 1;
          },
        );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: publisherState,
          message: publish,
          connectionId: 11,
          incomingMessage: incoming,
        );
        await Future<void>.delayed(Duration.zero);

        final forwards = _extractForwardMessages(bossMessages);
        expect(forwards, hasLength(1));
        final event = forwards.single['message'] as event_msg.Event;
        expect(event.debugEncodedArgumentsBytes, isNull);
        expect(
          event.debugEncodedArgumentsKeywordsBytes,
          orderedEquals(kwargsBytes),
        );
        expect(decodeCount, 0);
        expect(event.details.custom['trace_id'], equals('trace-7'));
        expect(transferredNativeHandles, 0);
        expect(
          bossMessages.where(
            (message) => message['type'] == 'worker_forward_native_event',
          ),
          isEmpty,
        );
      },
    );

    test('routes PPT publish payloads with event PPT details intact', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final publisherState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      publisherState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 501;

      _openSession(
        stateStore,
        sessionId: 501,
        listener: listener,
        connectionId: 11,
      );
      _openSession(
        stateStore,
        sessionId: 502,
        listener: listener,
        connectionId: 21,
      );
      await Future<void>.delayed(Duration.zero);

      final subscribeReply = ReceivePort();
      stateStore.commandPort.send(
        SubscriptionAddCommand(
          realmUri: 'realm1',
          sessionId: 502,
          topic: 'com.example.topic',
          matchPolicy: TopicMatchPolicy.exact,
          details: const {},
          replyPort: subscribeReply.sendPort,
        ),
      );
      final subscriptionId = await subscribeReply.first as int;
      subscribeReply.close();

      final packedBytes =
          PPTPayload.packPPTPayload(
                const ['hello'],
                const {'worker': 7},
                publish_msg.PublishOptions(
                  acknowledge: true,
                  pptScheme: 'x_custom_scheme',
                  pptSerializer: 'msgpack',
                ),
              ).single
              as Uint8List;
      final publish =
          publish_msg.Publish(
              9002,
              'com.example.topic',
              arguments: [packedBytes],
            )
            ..options = publish_msg.PublishOptions(
              acknowledge: true,
              discloseMe: true,
              pptScheme: 'x_custom_scheme',
              pptSerializer: 'msgpack',
            );

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: publisherState,
        message: publish,
        connectionId: 11,
      );
      await Future<void>.delayed(Duration.zero);

      final forwards = _extractForwardMessages(bossMessages);
      expect(forwards, hasLength(1));
      final forward = forwards.single;
      expect(forward['connectionId'], equals(21));
      final event = forward['message'] as event_msg.Event;
      expect(event.subscriptionId, equals(subscriptionId));
      expect(event.details.pptScheme, equals('x_custom_scheme'));
      expect(event.details.pptSerializer, equals('msgpack'));
      // The public getter decodes PPT. Inspect the wire view to retain the
      // packed transport assertion before testing the public decoded payload.
      final packedForwardPayload = event.wireArguments!.single as Uint8List;
      expect(packedForwardPayload, orderedEquals(packedBytes));
      expect(event.arguments, equals(const ['hello']));
      expect(event.argumentsKeywords, equals(const {'worker': 7}));
      expect(event.wireArguments!.single, orderedEquals(packedBytes));
      final materializedEvent = event_msg.Event(
        event.subscriptionId,
        event.publicationId,
        event.details,
        arguments: [packedForwardPayload],
      );
      expect(
        materializedEvent.toLazyEventPayload().packedPayloadBytes,
        orderedEquals(packedBytes),
      );
      expect(materializedEvent.toPayload().arguments, equals(const ['hello']));
      expect(
        materializedEvent.toPayload().argumentsKeywords,
        equals(const {'worker': 7}),
      );
    });

    test(
      'uses native forwarding only for serializer-compatible subscribers',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final publisherState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        publisherState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 551;

        _openSession(
          stateStore,
          sessionId: 551,
          listener: listener,
          connectionId: 11,
        );
        _openSession(
          stateStore,
          sessionId: 552,
          listener: listener,
          connectionId: 12,
        );
        _openSession(
          stateStore,
          sessionId: 553,
          listener: listener,
          connectionId: 13,
          serializerId: NativeMessageSerializer.messagePack.id,
        );
        await Future<void>.delayed(Duration.zero);

        final subscribeReply = ReceivePort();
        stateStore.commandPort.send(
          SubscriptionAddCommand(
            realmUri: 'realm1',
            sessionId: 552,
            topic: 'com.zero.topic',
            matchPolicy: TopicMatchPolicy.exact,
            details: const {},
            replyPort: subscribeReply.sendPort,
          ),
        );
        await subscribeReply.first;
        subscribeReply.close();
        final mixedSerializerSubscribeReply = ReceivePort();
        stateStore.commandPort.send(
          SubscriptionAddCommand(
            realmUri: 'realm1',
            sessionId: 553,
            topic: 'com.zero.topic',
            matchPolicy: TopicMatchPolicy.exact,
            details: const {},
            replyPort: mixedSerializerSubscribeReply.sendPort,
          ),
        );
        await mixedSerializerSubscribeReply.first;
        mixedSerializerSubscribeReply.close();

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );

        final publish =
            publish_msg.Publish(9601, 'com.zero.topic', arguments: ['payload'])
              ..options = publish_msg.PublishOptions(
                acknowledge: false,
                discloseMe: true,
              );

        final takenHandles = <int>[];
        final retainedHandles = <int>[];
        final incoming = NativeIncomingMessage.test(
          serializer: NativeMessageSerializer.json,
          message: publish,
          handle: 77,
          onTake: (handle) {
            takenHandles.add(handle);
            return handle;
          },
          onRetain: (handle) {
            retainedHandles.add(handle + 1);
            return handle + 1;
          },
        );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: publisherState,
          message: publish,
          connectionId: 11,
          incomingMessage: incoming,
        );

        await Future<void>.delayed(Duration.zero);

        final nativeCommands = bossMessages
            .where(
              (message) => message['type'] == 'worker_forward_native_event',
            )
            .toList();
        expect(nativeCommands, hasLength(1));
        expect(nativeCommands.single['connectionId'], equals(12));
        expect(nativeCommands.single['handle'], equals(78));
        expect(takenHandles, isEmpty);
        expect(retainedHandles, equals([78]));
        final fallbackCommands = bossMessages
            .where(
              (message) => message['type'] == 'worker_forward_message',
            )
            .toList();
        expect(fallbackCommands, hasLength(1));
        expect(fallbackCommands.single['connectionId'], equals(13));
        final fallbackEvent =
            fallbackCommands.single['message'] as event_msg.Event;
        expect(fallbackEvent.arguments, equals(['payload']));
      },
      tags: _zeroCopyPublishTag,
      skip: _nativePublishSkipReason,
    );

    test(
      'uses original native publish handle for first subscriber and clones extras',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final subscriberOne =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        subscriberOne
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 8711;
        final subscriberTwo =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        subscriberTwo
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 8712;
        final publisherState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        publisherState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 8713;

        _openSession(
          stateStore,
          sessionId: subscriberOne.sessionId!,
          listener: listener,
          connectionId: 51,
        );
        _openSession(
          stateStore,
          sessionId: subscriberTwo.sessionId!,
          listener: listener,
          connectionId: 52,
        );
        _openSession(
          stateStore,
          sessionId: publisherState.sessionId!,
          listener: listener,
          connectionId: 53,
        );
        await Future<void>.delayed(Duration.zero);

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: subscriberOne,
          message: subscribe_msg.Subscribe(5101, 'com.zero.copy.multi'),
          connectionId: 51,
        );
        await Future<void>.delayed(Duration.zero);
        bossMessages.clear();

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: subscriberTwo,
          message: subscribe_msg.Subscribe(5102, 'com.zero.copy.multi'),
          connectionId: 52,
        );
        await Future<void>.delayed(Duration.zero);
        bossMessages.clear();

        final publish =
            publish_msg.Publish(
                5103,
                'com.zero.copy.multi',
                arguments: const ['payload'],
              )
              ..options = publish_msg.PublishOptions(
                acknowledge: false,
                discloseMe: true,
              );

        final takenHandles = <int>[];
        final retainedHandles = <int>[];
        final incoming = NativeIncomingMessage.test(
          serializer: NativeMessageSerializer.json,
          message: publish,
          handle: 600,
          onTake: (handle) {
            takenHandles.add(handle);
            return handle;
          },
          onRetain: (handle) {
            retainedHandles.add(handle + 1);
            return handle + 1;
          },
        );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: publisherState,
          message: publish,
          connectionId: 53,
          incomingMessage: incoming,
        );
        await Future<void>.delayed(Duration.zero);

        final nativeEvents = bossMessages
            .where(
              (message) => message['type'] == 'worker_forward_native_event',
            )
            .toList();
        expect(nativeEvents, hasLength(2));
        expect(nativeEvents.first['handle'], equals(600));
        expect(nativeEvents.last['handle'], equals(601));
        expect(takenHandles, equals([600]));
        expect(retainedHandles, equals([601]));
      },
      tags: _zeroCopyPublishTag,
      skip: _nativePublishSkipReason,
    );

    test(
      'routes events to prefix subscription with disclosed topic when requested',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final publisherState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        publisherState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 611;

        _openSession(
          stateStore,
          sessionId: 611,
          listener: listener,
          connectionId: 71,
        );
        _openSession(
          stateStore,
          sessionId: 612,
          listener: listener,
          connectionId: 72,
        );
        await Future<void>.delayed(Duration.zero);

        final subscribeReply = ReceivePort();
        stateStore.commandPort.send(
          SubscriptionAddCommand(
            realmUri: 'realm1',
            sessionId: 612,
            topic: 'com.example.',
            matchPolicy: TopicMatchPolicy.prefix,
            details: const {'match': 'prefix'},
            replyPort: subscribeReply.sendPort,
          ),
        );
        await subscribeReply.first;
        subscribeReply.close();

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );
        final publish =
            publish_msg.Publish(
                9101,
                'com.example.topic',
                arguments: ['payload'],
              )
              ..options = publish_msg.PublishOptions(
                acknowledge: false,
                discloseMe: false,
              );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: publisherState,
          message: publish,
          connectionId: 71,
        );
        await Future<void>.delayed(Duration.zero);

        final forwards = _extractForwardMessages(bossMessages);
        expect(forwards, hasLength(1));
        final event = forwards.single['message'] as event_msg.Event;
        expect(event.subscriptionId, isPositive);
        expect(event.details.topic, equals('com.example.topic'));
        expect(event.details.publisher, isNull);
        expect(event.arguments, equals(['payload']));

        final workerSends = _collectWorkerSends(bossMessages);
        expect(workerSends, isEmpty);
      },
      tags: _zeroCopyPublishTag,
      skip: _nativePublishSkipReason,
    );

    test(
      'routes publish across workers to existing subscription',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final subscriberState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        subscriberState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 801;

        final publisherState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        publisherState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 802;

        _openSession(
          stateStore,
          sessionId: subscriberState.sessionId!,
          listener: listener,
          connectionId: 21,
        );
        _openSession(
          stateStore,
          sessionId: publisherState.sessionId!,
          listener: listener,
          connectionId: 22,
        );
        await Future<void>.delayed(Duration.zero);

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );

        final subscribe = subscribe_msg.Subscribe(1101, 'com.parallel.topic');
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: subscriberState,
          message: subscribe,
          connectionId: 21,
        );
        await Future<void>.delayed(Duration.zero);
        bossMessages.clear();

        final publish =
            publish_msg.Publish(
                1102,
                'com.parallel.topic',
                arguments: ['payload'],
              )
              ..options = publish_msg.PublishOptions(
                acknowledge: false,
                discloseMe: true,
              );
        final incoming = NativeIncomingMessage.test(
          serializer: NativeMessageSerializer.json,
          message: publish,
          handle: 211,
          onRetain: (handle) => handle,
        );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: publisherState,
          message: publish,
          connectionId: 22,
          incomingMessage: incoming,
        );
        await Future<void>.delayed(Duration.zero);

        final nativeEvents = bossMessages.where(
          (message) => message['type'] == 'worker_forward_native_event',
        );
        expect(nativeEvents.length, equals(1));
        final eventCommand = nativeEvents.single;
        expect(eventCommand['connectionId'], equals(21));
        expect(eventCommand['handle'], equals(211));
        expect(eventCommand['publicationId'], isPositive);
        expect(eventCommand['publisherSessionId'], equals(802));

        expect(
          bossMessages.where((message) => message['type'] == 'worker_send'),
          isEmpty,
        );
      },
      tags: _zeroCopyPublishTag,
      skip: _nativePublishSkipReason,
    );

    test(
      'respects exclude_me option when publishing',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final workerState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        workerState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 821;

        _openSession(
          stateStore,
          sessionId: workerState.sessionId!,
          listener: listener,
          connectionId: 31,
        );
        await Future<void>.delayed(Duration.zero);

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );
        final subscribe = subscribe_msg.Subscribe(1301, 'com.exclude.me');
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: workerState,
          message: subscribe,
          connectionId: 31,
        );
        await Future<void>.delayed(Duration.zero);
        bossMessages.clear();

        final publish =
            publish_msg.Publish(
                1302,
                'com.exclude.me',
                arguments: const ['payload'],
              )
              ..options = publish_msg.PublishOptions(
                acknowledge: false,
                excludeMe: true,
                discloseMe: true,
              );
        final incoming = NativeIncomingMessage.test(
          serializer: NativeMessageSerializer.json,
          message: publish,
          handle: 312,
          onRetain: (handle) => handle,
        );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: workerState,
          message: publish,
          connectionId: 31,
          incomingMessage: incoming,
        );
        await Future<void>.delayed(Duration.zero);

        expect(
          bossMessages.where(
            (message) => message['type'] == 'worker_forward_native_event',
          ),
          isEmpty,
        );
        expect(
          bossMessages.where(
            (message) => message['type'] == 'worker_forward_message',
          ),
          isEmpty,
        );
      },
      tags: _zeroCopyPublishTag,
      skip: _nativePublishSkipReason,
    );

    test(
      'releases retained handles when native publish cloning fails',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final subscriberOne =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        subscriberOne
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 8803;
        final subscriberTwo =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        subscriberTwo
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 8804;
        final subscriberThree =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        subscriberThree
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 8806;
        final publisherState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        publisherState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 8805;

        _openSession(
          stateStore,
          sessionId: subscriberOne.sessionId!,
          listener: listener,
          connectionId: 61,
        );
        _openSession(
          stateStore,
          sessionId: subscriberTwo.sessionId!,
          listener: listener,
          connectionId: 62,
        );
        _openSession(
          stateStore,
          sessionId: subscriberThree.sessionId!,
          listener: listener,
          connectionId: 64,
        );
        _openSession(
          stateStore,
          sessionId: publisherState.sessionId!,
          listener: listener,
          connectionId: 63,
        );
        await Future<void>.delayed(Duration.zero);

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: subscriberOne,
          message: subscribe_msg.Subscribe(6101, 'com.zero.copy'),
          connectionId: 61,
        );
        await Future<void>.delayed(Duration.zero);
        bossMessages.clear();

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: subscriberTwo,
          message: subscribe_msg.Subscribe(6102, 'com.zero.copy'),
          connectionId: 62,
        );
        await Future<void>.delayed(Duration.zero);
        bossMessages.clear();

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: subscriberThree,
          message: subscribe_msg.Subscribe(6104, 'com.zero.copy'),
          connectionId: 64,
        );
        await Future<void>.delayed(Duration.zero);
        bossMessages.clear();

        final publish =
            publish_msg.Publish(
                6103,
                'com.zero.copy',
                arguments: const ['payload'],
              )
              ..options = publish_msg.PublishOptions(
                acknowledge: false,
                discloseMe: true,
              );

        final takenHandles = <int>[];
        var retainCount = 0;
        final releasedHandles = <int>[];
        final incoming = NativeIncomingMessage.test(
          serializer: NativeMessageSerializer.json,
          message: publish,
          handle: 901,
          onTake: (handle) {
            takenHandles.add(handle);
            return handle;
          },
          onRetain: (_) {
            retainCount += 1;
            if (retainCount == 1) {
              return 777;
            }
            return 0;
          },
          onRelease: releasedHandles.add,
        );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: publisherState,
          message: publish,
          connectionId: 63,
          incomingMessage: incoming,
        );
        await Future<void>.delayed(Duration.zero);

        expect(takenHandles, isEmpty);
        expect(releasedHandles, equals([777]));
        final forwarded = bossMessages
            .where((message) => message['type'] == 'worker_forward_message')
            .toList();
        expect(forwarded, hasLength(3));
        expect(
          bossMessages.where(
            (message) => message['type'] == 'worker_forward_native_event',
          ),
          isEmpty,
        );
      },
      tags: _zeroCopyPublishTag,
      skip: _nativePublishSkipReason,
    );

    test('respects eligible session filter when publishing', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final subscriberOne =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      subscriberOne
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 831;

      final subscriberTwo =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      subscriberTwo
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 832;

      final publisherState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      publisherState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 833;

      _openSession(
        stateStore,
        sessionId: subscriberOne.sessionId!,
        listener: listener,
        connectionId: 41,
      );
      _openSession(
        stateStore,
        sessionId: subscriberTwo.sessionId!,
        listener: listener,
        connectionId: 42,
      );
      _openSession(
        stateStore,
        sessionId: publisherState.sessionId!,
        listener: listener,
        connectionId: 43,
      );
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );

      Future<void> subscribe({
        required WorkerConnectionState state,
        required int connectionId,
        required int requestId,
      }) async {
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: state,
          message: subscribe_msg.Subscribe(requestId, 'com.eligible.topic'),
          connectionId: connectionId,
        );
        await Future<void>.delayed(Duration.zero);
        final workerSend = _extractWorkerSend(bossMessages);
        final payload = workerSend['payload'] as Uint8List;
        final frame = jsonDecode(utf8.decode(payload)) as List<dynamic>;
        expect(frame.first, equals(MessageTypes.codeSubscribed));
        expect(frame[1], equals(requestId));
        bossMessages.clear();
      }

      await subscribe(state: subscriberOne, connectionId: 41, requestId: 1401);
      await subscribe(state: subscriberTwo, connectionId: 42, requestId: 1402);

      final publish =
          publish_msg.Publish(
              1403,
              'com.eligible.topic',
              arguments: const ['payload'],
            )
            ..options = publish_msg.PublishOptions(
              eligible: [subscriberTwo.sessionId!],
              discloseMe: true,
            );

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: publisherState,
        message: publish,
        connectionId: 43,
      );
      await Future<void>.delayed(Duration.zero);

      final nativeEvents = bossMessages
          .where((message) => message['type'] == 'worker_forward_native_event')
          .toList();
      final serializedEvents = bossMessages
          .where((message) => message['type'] == 'worker_forward_message')
          .where((message) => message['message'] is event_msg.Event)
          .toList();
      final totalEvents = nativeEvents.length + serializedEvents.length;
      expect(totalEvents, equals(1));
      if (nativeEvents.isNotEmpty) {
        final eventCommand = nativeEvents.single;
        expect(eventCommand['connectionId'], equals(42));
        expect(eventCommand['subscriptionId'], isPositive);
      } else {
        final forward = serializedEvents.single;
        expect(forward['connectionId'], equals(42));
        final event = forward['message'] as event_msg.Event;
        expect(event.subscriptionId, isPositive);
      }
    });

    test(
      'acknowledged publish sends PUBLISHED response to publisher',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final subscriberState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        subscriberState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 811;

        final publisherState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        publisherState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 812;

        _openSession(
          stateStore,
          sessionId: subscriberState.sessionId!,
          listener: listener,
          connectionId: 23,
        );
        _openSession(
          stateStore,
          sessionId: publisherState.sessionId!,
          listener: listener,
          connectionId: 24,
        );
        await Future<void>.delayed(Duration.zero);

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );

        final subscribe = subscribe_msg.Subscribe(1201, 'com.ack.topic');
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: subscriberState,
          message: subscribe,
          connectionId: 23,
        );
        await Future<void>.delayed(Duration.zero);
        bossMessages.clear();

        final publish =
            publish_msg.Publish(1202, 'com.ack.topic', arguments: ['payload'])
              ..options = publish_msg.PublishOptions(
                acknowledge: true,
                discloseMe: true,
              );
        final incoming = NativeIncomingMessage.test(
          serializer: NativeMessageSerializer.json,
          message: publish,
          handle: 311,
          onRetain: (handle) => handle,
        );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: publisherState,
          message: publish,
          connectionId: 24,
          incomingMessage: incoming,
        );
        await Future<void>.delayed(Duration.zero);

        final nativeEvents = bossMessages.where(
          (message) => message['type'] == 'worker_forward_native_event',
        );
        expect(nativeEvents.length, equals(1));
        final eventCommand = nativeEvents.single;
        final publicationId = eventCommand['publicationId'];
        expect(eventCommand['connectionId'], equals(23));

        final workerSends = _collectWorkerSends(bossMessages);
        expect(workerSends, hasLength(1));
        final publishReply =
            jsonDecode(utf8.decode(workerSends.single['payload'] as Uint8List))
                as List<dynamic>;
        expect(publishReply.first, MessageTypes.codePublished);
        expect(publishReply[1], equals(1202));
        expect(publishReply[2], equals(publicationId));
        expect(workerSends.single['connectionId'], equals(24));
      },
      tags: _zeroCopyPublishTag,
      skip: _nativePublishSkipReason,
    );

    test(
      'routes events to wildcard subscription and exposes actual topic',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final publisherState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        publisherState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 613;

        final subscriberState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        subscriberState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 614;

        _openSession(
          stateStore,
          sessionId: 613,
          listener: listener,
          connectionId: 71,
        );
        _openSession(
          stateStore,
          sessionId: 614,
          listener: listener,
          connectionId: 72,
        );
        await Future<void>.delayed(Duration.zero);

        final subscribeReply = ReceivePort();
        stateStore.commandPort.send(
          SubscriptionAddCommand(
            realmUri: 'realm1',
            sessionId: 614,
            topic: 'com.example..topic',
            matchPolicy: TopicMatchPolicy.wildcard,
            details: const {'match': 'wildcard'},
            replyPort: subscribeReply.sendPort,
          ),
        );
        await subscribeReply.first;
        subscribeReply.close();

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );
        final publish = publish_msg.Publish(
          9121,
          'com.example.weather.topic',
          arguments: ['rain'],
        );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: publisherState,
          message: publish,
          connectionId: 71,
        );
        await Future<void>.delayed(Duration.zero);

        final forwards = _extractForwardMessages(bossMessages);
        expect(forwards, hasLength(1));
        expect(forwards.single['connectionId'], equals(72));
        final event = forwards.single['message'] as event_msg.Event;
        expect(event.details.topic, equals('com.example.weather.topic'));
        expect(event.arguments, equals(['rain']));
      },
      tags: _zeroCopyPublishTag,
      skip: _nativePublishSkipReason,
    );

    test('routes CALL to best matching pattern registration', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final callerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      callerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 9410;

      final callees = List.generate(7, (index) {
        final state =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        state
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 9411 + index;
        return state;
      });

      _openSession(
        stateStore,
        sessionId: callerState.sessionId!,
        listener: listener,
        connectionId: 300,
      );
      for (var i = 0; i < callees.length; i += 1) {
        _openSession(
          stateStore,
          sessionId: callees[i].sessionId!,
          listener: listener,
          connectionId: 301 + i,
        );
      }
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      addTearDown(realmContexts.dispose);

      Future<void> registerProcedure(
        WorkerConnectionState callee,
        int connectionId,
        int requestId,
        String procedure, {
        register_msg.RegisterOptions? options,
      }) async {
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callee,
          message: register_msg.Register(
            requestId,
            procedure,
            options: options,
          ),
          connectionId: connectionId,
        );
        await Future<void>.delayed(Duration.zero);
        bossMessages.clear();
      }

      await registerProcedure(callees[0], 301, 9801, 'a1.b2.c3.d4.e55');
      await registerProcedure(
        callees[1],
        302,
        9802,
        'a1.b2.c3',
        options: register_msg.RegisterOptions(match: 'prefix'),
      );
      await registerProcedure(
        callees[2],
        303,
        9803,
        'a1.b2.c3.d4',
        options: register_msg.RegisterOptions(match: 'prefix'),
      );
      await registerProcedure(
        callees[3],
        304,
        9804,
        'a1.b2..d4.e5',
        options: register_msg.RegisterOptions(match: 'wildcard'),
      );
      await registerProcedure(
        callees[4],
        305,
        9805,
        'a1.b2.c33..e5',
        options: register_msg.RegisterOptions(match: 'wildcard'),
      );
      await registerProcedure(
        callees[5],
        306,
        9806,
        'a1.b2..d4.e5..g7',
        options: register_msg.RegisterOptions(match: 'wildcard'),
      );
      await registerProcedure(
        callees[6],
        307,
        9807,
        'a1.b2..d4..f6.g7',
        options: register_msg.RegisterOptions(match: 'wildcard'),
      );

      Future<int> invokeAndExpect(
        String procedure,
        int expectedConnectionId,
        int requestId,
      ) async {
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callerState,
          message: call_msg.Call(requestId, procedure),
          connectionId: 300,
        );
        await Future<void>.delayed(Duration.zero);
        final forwards = _extractForwardMessages(bossMessages);
        expect(forwards, hasLength(1));
        final forward = forwards.single;
        expect(forward['connectionId'], equals(expectedConnectionId));
        final invocation = forward['message'] as invocation_msg.Invocation;
        expect(invocation.details.procedure, equals(procedure));
        bossMessages.clear();
        return invocation.requestId;
      }

      Future<void> completeInvocation({
        required int invocationId,
        required WorkerConnectionState callee,
        required int connectionId,
      }) async {
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callee,
          message: yield_msg.Yield(invocationId),
          connectionId: connectionId,
        );
        await Future<void>.delayed(Duration.zero);
        bossMessages.clear();
      }

      var invocationId = await invokeAndExpect('a1.b2.c3.d4.e55', 301, 9901);
      await completeInvocation(
        invocationId: invocationId,
        callee: callees[0],
        connectionId: 301,
      );

      invocationId = await invokeAndExpect('a1.b2.c3.d98.e74', 302, 9902);
      await completeInvocation(
        invocationId: invocationId,
        callee: callees[1],
        connectionId: 302,
      );

      invocationId = await invokeAndExpect('a1.b2.c3.d4.e325', 303, 9903);
      await completeInvocation(
        invocationId: invocationId,
        callee: callees[2],
        connectionId: 303,
      );

      invocationId = await invokeAndExpect('a1.b2.c55.d4.e5', 304, 9904);
      await completeInvocation(
        invocationId: invocationId,
        callee: callees[3],
        connectionId: 304,
      );

      invocationId = await invokeAndExpect('a1.b2.c33.d4.e5', 305, 9905);
      await completeInvocation(
        invocationId: invocationId,
        callee: callees[4],
        connectionId: 305,
      );

      invocationId = await invokeAndExpect('a1.b2.c88.d4.e5.f6.g7', 306, 9906);
      await completeInvocation(
        invocationId: invocationId,
        callee: callees[5],
        connectionId: 306,
      );

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: callerState,
        message: call_msg.Call(9907, 'a2.b2.c2.d2.e2'),
        connectionId: 300,
      );
      await Future<void>.delayed(Duration.zero);

      final errorSend = _extractWorkerSend(bossMessages);
      final payload = errorSend['payload'] as Uint8List;
      final frame = jsonDecode(utf8.decode(payload)) as List<dynamic>;
      expect(frame.first, equals(MessageTypes.codeError));
      expect(frame[1], equals(MessageTypes.codeCall));
      expect(frame[2], equals(9907));
      expect(frame[4], equals(wamp_core.Error.noSuchProcedure));
      bossMessages.clear();
    });

    test('exclude_me prevents publisher receiving own event', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final workerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      workerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 621;

      _openSession(
        stateStore,
        sessionId: 621,
        listener: listener,
        connectionId: 81,
      );
      await Future<void>.delayed(Duration.zero);

      final subscribeReply = ReceivePort();
      stateStore.commandPort.send(
        SubscriptionAddCommand(
          realmUri: 'realm1',
          sessionId: 621,
          topic: 'com.example.topic',
          matchPolicy: TopicMatchPolicy.exact,
          details: const {},
          replyPort: subscribeReply.sendPort,
        ),
      );
      await subscribeReply.first;
      subscribeReply.close();

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      final publish =
          publish_msg.Publish(9201, 'com.example.topic', arguments: ['self'])
            ..options = publish_msg.PublishOptions(
              acknowledge: true,
              excludeMe: true,
            );

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: workerState,
        message: publish,
        connectionId: 81,
      );
      await Future<void>.delayed(Duration.zero);

      final forwards = _extractForwardMessages(bossMessages);
      expect(forwards, isEmpty);

      final workerSend = _extractWorkerSend(bossMessages);
      final frame =
          jsonDecode(utf8.decode(workerSend['payload'] as Uint8List))
              as List<dynamic>;
      expect(frame.first, equals(MessageTypes.codePublished));
    });

    test('exclude list filters specific subscribers', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final publisherState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      publisherState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 631;

      _openSession(
        stateStore,
        sessionId: 631,
        listener: listener,
        connectionId: 91,
      );
      _openSession(
        stateStore,
        sessionId: 632,
        listener: listener,
        connectionId: 92,
      );
      _openSession(
        stateStore,
        sessionId: 633,
        listener: listener,
        connectionId: 93,
      );
      await Future<void>.delayed(Duration.zero);

      for (final sessionId in [632, 633]) {
        final reply = ReceivePort();
        stateStore.commandPort.send(
          SubscriptionAddCommand(
            realmUri: 'realm1',
            sessionId: sessionId,
            topic: 'com.example.topic',
            matchPolicy: TopicMatchPolicy.exact,
            details: const {},
            replyPort: reply.sendPort,
          ),
        );
        await reply.first;
        reply.close();
      }

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      final publish =
          publish_msg.Publish(9301, 'com.example.topic', arguments: ['hello'])
            ..options = publish_msg.PublishOptions(
              acknowledge: false,
              exclude: [632],
            );

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: publisherState,
        message: publish,
        connectionId: 91,
      );
      await Future<void>.delayed(Duration.zero);

      final forwards = _extractForwardMessages(bossMessages);
      expect(forwards, hasLength(1));
      expect(forwards.single['connectionId'], equals(93));

      final workerSends = _collectWorkerSends(bossMessages);
      expect(workerSends, isEmpty);
    });

    test('eligible list limits recipients', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final publisherState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      publisherState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 641;

      _openSession(
        stateStore,
        sessionId: 641,
        listener: listener,
        connectionId: 101,
      );
      _openSession(
        stateStore,
        sessionId: 642,
        listener: listener,
        connectionId: 102,
      );
      _openSession(
        stateStore,
        sessionId: 643,
        listener: listener,
        connectionId: 103,
      );
      await Future<void>.delayed(Duration.zero);

      for (final sessionId in [642, 643]) {
        final reply = ReceivePort();
        stateStore.commandPort.send(
          SubscriptionAddCommand(
            realmUri: 'realm1',
            sessionId: sessionId,
            topic: 'com.example.topic',
            matchPolicy: TopicMatchPolicy.exact,
            details: const {},
            replyPort: reply.sendPort,
          ),
        );
        await reply.first;
        reply.close();
      }

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      final publish =
          publish_msg.Publish(9401, 'com.example.topic', arguments: ['hi'])
            ..options = publish_msg.PublishOptions(
              acknowledge: false,
              eligible: [642],
            );

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: publisherState,
        message: publish,
        connectionId: 101,
      );
      await Future<void>.delayed(Duration.zero);

      final forwards = _extractForwardMessages(bossMessages);
      expect(forwards, hasLength(1));
      expect(forwards.single['connectionId'], equals(102));

      final workerSends = _collectWorkerSends(bossMessages);
      expect(workerSends, isEmpty);
    });

    test(
      'handles CALL by dispatching invocation and forwarding RESULT',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final callerState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        callerState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 601;
        final calleeState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        calleeState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 602;

        _openSession(
          stateStore,
          sessionId: 601,
          listener: listener,
          connectionId: 31,
        );
        _openSession(
          stateStore,
          sessionId: 602,
          listener: listener,
          connectionId: 32,
        );
        await Future<void>.delayed(Duration.zero);

        final registerReply = ReceivePort();
        stateStore.commandPort.send(
          ProcedureRegisterCommand(
            realmUri: 'realm1',
            sessionId: 602,
            procedure: 'com.example.sum',
            details: const {},
            replyPort: registerReply.sendPort,
          ),
        );
        final registrationId = await registerReply.first as int;
        registerReply.close();

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );
        final call = call_msg.Call(7001, 'com.example.sum', arguments: [1, 2])
          ..options = call_msg.CallOptions(
            receiveProgress: false,
            discloseMe: true,
          );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callerState,
          message: call,
          connectionId: 31,
        );
        await Future<void>.delayed(Duration.zero);

        final invocationForward = _extractForwardMessages(bossMessages);
        expect(invocationForward, hasLength(1));
        final invocationEnvelope = invocationForward.single;
        expect(invocationEnvelope['connectionId'], equals(32));
        final invocation =
            invocationEnvelope['message'] as invocation_msg.Invocation;
        final invocationId = invocation.requestId;
        expect(invocation.registrationId, equals(registrationId));
        expect(invocation.details.caller, equals(601));
        expect(invocation.details.receiveProgress, isFalse);
        bossMessages.clear();

        final yieldMessage = yield_msg.Yield(invocationId, arguments: [3]);

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: calleeState,
          message: yieldMessage,
          connectionId: 32,
        );
        await Future<void>.delayed(Duration.zero);

        final resultForward = _extractForwardMessages(bossMessages);
        expect(resultForward, hasLength(1));
        final resultEnvelope = resultForward.single;
        expect(resultEnvelope['connectionId'], equals(31));
        final result = resultEnvelope['message'] as result_msg.Result;
        expect(result.callRequestId, equals(7001));
        expect(result.details.progress, isFalse);
        expect(result.arguments, equals([3]));
      },
    );

    test(
      'forwards external callee results and errors to internal callers',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);
        final callerPort = ReceivePort();
        final callerMessages = StreamIterator<dynamic>(callerPort);
        addTearDown(() async {
          await callerMessages.cancel();
          callerPort.close();
        });

        final listener = _buildListener();
        final calleeState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        calleeState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 612;

        _openSession(
          stateStore,
          sessionId: 611,
          listener: listener,
          connectionId: -611,
          internalSendPort: callerPort.sendPort,
        );
        _openSession(
          stateStore,
          sessionId: 612,
          listener: listener,
          connectionId: 42,
        );
        await Future<void>.delayed(Duration.zero);

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );
        addTearDown(realmContexts.dispose);
        final context = realmContexts.contextFor('realm1');
        await context.registerProcedure(
          sessionId: 612,
          procedure: 'com.example.internal_result',
          details: const {},
        );
        await context.registerProcedure(
          sessionId: 612,
          procedure: 'com.example.internal_error',
          details: const {},
        );

        final resultDispatch = await context.dispatchInvocation(
          callerSessionId: 611,
          requestId: 7101,
          procedure: 'com.example.internal_result',
          options: const {},
        );
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: calleeState,
          message: yield_msg.Yield(
            resultDispatch.invocationId,
            arguments: const ['ok'],
          ),
          connectionId: 42,
        );

        expect(await callerMessages.moveNext(), isTrue);
        final resultMessage = callerMessages.current as Map<String, Object?>;
        expect(resultMessage['type'], equals('call_result'));
        expect(resultMessage['requestId'], equals(7101));
        expect(resultMessage['progress'], isFalse);

        final progressiveDispatch = await context.dispatchInvocation(
          callerSessionId: 611,
          requestId: 7103,
          procedure: 'com.example.internal_result',
          options: const {'receive_progress': true},
        );
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: calleeState,
          message: yield_msg.Yield(
            progressiveDispatch.invocationId,
            options: yield_msg.YieldOptions(progress: true),
            arguments: const ['partial'],
          ),
          connectionId: 42,
        );

        expect(await callerMessages.moveNext(), isTrue);
        final progressMessage = callerMessages.current as Map<String, Object?>;
        expect(progressMessage['type'], equals('call_progress'));
        expect(progressMessage['requestId'], equals(7103));
        expect(progressMessage['progress'], isTrue);

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: calleeState,
          message: yield_msg.Yield(
            progressiveDispatch.invocationId,
            arguments: const ['complete'],
          ),
          connectionId: 42,
        );

        expect(await callerMessages.moveNext(), isTrue);
        final finalMessage = callerMessages.current as Map<String, Object?>;
        expect(finalMessage['type'], equals('call_result'));
        expect(finalMessage['requestId'], equals(7103));
        expect(finalMessage['progress'], isFalse);

        final errorDispatch = await context.dispatchInvocation(
          callerSessionId: 611,
          requestId: 7102,
          procedure: 'com.example.internal_error',
          options: const {},
        );
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: calleeState,
          message: error_msg.Error(
            MessageTypes.codeInvocation,
            errorDispatch.invocationId,
            const {},
            wamp_core.Error.runtimeError,
            arguments: const ['failed'],
          ),
          connectionId: 42,
        );

        expect(await callerMessages.moveNext(), isTrue);
        final errorMessage = callerMessages.current as Map<String, Object?>;
        expect(errorMessage['type'], equals('call_error'));
        expect(errorMessage['requestId'], equals(7102));
        expect(errorMessage['error'], equals(wamp_core.Error.runtimeError));
        expect(_extractForwardMessages(bossMessages), isEmpty);
      },
    );

    test(
      'honors callee-requested caller disclosure without caller spoofing',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final callerState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        callerState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 621;
        final calleeState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        calleeState
          ..serializer = NativeMessageSerializer.messagePack
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 622;

        _openSession(
          stateStore,
          sessionId: 621,
          listener: listener,
          connectionId: 41,
          authId: 'caller-a',
          authRole: 'operator',
        );
        _openSession(
          stateStore,
          sessionId: 622,
          listener: listener,
          connectionId: 42,
        );
        await Future<void>.delayed(Duration.zero);

        final registerReply = ReceivePort();
        stateStore.commandPort.send(
          ProcedureRegisterCommand(
            realmUri: 'realm1',
            sessionId: 622,
            procedure: 'com.example.disclose',
            details: const {'disclose_caller': true},
            replyPort: registerReply.sendPort,
          ),
        );
        final registrationId = await registerReply.first as int;
        registerReply.close();

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );
        final call =
            call_msg.Call(
                7201,
                'com.example.disclose',
                arguments: const ['payload'],
              )
              ..options = call_msg.CallOptions(
                custom: const {
                  'caller': 999,
                  'caller_authid': 'spoofed',
                  'caller_authrole': 'spoofed',
                  'authid': 'legacy-spoofed',
                  'trace_id': 'trace-1',
                },
              );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callerState,
          message: call,
          connectionId: 41,
        );
        await Future<void>.delayed(Duration.zero);

        final forwards = _extractForwardMessages(bossMessages);
        expect(forwards, hasLength(1));
        expect(forwards.single['connectionId'], equals(42));
        final invocation =
            forwards.single['message'] as invocation_msg.Invocation;
        expect(invocation.registrationId, equals(registrationId));
        expect(invocation.details.caller, equals(621));
        expect(invocation.details.custom['caller_authid'], equals('caller-a'));
        expect(
          invocation.details.custom['caller_authrole'],
          equals('operator'),
        );
        expect(invocation.details.custom['trace_id'], equals('trace-1'));
        expect(invocation.details.custom.containsKey('caller'), isFalse);
        expect(invocation.details.custom.containsKey('authid'), isFalse);
      },
    );

    test(
      'preserves lazy call payload without decoding on Dart fallback',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final callerState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        callerState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 611;
        final calleeState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        calleeState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 612;

        _openSession(
          stateStore,
          sessionId: 611,
          listener: listener,
          connectionId: 31,
        );
        _openSession(
          stateStore,
          sessionId: 612,
          listener: listener,
          connectionId: 32,
        );
        await Future<void>.delayed(Duration.zero);

        final registerReply = ReceivePort();
        stateStore.commandPort.send(
          ProcedureRegisterCommand(
            realmUri: 'realm1',
            sessionId: 612,
            procedure: 'com.example.lazy.proc',
            details: const {},
            replyPort: registerReply.sendPort,
          ),
        );
        await registerReply.first;
        registerReply.close();

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );
        final argsBytes = _jsonFragmentBytes(const ['lazy', 1]);
        final kwargsBytes = _jsonFragmentBytes(const {'worker': 7});
        var decodeCount = 0;
        final call = call_msg.Call(7101, 'com.example.lazy.proc');
        call.setLazyPayload(
          argumentsBytes: argsBytes,
          argumentsDecoder: (_) {
            decodeCount += 1;
            return const ['lazy', 1];
          },
          argumentsKeywordsBytes: kwargsBytes,
          argumentsKeywordsDecoder: (_) {
            decodeCount += 1;
            return const {'worker': 7};
          },
          encoding: LazyPayloadEncoding.json,
        );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callerState,
          message: call,
          connectionId: 31,
        );
        await Future<void>.delayed(Duration.zero);

        final invocationForward = _extractForwardMessages(bossMessages);
        expect(invocationForward, hasLength(1));
        final invocation =
            invocationForward.single['message'] as invocation_msg.Invocation;
        expect(invocation.debugEncodedArgumentsBytes, orderedEquals(argsBytes));
        expect(
          invocation.debugEncodedArgumentsKeywordsBytes,
          orderedEquals(kwargsBytes),
        );
        expect(decodeCount, 0);
      },
    );

    test(
      'preserves lazy yield payload without decoding on Dart fallback',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final callerState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        callerState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 621;
        final calleeState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        calleeState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 622;

        _openSession(
          stateStore,
          sessionId: 621,
          listener: listener,
          connectionId: 31,
        );
        _openSession(
          stateStore,
          sessionId: 622,
          listener: listener,
          connectionId: 32,
        );
        await Future<void>.delayed(Duration.zero);

        final registerReply = ReceivePort();
        stateStore.commandPort.send(
          ProcedureRegisterCommand(
            realmUri: 'realm1',
            sessionId: 622,
            procedure: 'com.example.lazy.result',
            details: const {},
            replyPort: registerReply.sendPort,
          ),
        );
        await registerReply.first;
        registerReply.close();

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );
        final call = call_msg.Call(7201, 'com.example.lazy.result');

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callerState,
          message: call,
          connectionId: 31,
        );
        await Future<void>.delayed(Duration.zero);

        final invocationForward = _extractForwardMessages(bossMessages);
        expect(invocationForward, hasLength(1));
        final invocation =
            invocationForward.single['message'] as invocation_msg.Invocation;
        final invocationId = invocation.requestId;
        bossMessages.clear();

        final argsBytes = _jsonFragmentBytes(const ['yielded']);
        final kwargsBytes = _jsonFragmentBytes(const {'worker': 9});
        var decodeCount = 0;
        final yieldMessage = yield_msg.Yield(invocationId);
        yieldMessage.setLazyPayload(
          argumentsBytes: argsBytes,
          argumentsDecoder: (_) {
            decodeCount += 1;
            return const ['yielded'];
          },
          argumentsKeywordsBytes: kwargsBytes,
          argumentsKeywordsDecoder: (_) {
            decodeCount += 1;
            return const {'worker': 9};
          },
          encoding: LazyPayloadEncoding.json,
        );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: calleeState,
          message: yieldMessage,
          connectionId: 32,
        );
        await Future<void>.delayed(Duration.zero);

        final resultForward = _extractForwardMessages(bossMessages);
        expect(resultForward, hasLength(1));
        final result = resultForward.single['message'] as result_msg.Result;
        expect(result.debugEncodedArgumentsBytes, orderedEquals(argsBytes));
        expect(
          result.debugEncodedArgumentsKeywordsBytes,
          orderedEquals(kwargsBytes),
        );
        expect(decodeCount, 0);
      },
    );

    test(
      'WebSocket connection publishes with ack and returns PUBLISHED',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final wsState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        wsState
          ..serializer = NativeMessageSerializer.json
          ..protocol = ListenerProtocol.websocket
          ..websocketProtocol = 'wamp.2.json'
          ..websocketSerializer = 'json'
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 8801;

        _openSession(
          stateStore,
          sessionId: 8801,
          listener: listener,
          connectionId: 77,
        );
        await Future<void>.delayed(Duration.zero);

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );
        addTearDown(realmContexts.dispose);

        final publish = publish_msg.Publish(
          9311,
          'com.example.topic',
          options: publish_msg.PublishOptions(acknowledge: true),
        );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: wsState,
          message: publish,
          connectionId: 77,
        );
        await Future<void>.delayed(Duration.zero);

        final workerSend = _extractWorkerSend(bossMessages);
        final frame =
            jsonDecode(utf8.decode(workerSend['payload'] as Uint8List))
                as List<dynamic>;
        expect(frame.first, equals(MessageTypes.codePublished));
        expect(frame[1], equals(9311));
        expect(frame[2], isA<int>());
      },
    );

    test(
      'WebSocket connection returns CALL error for missing registration',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final wsState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        wsState
          ..serializer = NativeMessageSerializer.json
          ..protocol = ListenerProtocol.websocket
          ..websocketProtocol = 'wamp.2.json'
          ..websocketSerializer = 'json'
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 8802;

        _openSession(
          stateStore,
          sessionId: 8802,
          listener: listener,
          connectionId: 78,
        );
        await Future<void>.delayed(Duration.zero);

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );
        addTearDown(realmContexts.dispose);

        final call = call_msg.Call(9055, 'com.websocket.missing');

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: wsState,
          message: call,
          connectionId: 78,
        );
        await Future<void>.delayed(Duration.zero);

        final workerSend = _extractWorkerSend(bossMessages);
        final payload = workerSend['payload'] as Uint8List;
        final frame = jsonDecode(utf8.decode(payload)) as List<dynamic>;
        expect(frame.first, equals(MessageTypes.codeError));
        expect(frame[1], equals(MessageTypes.codeCall));
        expect(frame[2], equals(9055));
        expect(frame[4], equals(wamp_core.Error.noSuchProcedure));
      },
    );

    test(
      'maps retry deduplication to WAMP ERROR and hides transaction hashes',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final firstCaller =
            createWorkerStateForTest(
                    listener: listener,
                    listenerSettings: routerSettings.listeners.first,
                  )
                  as WorkerConnectionState
              ..serializer = NativeMessageSerializer.json
              ..phase = HandshakePhase.open
              ..realmUri = 'realm1'
              ..realmSettings = routerSettings.realms.first
              ..sessionId = 8811;
        final secondCaller =
            createWorkerStateForTest(
                    listener: listener,
                    listenerSettings: routerSettings.listeners.first,
                  )
                  as WorkerConnectionState
              ..serializer = NativeMessageSerializer.json
              ..phase = HandshakePhase.open
              ..realmUri = 'realm1'
              ..realmSettings = routerSettings.realms.first
              ..sessionId = 8812;
        _openSession(
          stateStore,
          sessionId: 8811,
          listener: listener,
          connectionId: 81,
        );
        _openSession(
          stateStore,
          sessionId: 8812,
          listener: listener,
          connectionId: 82,
        );
        _openSession(
          stateStore,
          sessionId: 8813,
          listener: listener,
          connectionId: 83,
        );
        await Future<void>.delayed(Duration.zero);

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );
        addTearDown(realmContexts.dispose);
        await realmContexts
            .contextFor('realm1')
            .registerProcedure(
              sessionId: 8813,
              procedure: 'com.example.deduplicated',
              details: const {
                'auto_deduplication': 0,
                'auto_deduplication_capacity': 8,
                'auto_deduplication_expiry': 1000,
              },
            );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: firstCaller,
          message: call_msg.Call(
            9061,
            'com.example.deduplicated',
            options: call_msg.CallOptions(transactionHash: 'order:42'),
          ),
          connectionId: 81,
        );
        await Future<void>.delayed(Duration.zero);

        final invocationForwards = _extractForwardMessages(bossMessages);
        expect(invocationForwards, hasLength(1));
        final invocation =
            invocationForwards.single['message'] as invocation_msg.Invocation;
        expect(invocation.details.custom, isNot(contains('transaction_hash')));

        bossMessages.clear();
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: secondCaller,
          message: call_msg.Call(
            9062,
            'com.example.deduplicated',
            options: call_msg.CallOptions(transactionHash: 'order:42'),
          ),
          connectionId: 82,
        );
        await Future<void>.delayed(const Duration(milliseconds: 10));

        final workerSend = _extractWorkerSend(bossMessages);
        final frame =
            jsonDecode(utf8.decode(workerSend['payload'] as Uint8List))
                as List<dynamic>;
        expect(frame.first, MessageTypes.codeError);
        expect(frame[1], MessageTypes.codeCall);
        expect(frame[2], 9062);
        expect(frame[4], wamp_core.Error.autoDeduplication);
      },
    );

    test(
      'returns no_such_procedure when CALL targets missing registration',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final callerState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        callerState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 603;

        _openSession(
          stateStore,
          sessionId: 603,
          listener: listener,
          connectionId: 33,
        );
        await Future<void>.delayed(Duration.zero);

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );
        addTearDown(realmContexts.dispose);

        final call = call_msg.Call(9051, 'com.missing.proc');

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callerState,
          message: call,
          connectionId: 33,
        );
        await Future<void>.delayed(Duration.zero);

        final workerSend = _extractWorkerSend(bossMessages);
        final payload = workerSend['payload'] as Uint8List;
        final frame = jsonDecode(utf8.decode(payload)) as List<dynamic>;
        expect(frame.first, equals(MessageTypes.codeError));
        expect(frame[1], equals(MessageTypes.codeCall));
        expect(frame[2], equals(9051));
        expect(frame[4], equals(wamp_core.Error.noSuchProcedure));
      },
    );

    test('forwards invocation ERROR back to caller', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final callerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      callerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 701;
      final calleeState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      calleeState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 702;

      _openSession(
        stateStore,
        sessionId: 701,
        listener: listener,
        connectionId: 41,
      );
      _openSession(
        stateStore,
        sessionId: 702,
        listener: listener,
        connectionId: 42,
      );
      await Future<void>.delayed(Duration.zero);

      final registerReply = ReceivePort();
      stateStore.commandPort.send(
        ProcedureRegisterCommand(
          realmUri: 'realm1',
          sessionId: 702,
          procedure: 'com.example.fail',
          details: const {},
          replyPort: registerReply.sendPort,
        ),
      );
      final registrationId = await registerReply.first as int;
      registerReply.close();

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      final call = call_msg.Call(8001, 'com.example.fail');

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: callerState,
        message: call,
        connectionId: 41,
      );
      await Future<void>.delayed(Duration.zero);

      final invocationForward = _extractForwardMessages(bossMessages);
      expect(invocationForward, hasLength(1));
      final invocation =
          invocationForward.single['message'] as invocation_msg.Invocation;
      expect(invocation.registrationId, equals(registrationId));
      final invocationId = invocation.requestId;
      bossMessages.clear();

      final invocationError = error_msg.Error(
        MessageTypes.codeInvocation,
        invocationId,
        {},
        wamp_core.Error.runtimeError,
        arguments: ['boom'],
      );

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: calleeState,
        message: invocationError,
        connectionId: 42,
      );
      await Future<void>.delayed(Duration.zero);

      final errorForward = _extractForwardMessages(bossMessages);
      expect(errorForward, hasLength(1));
      final forwarded = errorForward.single;
      expect(forwarded['connectionId'], equals(41));
      final error = forwarded['message'] as error_msg.Error;
      expect(error.requestTypeId, equals(MessageTypes.codeCall));
      expect(error.requestId, equals(8001));
      expect(error.error, equals(wamp_core.Error.runtimeError));
      expect(error.arguments, equals(['boom']));
    });

    test(
      'preserves lazy invocation error payload without decoding on Dart fallback',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final callerState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        callerState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 711;
        final calleeState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        calleeState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 712;

        _openSession(
          stateStore,
          sessionId: 711,
          listener: listener,
          connectionId: 41,
        );
        _openSession(
          stateStore,
          sessionId: 712,
          listener: listener,
          connectionId: 42,
        );
        await Future<void>.delayed(Duration.zero);

        final registerReply = ReceivePort();
        stateStore.commandPort.send(
          ProcedureRegisterCommand(
            realmUri: 'realm1',
            sessionId: 712,
            procedure: 'com.example.lazy.fail',
            details: const {},
            replyPort: registerReply.sendPort,
          ),
        );
        await registerReply.first;
        registerReply.close();

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );
        final call = call_msg.Call(8101, 'com.example.lazy.fail');

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callerState,
          message: call,
          connectionId: 41,
        );
        await Future<void>.delayed(Duration.zero);

        final invocationForward = _extractForwardMessages(bossMessages);
        expect(invocationForward, hasLength(1));
        final invocation =
            invocationForward.single['message'] as invocation_msg.Invocation;
        final invocationId = invocation.requestId;
        bossMessages.clear();

        final argsBytes = _jsonFragmentBytes(const ['boom']);
        final kwargsBytes = _jsonFragmentBytes(const {'worker': 5});
        var decodeCount = 0;
        final invocationError = error_msg.Error(
          MessageTypes.codeInvocation,
          invocationId,
          {},
          wamp_core.Error.runtimeError,
        );
        invocationError.setLazyPayload(
          argumentsBytes: argsBytes,
          argumentsDecoder: (_) {
            decodeCount += 1;
            return const ['boom'];
          },
          argumentsKeywordsBytes: kwargsBytes,
          argumentsKeywordsDecoder: (_) {
            decodeCount += 1;
            return const {'worker': 5};
          },
          encoding: LazyPayloadEncoding.json,
        );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: calleeState,
          message: invocationError,
          connectionId: 42,
        );
        await Future<void>.delayed(Duration.zero);

        final errorForward = _extractForwardMessages(bossMessages);
        expect(errorForward, hasLength(1));
        final forwarded = errorForward.single['message'] as error_msg.Error;
        expect(forwarded.debugEncodedArgumentsBytes, orderedEquals(argsBytes));
        expect(
          forwarded.debugEncodedArgumentsKeywordsBytes,
          orderedEquals(kwargsBytes),
        );
        expect(decodeCount, 0);
      },
    );

    test('supports progressive call results when caller opts in', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final callerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      callerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 751;
      final calleeState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      calleeState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 752;

      _openSession(
        stateStore,
        sessionId: 751,
        listener: listener,
        connectionId: 111,
      );
      _openSession(
        stateStore,
        sessionId: 752,
        listener: listener,
        connectionId: 112,
      );
      await Future<void>.delayed(Duration.zero);

      final registerReply = ReceivePort();
      stateStore.commandPort.send(
        ProcedureRegisterCommand(
          realmUri: 'realm1',
          sessionId: 752,
          procedure: 'com.example.progress',
          details: const {},
          replyPort: registerReply.sendPort,
        ),
      );
      await registerReply.first;
      registerReply.close();

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      final call = call_msg.Call(9601, 'com.example.progress')
        ..options = call_msg.CallOptions(receiveProgress: true);

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: callerState,
        message: call,
        connectionId: 111,
      );
      await Future<void>.delayed(Duration.zero);

      final invocationForward = _extractForwardMessages(bossMessages);
      expect(invocationForward, hasLength(1));
      final invocation =
          invocationForward.single['message'] as invocation_msg.Invocation;
      final invocationId = invocation.requestId;
      bossMessages.clear();

      final progressiveYield = yield_msg.Yield(
        invocationId,
        options: yield_msg.YieldOptions(progress: true),
        arguments: [1],
      );

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: calleeState,
        message: progressiveYield,
        connectionId: 112,
      );
      await Future<void>.delayed(Duration.zero);

      var forwarded = _extractForwardMessages(bossMessages);
      expect(forwarded, hasLength(1));
      var result = forwarded.single['message'] as result_msg.Result;
      expect(result.callRequestId, equals(9601));
      expect(result.details.progress, isTrue);
      expect(result.arguments, equals([1]));
      bossMessages.clear();

      final finalYield = yield_msg.Yield(invocationId, arguments: [2]);

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: calleeState,
        message: finalYield,
        connectionId: 112,
      );
      await Future<void>.delayed(Duration.zero);

      forwarded = _extractForwardMessages(bossMessages);
      expect(forwarded, hasLength(1));
      result = forwarded.single['message'] as result_msg.Result;
      expect(result.details.progress, isFalse);
      expect(result.arguments, equals([2]));

      final invocationRecord = await realmContexts
          .contextFor('realm1')
          .getInvocation(invocationId);
      expect(invocationRecord, isNull);
    });

    test(
      'pins progressive invocation chunks and freezes initiating options',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final callerState =
            createWorkerStateForTest(
                    listener: listener,
                    listenerSettings: routerSettings.listeners.first,
                  )
                  as WorkerConnectionState
              ..serializer = NativeMessageSerializer.json
              ..phase = HandshakePhase.open
              ..realmUri = 'realm1'
              ..realmSettings = routerSettings.realms.first
              ..sessionId = 761;
        final calleeA =
            createWorkerStateForTest(
                    listener: listener,
                    listenerSettings: routerSettings.listeners.first,
                  )
                  as WorkerConnectionState
              ..serializer = NativeMessageSerializer.json
              ..phase = HandshakePhase.open
              ..realmUri = 'realm1'
              ..realmSettings = routerSettings.realms.first
              ..sessionId = 762;
        _openSession(
          stateStore,
          sessionId: 761,
          listener: listener,
          connectionId: 116,
        );
        _openSession(
          stateStore,
          sessionId: 762,
          listener: listener,
          connectionId: 117,
        );
        _openSession(
          stateStore,
          sessionId: 763,
          listener: listener,
          connectionId: 118,
        );
        await Future<void>.delayed(Duration.zero);

        Future<void> registerCallee(int sessionId) async {
          final reply = ReceivePort();
          stateStore.commandPort.send(
            ProcedureRegisterCommand(
              realmUri: 'realm1',
              sessionId: sessionId,
              procedure: 'com.example.progressive_upload',
              details: const {'invoke': 'roundrobin'},
              replyPort: reply.sendPort,
            ),
          );
          await reply.first;
          reply.close();
        }

        await registerCallee(762);
        await registerCallee(763);
        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );
        addTearDown(realmContexts.dispose);

        final connectionStates = <int, WorkerConnectionState>{
          116: callerState,
          117: calleeA,
        };
        final takenHandles = <int>[];
        var nextHandle = 388;
        Future<invocation_msg.Invocation> sendChunk(call_msg.Call chunk) async {
          final incoming = NativeIncomingMessage.test(
            serializer: NativeMessageSerializer.json,
            message: chunk,
            handle: nextHandle++,
            onTake: (handle) {
              takenHandles.add(handle);
              return handle;
            },
          );
          await handleSessionMessageForTest(
            bossPort: bossPort.sendPort,
            statePort: stateStore.commandPort,
            realmContexts: realmContexts,
            connectionStates: connectionStates,
            state: callerState,
            message: chunk,
            connectionId: 116,
            incomingMessage: incoming,
          );
          await Future<void>.delayed(Duration.zero);
          expect(
            bossMessages.where(
              (message) =>
                  message['type'] == 'worker_forward_native_invocation',
            ),
            isEmpty,
          );
          final forwards = _extractForwardMessages(bossMessages);
          expect(forwards, hasLength(1));
          expect(forwards.single['connectionId'], equals(117));
          bossMessages.clear();
          return forwards.single['message'] as invocation_msg.Invocation;
        }

        final first = await sendChunk(
          call_msg.Call(
            9701,
            'com.example.progressive_upload',
            options: call_msg.CallOptions(
              progress: true,
              receiveProgress: true,
              discloseMe: true,
              pptScheme: 'wamp',
              pptSerializer: 'cbor',
              custom: const {'trace_id': 'initial'},
            ),
            arguments: const ['chunk-1'],
          ),
        );
        expect(first.details.progress, isTrue);
        expect(first.details.receiveProgress, isTrue);
        expect(first.details.caller, equals(761));
        expect(first.details.pptSerializer, equals('cbor'));
        expect(first.details.custom['trace_id'], equals('initial'));

        final second = await sendChunk(
          call_msg.Call(
            9701,
            'com.example.progressive_upload',
            options: call_msg.CallOptions(
              progress: true,
              receiveProgress: false,
              discloseMe: false,
              pptScheme: 'changed',
              pptSerializer: 'changed',
              custom: const {'trace_id': 'changed'},
            ),
            arguments: const ['chunk-2'],
          ),
        );
        expect(second.requestId, equals(first.requestId));
        expect(second.registrationId, equals(first.registrationId));
        expect(second.details.progress, isTrue);
        expect(second.details.receiveProgress, isTrue);
        expect(second.details.caller, equals(761));
        expect(second.details.pptScheme, equals('wamp'));
        expect(second.details.pptSerializer, equals('cbor'));
        expect(second.details.custom['trace_id'], equals('initial'));

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callerState,
          message: call_msg.Call(
            9701,
            'com.example.changed',
            options: call_msg.CallOptions(progress: true),
          ),
          connectionId: 116,
        );
        await Future<void>.delayed(Duration.zero);
        var rejected = _collectWorkerSends(bossMessages);
        expect(rejected, hasLength(1));
        expect(rejected.single['connectionId'], equals(116));
        var rejectedFrame =
            jsonDecode(utf8.decode(rejected.single['payload'] as Uint8List))
                as List<dynamic>;
        expect(rejectedFrame[4], equals(wamp_core.Error.invalidArgument));
        bossMessages.clear();

        final last = await sendChunk(
          call_msg.Call(
            9701,
            'com.example.progressive_upload',
            options: call_msg.CallOptions(progress: false),
            arguments: const ['chunk-3'],
          ),
        );
        expect(last.requestId, equals(first.requestId));
        expect(last.registrationId, equals(first.registrationId));
        expect(last.details.progress, isFalse);
        expect(last.details.receiveProgress, isTrue);
        expect(takenHandles, isEmpty);

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callerState,
          message: call_msg.Call(
            9701,
            'com.example.progressive_upload',
            options: call_msg.CallOptions(progress: true),
          ),
          connectionId: 116,
        );
        await Future<void>.delayed(Duration.zero);
        rejected = _collectWorkerSends(bossMessages);
        expect(rejected, hasLength(1));
        expect(rejected.single['connectionId'], equals(116));
        rejectedFrame =
            jsonDecode(utf8.decode(rejected.single['payload'] as Uint8List))
                as List<dynamic>;
        expect(rejectedFrame[4], equals(wamp_core.Error.invalidArgument));
        bossMessages.clear();

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: calleeA,
          message: yield_msg.Yield(first.requestId),
          connectionId: 117,
        );
        await Future<void>.delayed(Duration.zero);
        expect(
          await realmContexts
              .contextFor('realm1')
              .getInvocation(first.requestId),
          isNull,
        );
      },
    );

    test('resets Dealer call timeout after progressive activity', () async {
      final listener = _buildListener();
      _openSession(
        stateStore,
        sessionId: 771,
        listener: listener,
        connectionId: 121,
      );
      _openSession(
        stateStore,
        sessionId: 772,
        listener: listener,
        connectionId: 122,
      );
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      addTearDown(realmContexts.dispose);
      final context = realmContexts.contextFor('realm1');
      await context.registerProcedure(
        sessionId: 772,
        procedure: 'com.example.timeout',
        details: const {},
      );
      final timeoutEvent = stateStore.invocationTimeoutEvents.first;
      final dispatch = await context.dispatchInvocation(
        callerSessionId: 771,
        requestId: 9801,
        procedure: 'com.example.timeout',
        options: const {'timeout': 80},
      );

      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(await context.touchInvocation(dispatch.invocationId), isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(
        await context.getInvocation(dispatch.invocationId),
        isNotNull,
        reason: 'progressive activity must reset the inactivity deadline',
      );

      final event = await timeoutEvent.timeout(
        const Duration(milliseconds: 100),
      );
      expect(event.invocationId, dispatch.invocationId);
      expect(event.callerRequestId, 9801);
      expect(event.callerConnectionId, 121);
      expect(event.calleeConnectionId, 122);
      expect(await context.getInvocation(dispatch.invocationId), isNull);
    });

    test('forward_timeout leaves timeout ownership with the Callee', () async {
      final listener = _buildListener();
      _openSession(
        stateStore,
        sessionId: 781,
        listener: listener,
        connectionId: 123,
      );
      _openSession(
        stateStore,
        sessionId: 782,
        listener: listener,
        connectionId: 124,
      );
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      addTearDown(realmContexts.dispose);
      final context = realmContexts.contextFor('realm1');
      await context.registerProcedure(
        sessionId: 782,
        procedure: 'com.example.forwarded_timeout',
        details: const {'forward_timeout': true},
      );
      final timeoutEvents = <InvocationTimeoutEvent>[];
      final subscription = stateStore.invocationTimeoutEvents.listen(
        timeoutEvents.add,
      );
      addTearDown(subscription.cancel);

      final dispatch = await context.dispatchInvocation(
        callerSessionId: 781,
        requestId: 9802,
        procedure: 'com.example.forwarded_timeout',
        options: const {'timeout': 30},
      );
      expect(dispatch.timeoutForwarded, isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(timeoutEvents, isEmpty);
      expect(await context.getInvocation(dispatch.invocationId), isNotNull);
      await context.completeInvocation(dispatch.invocationId);
    });

    test('handles UNSUBSCRIBE by removing subscription', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final workerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      workerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 88;

      _openSession(stateStore, sessionId: 88, listener: listener);
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      final subscribe = subscribe_msg.Subscribe(3001, 'com.myapp.topic');
      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: workerState,
        message: subscribe,
        connectionId: 55,
      );
      await Future<void>.delayed(Duration.zero);

      final subscribedSend = _extractWorkerSend(bossMessages);
      final subscribedPayload = subscribedSend['payload'] as Uint8List;
      final subscribedFrame =
          jsonDecode(utf8.decode(subscribedPayload)) as List<dynamic>;
      final subscriptionId = subscribedFrame[2] as int;
      bossMessages.clear();

      final unsubscribe = unsubscribe_msg.Unsubscribe(3002, subscriptionId);
      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: workerState,
        message: unsubscribe,
        connectionId: 55,
      );
      await Future<void>.delayed(Duration.zero);

      final workerSend = _extractWorkerSend(bossMessages);
      final payload = workerSend['payload'] as Uint8List;
      final frame = jsonDecode(utf8.decode(payload)) as List<dynamic>;
      expect(frame.first, equals(MessageTypes.codeUnsubscribed));
      expect(frame[1], equals(3002));

      final snapshot = await _fetchSnapshot(stateStore.commandPort);
      expect(snapshot.subscriptions, isEmpty);
    });

    test('returns error when unsubscribing foreign subscription', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final workerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      workerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 99;

      _openSession(stateStore, sessionId: 99, listener: listener);
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );

      final unsubscribe = unsubscribe_msg.Unsubscribe(3010, 4242);
      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: workerState,
        message: unsubscribe,
        connectionId: 56,
      );
      await Future<void>.delayed(Duration.zero);

      final workerSend = _extractWorkerSend(bossMessages);
      final payload = workerSend['payload'] as Uint8List;
      final frame = jsonDecode(utf8.decode(payload)) as List<dynamic>;
      expect(frame.first, equals(MessageTypes.codeError));
      expect(frame[1], equals(MessageTypes.codeUnsubscribe));
      expect(frame[2], equals(3010));
      expect(frame[4], equals(wamp_core.Error.noSuchSubscription));
    });

    test('handles UNREGISTER by removing registration', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final workerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      workerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 111;

      _openSession(stateStore, sessionId: 111, listener: listener);
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      final register = register_msg.Register(6001, 'com.myapp.proc');
      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: workerState,
        message: register,
        connectionId: 57,
      );
      await Future<void>.delayed(Duration.zero);

      final registeredSend = _extractWorkerSend(bossMessages);
      final registeredPayload = registeredSend['payload'] as Uint8List;
      final registeredFrame =
          jsonDecode(utf8.decode(registeredPayload)) as List<dynamic>;
      final registrationId = registeredFrame[2] as int;
      bossMessages.clear();

      final unregister = unregister_msg.Unregister(6002, registrationId);
      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: workerState,
        message: unregister,
        connectionId: 57,
      );
      await Future<void>.delayed(Duration.zero);

      final workerSend = _extractWorkerSend(bossMessages);
      final payload = workerSend['payload'] as Uint8List;
      final frame = jsonDecode(utf8.decode(payload)) as List<dynamic>;
      expect(frame.first, equals(MessageTypes.codeUnregistered));
      expect(frame[1], equals(6002));

      final snapshot = await _fetchSnapshot(stateStore.commandPort);
      expect(snapshot.registrations, isEmpty);
    });

    test('returns error when unregistering foreign registration', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final workerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      workerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 222;

      _openSession(stateStore, sessionId: 222, listener: listener);
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );

      final unregister = unregister_msg.Unregister(7001, 5150);
      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: workerState,
        message: unregister,
        connectionId: 58,
      );
      await Future<void>.delayed(Duration.zero);

      final workerSend = _extractWorkerSend(bossMessages);
      final payload = workerSend['payload'] as Uint8List;
      final frame = jsonDecode(utf8.decode(payload)) as List<dynamic>;
      expect(frame.first, equals(MessageTypes.codeError));
      expect(frame[1], equals(MessageTypes.codeUnregister));
      expect(frame[2], equals(7001));
      expect(frame[4], equals(wamp_core.Error.noSuchRegistration));
    });

    test('responds with unknown error when SUBSCRIBE handler throws', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final workerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      workerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 301;

      _openSession(stateStore, sessionId: 301, listener: listener);
      await Future<void>.delayed(Duration.zero);

      final realmContexts = _ThrowingRealmContextCache.subscribe();
      addTearDown(realmContexts.dispose);

      final subscribe = subscribe_msg.Subscribe(4001, 'com.myapp.fail');
      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: workerState,
        message: subscribe,
        connectionId: 33,
      );
      await Future<void>.delayed(Duration.zero);

      final workerSend = _extractWorkerSend(bossMessages);
      final payload = workerSend['payload'] as Uint8List;
      final frame = jsonDecode(utf8.decode(payload)) as List<dynamic>;
      expect(frame.first, equals(MessageTypes.codeError));
      expect(frame[1], equals(MessageTypes.codeSubscribe));
      expect(frame[2], equals(4001));
      expect(frame[4], equals('wamp.error.unknown'));
      final details = frame[3] as Map<String, dynamic>;
      expect(details['message'], contains('subscribe failure'));
    });

    test('responds with unknown error when REGISTER handler throws', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final workerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      workerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 302;

      _openSession(stateStore, sessionId: 302, listener: listener);
      await Future<void>.delayed(Duration.zero);

      final realmContexts = _ThrowingRealmContextCache.register();
      addTearDown(realmContexts.dispose);

      final register = register_msg.Register(5001, 'com.myapp.fail');
      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: workerState,
        message: register,
        connectionId: 34,
      );
      await Future<void>.delayed(Duration.zero);

      final workerSend = _extractWorkerSend(bossMessages);
      final payload = workerSend['payload'] as Uint8List;
      final frame = jsonDecode(utf8.decode(payload)) as List<dynamic>;
      expect(frame.first, equals(MessageTypes.codeError));
      expect(frame[1], equals(MessageTypes.codeRegister));
      expect(frame[2], equals(5001));
      expect(frame[4], equals('wamp.error.unknown'));
      final details = frame[3] as Map<String, dynamic>;
      expect(details['message'], contains('register failure'));
    });
  });

  group('Meta events', () {
    test('emits subscription meta events on subscribe/unsubscribe', () async {
      final subscriptionEvents = <SubscriptionMetaEvent>[];
      final sub = stateStore.subscriptionMetaEvents.listen(
        subscriptionEvents.add,
      );
      addTearDown(sub.cancel);

      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final workerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      workerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 901;

      _openSession(stateStore, sessionId: 901, listener: listener);
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: workerState,
        message: subscribe_msg.Subscribe(5001, 'com.meta.topic'),
        connectionId: 51,
      );
      await Future<void>.delayed(Duration.zero);

      final subscribedFrame =
          jsonDecode(
                utf8.decode(
                  _extractWorkerSend(bossMessages)['payload'] as Uint8List,
                ),
              )
              as List<dynamic>;
      final subscriptionId = subscribedFrame[2] as int;
      bossMessages.clear();

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: workerState,
        message: unsubscribe_msg.Unsubscribe(5002, subscriptionId),
        connectionId: 51,
      );
      await Future<void>.delayed(Duration.zero);

      expect(subscriptionEvents, hasLength(4));
      expect(
        subscriptionEvents.map((event) => event.type),
        orderedEquals([
          SubscriptionMetaEventType.created,
          SubscriptionMetaEventType.subscribed,
          SubscriptionMetaEventType.unsubscribed,
          SubscriptionMetaEventType.deleted,
        ]),
      );
      expect(subscriptionEvents.first.subscriptionId, equals(subscriptionId));
      expect(subscriptionEvents.first.sessionId, equals(901));
    });

    test('emits registration meta events on register/unregister', () async {
      final registrationEvents = <RegistrationMetaEvent>[];
      final sub = stateStore.registrationMetaEvents.listen(
        registrationEvents.add,
      );
      addTearDown(sub.cancel);

      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final workerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      workerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 902;

      _openSession(stateStore, sessionId: 902, listener: listener);
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: workerState,
        message: register_msg.Register(5101, 'com.meta.proc'),
        connectionId: 61,
      );
      await Future<void>.delayed(Duration.zero);

      final registeredFrame =
          jsonDecode(
                utf8.decode(
                  _extractWorkerSend(bossMessages)['payload'] as Uint8List,
                ),
              )
              as List<dynamic>;
      final registrationId = registeredFrame[2] as int;
      bossMessages.clear();

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: workerState,
        message: unregister_msg.Unregister(5102, registrationId),
        connectionId: 61,
      );
      await Future<void>.delayed(Duration.zero);

      expect(registrationEvents, hasLength(4));
      expect(
        registrationEvents.map((event) => event.type),
        orderedEquals([
          RegistrationMetaEventType.created,
          RegistrationMetaEventType.registered,
          RegistrationMetaEventType.unregistered,
          RegistrationMetaEventType.deleted,
        ]),
      );
      expect(registrationEvents.first.registrationId, equals(registrationId));
      expect(registrationEvents.first.sessionId, equals(902));
    });

    test('emits shared registration meta events with the group id', () async {
      final registrationEvents = <RegistrationMetaEvent>[];
      final sub = stateStore.registrationMetaEvents.listen(
        registrationEvents.add,
      );
      addTearDown(sub.cancel);

      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final calleeA =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      calleeA
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 903;

      final calleeB =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      calleeB
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 904;

      _openSession(stateStore, sessionId: 903, listener: listener);
      _openSession(stateStore, sessionId: 904, listener: listener);
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      addTearDown(realmContexts.dispose);

      Future<int> register({
        required WorkerConnectionState callee,
        required int connectionId,
        required int requestId,
      }) async {
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callee,
          message: register_msg.Register(
            requestId,
            'com.shared.proc',
            options: register_msg.RegisterOptions(
              invoke: register_msg.RegisterOptions.invocationPolicyRoundRobin,
            ),
          ),
          connectionId: connectionId,
        );
        await Future<void>.delayed(Duration.zero);
        final registeredFrame =
            jsonDecode(
                  utf8.decode(
                    _extractWorkerSend(bossMessages)['payload'] as Uint8List,
                  ),
                )
                as List<dynamic>;
        bossMessages.clear();
        expect(registeredFrame.first, equals(MessageTypes.codeRegistered));
        return registeredFrame[2] as int;
      }

      Future<void> unregister({
        required WorkerConnectionState callee,
        required int connectionId,
        required int requestId,
        required int registrationId,
      }) async {
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callee,
          message: unregister_msg.Unregister(requestId, registrationId),
          connectionId: connectionId,
        );
        await Future<void>.delayed(Duration.zero);
        final frame =
            jsonDecode(
                  utf8.decode(
                    _extractWorkerSend(bossMessages)['payload'] as Uint8List,
                  ),
                )
                as List<dynamic>;
        bossMessages.clear();
        expect(frame.first, equals(MessageTypes.codeUnregistered));
        expect(frame[1], equals(requestId));
      }

      final registrationIdA = await register(
        callee: calleeA,
        connectionId: 71,
        requestId: 5201,
      );
      final registrationIdB = await register(
        callee: calleeB,
        connectionId: 72,
        requestId: 5202,
      );

      await unregister(
        callee: calleeB,
        connectionId: 72,
        requestId: 5203,
        registrationId: registrationIdB,
      );
      await unregister(
        callee: calleeA,
        connectionId: 71,
        requestId: 5204,
        registrationId: registrationIdA,
      );

      expect(registrationEvents, hasLength(6));
      expect(
        registrationEvents.map((event) => event.type),
        orderedEquals([
          RegistrationMetaEventType.created,
          RegistrationMetaEventType.registered,
          RegistrationMetaEventType.registered,
          RegistrationMetaEventType.unregistered,
          RegistrationMetaEventType.unregistered,
          RegistrationMetaEventType.deleted,
        ]),
      );
      expect(
        registrationEvents.map((event) => event.registrationId),
        orderedEquals([
          registrationIdA,
          registrationIdA,
          registrationIdA,
          registrationIdA,
          registrationIdA,
          registrationIdA,
        ]),
      );
      expect(
        registrationEvents.map((event) => event.created).toSet(),
        hasLength(1),
      );
      expect(
        registrationEvents.map((event) => event.sessionId),
        orderedEquals([903, 903, 904, 904, 903, 903]),
      );
    });
  });

  group('Advanced profile placeholders', () {
    test('routes wildcard subscriptions respecting priority order', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final publisherState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      publisherState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 9011;

      _openSession(
        stateStore,
        sessionId: 9011,
        listener: listener,
        connectionId: 111,
      );
      _openSession(
        stateStore,
        sessionId: 9012,
        listener: listener,
        connectionId: 112,
      );
      _openSession(
        stateStore,
        sessionId: 9013,
        listener: listener,
        connectionId: 113,
      );
      _openSession(
        stateStore,
        sessionId: 9014,
        listener: listener,
        connectionId: 114,
      );
      _openSession(
        stateStore,
        sessionId: 9015,
        listener: listener,
        connectionId: 115,
      );
      _openSession(
        stateStore,
        sessionId: 9016,
        listener: listener,
        connectionId: 116,
      );
      await Future<void>.delayed(Duration.zero);

      Future<int> addSubscription({
        required int sessionId,
        required String topic,
        required TopicMatchPolicy policy,
        Map<String, Object?> details = const {},
      }) async {
        final reply = ReceivePort();
        stateStore.commandPort.send(
          SubscriptionAddCommand(
            realmUri: 'realm1',
            sessionId: sessionId,
            topic: topic,
            matchPolicy: policy,
            details: details,
            replyPort: reply.sendPort,
          ),
        );
        final id = await reply.first as int;
        reply.close();
        return id;
      }

      final exactId = await addSubscription(
        sessionId: 9012,
        topic: 'com.advanced.topic',
        policy: TopicMatchPolicy.exact,
      );
      final prefixLongId = await addSubscription(
        sessionId: 9013,
        topic: 'com.advanced.',
        policy: TopicMatchPolicy.prefix,
        details: const {'match': 'prefix'},
      );
      final prefixShortId = await addSubscription(
        sessionId: 9014,
        topic: 'com.',
        policy: TopicMatchPolicy.prefix,
        details: const {'match': 'prefix'},
      );
      final wildcardSpecificId = await addSubscription(
        sessionId: 9015,
        topic: 'com.advanced.',
        policy: TopicMatchPolicy.wildcard,
        details: const {'match': 'wildcard'},
      );
      final wildcardGenericId = await addSubscription(
        sessionId: 9016,
        topic: 'com..topic',
        policy: TopicMatchPolicy.wildcard,
        details: const {'match': 'wildcard'},
      );

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      addTearDown(realmContexts.dispose);

      final publish = publish_msg.Publish(
        99001,
        'com.advanced.topic',
        arguments: const ['payload'],
      );

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: publisherState,
        message: publish,
        connectionId: 111,
      );
      await Future<void>.delayed(Duration.zero);

      final forwards = _extractForwardMessages(bossMessages);
      expect(forwards, hasLength(5));
      final connectionOrder = forwards
          .map((forward) => forward['connectionId'])
          .toList();
      expect(connectionOrder, equals([112, 113, 114, 115, 116]));

      final subscriptionOrder = forwards
          .map(
            (forward) => (forward['message'] as event_msg.Event).subscriptionId,
          )
          .toList();
      expect(
        subscriptionOrder,
        equals([
          exactId,
          prefixLongId,
          prefixShortId,
          wildcardSpecificId,
          wildcardGenericId,
        ]),
      );
    });

    test(
      'wildcard subscription ordering favors literal block priorities',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final publisherState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        publisherState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 9311;

        final subscriberState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        subscriberState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 9312;

        _openSession(
          stateStore,
          sessionId: 9311,
          listener: listener,
          connectionId: 141,
        );
        _openSession(
          stateStore,
          sessionId: 9312,
          listener: listener,
          connectionId: 142,
        );
        await Future<void>.delayed(Duration.zero);

        Future<int> addWildcard(String topic) async {
          final reply = ReceivePort();
          stateStore.commandPort.send(
            SubscriptionAddCommand(
              realmUri: 'realm1',
              sessionId: 9312,
              topic: topic,
              matchPolicy: TopicMatchPolicy.wildcard,
              details: const {'match': 'wildcard'},
              replyPort: reply.sendPort,
            ),
          );
          final id = await reply.first as int;
          reply.close();
          return id;
        }

        final firstId = await addWildcard('a1.b2..d4.e5');
        final secondId = await addWildcard('a1.b2.c3..e5');

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );
        addTearDown(realmContexts.dispose);

        final publish = publish_msg.Publish(
          99011,
          'a1.b2.c3.d4.e5',
          arguments: const ['payload'],
        );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: publisherState,
          message: publish,
          connectionId: 141,
        );
        await Future<void>.delayed(Duration.zero);

        final forwards = _extractForwardMessages(bossMessages);
        expect(forwards, hasLength(2));
        expect(
          forwards
              .map(
                (forward) =>
                    (forward['message'] as event_msg.Event).subscriptionId,
              )
              .toList(),
          equals([firstId, secondId]),
        );
      },
    );

    test('dispatches shared registrations using round-robin policy', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final callerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      callerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 9101;

      final calleeA =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      calleeA
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 9102;

      final calleeB =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      calleeB
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 9103;

      final calleeC =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      calleeC
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 9104;

      _openSession(
        stateStore,
        sessionId: 9101,
        listener: listener,
        connectionId: 121,
      );
      _openSession(
        stateStore,
        sessionId: 9102,
        listener: listener,
        connectionId: 122,
      );
      _openSession(
        stateStore,
        sessionId: 9103,
        listener: listener,
        connectionId: 123,
      );
      _openSession(
        stateStore,
        sessionId: 9104,
        listener: listener,
        connectionId: 124,
      );
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      addTearDown(realmContexts.dispose);

      final roundRobinOptions = register_msg.RegisterOptions(
        invoke: register_msg.RegisterOptions.invocationPolicyRoundRobin,
      );

      Future<void> registerCallee(
        WorkerConnectionState callee,
        int connectionId,
        int requestId,
      ) async {
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callee,
          message: register_msg.Register(
            requestId,
            'com.advanced.shared',
            options: roundRobinOptions,
          ),
          connectionId: connectionId,
        );
        await Future<void>.delayed(Duration.zero);
        bossMessages.clear();
      }

      await registerCallee(calleeA, 122, 9501);
      await registerCallee(calleeB, 123, 9502);
      await registerCallee(calleeC, 124, 9503);

      Future<int> placeCall(int requestId, int expectedConnectionId) async {
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callerState,
          message: call_msg.Call(requestId, 'com.advanced.shared'),
          connectionId: 121,
        );
        await Future<void>.delayed(Duration.zero);
        final forwards = _extractForwardMessages(bossMessages);
        expect(forwards, hasLength(1));
        final forward = forwards.single;
        expect(forward['connectionId'], equals(expectedConnectionId));
        final invocation = forward['message'] as invocation_msg.Invocation;
        bossMessages.clear();
        return invocation.requestId;
      }

      Future<void> completeInvocation(
        int invocationId,
        WorkerConnectionState callee,
        int connectionId,
      ) async {
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callee,
          message: yield_msg.Yield(invocationId),
          connectionId: connectionId,
        );
        await Future<void>.delayed(Duration.zero);
        bossMessages.clear();
      }

      final firstInvocation = await placeCall(9601, 122); // callee A
      await completeInvocation(firstInvocation, calleeA, 122);

      final secondInvocation = await placeCall(9602, 123); // callee B
      await completeInvocation(secondInvocation, calleeB, 123);

      final thirdInvocation = await placeCall(9603, 124); // callee C
      await completeInvocation(thirdInvocation, calleeC, 124);

      final fourthInvocation = await placeCall(
        9604,
        122,
      ); // cycle back to callee A
      await completeInvocation(fourthInvocation, calleeA, 122);
    });

    test('wildcard registrations prefer longer literal segments', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final callerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      callerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 9201;

      final calleeGeneral =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      calleeGeneral
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 9202;

      final calleeSpecific =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      calleeSpecific
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 9203;

      _openSession(
        stateStore,
        sessionId: 9201,
        listener: listener,
        connectionId: 151,
      );
      _openSession(
        stateStore,
        sessionId: 9202,
        listener: listener,
        connectionId: 152,
      );
      _openSession(
        stateStore,
        sessionId: 9203,
        listener: listener,
        connectionId: 153,
      );
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      addTearDown(realmContexts.dispose);

      Future<void> registerWildcard(
        WorkerConnectionState callee,
        int connectionId,
        int requestId,
        String procedure,
      ) async {
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callee,
          message: register_msg.Register(
            requestId,
            procedure,
            options: register_msg.RegisterOptions(match: 'wildcard'),
          ),
          connectionId: connectionId,
        );
        await Future<void>.delayed(Duration.zero);
        bossMessages.clear();
      }

      await registerWildcard(calleeGeneral, 152, 9701, 'a1.b2..d4.e5');
      await registerWildcard(calleeSpecific, 153, 9702, 'a1.b2.c3..e5');

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: callerState,
        message: call_msg.Call(9711, 'a1.b2.c3.d4.e5'),
        connectionId: 151,
      );
      await Future<void>.delayed(Duration.zero);

      var forwards = _extractForwardMessages(bossMessages);
      expect(forwards, hasLength(1));
      expect(forwards.single['connectionId'], equals(153));
      bossMessages.clear();

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: callerState,
        message: call_msg.Call(9712, 'a1.b2.z3.d4.e5'),
        connectionId: 151,
      );
      await Future<void>.delayed(Duration.zero);

      forwards = _extractForwardMessages(bossMessages);
      expect(forwards, hasLength(1));
      expect(forwards.single['connectionId'], equals(152));
    });

    test('prefers first/last invocation policies', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final callerState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      callerState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 9201;

      final firstCallee =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      firstCallee
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 9202;

      final secondCallee =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      secondCallee
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 9203;

      final thirdCallee =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      thirdCallee
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 9204;

      _openSession(
        stateStore,
        sessionId: 9201,
        listener: listener,
        connectionId: 131,
      );
      _openSession(
        stateStore,
        sessionId: 9202,
        listener: listener,
        connectionId: 132,
      );
      _openSession(
        stateStore,
        sessionId: 9203,
        listener: listener,
        connectionId: 133,
      );
      _openSession(
        stateStore,
        sessionId: 9204,
        listener: listener,
        connectionId: 134,
      );
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      addTearDown(realmContexts.dispose);

      Future<void> registerProcedure({
        required WorkerConnectionState callee,
        required int connectionId,
        required int requestId,
        required String procedure,
        required register_msg.RegisterOptions options,
      }) async {
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callee,
          message: register_msg.Register(
            requestId,
            procedure,
            options: options,
          ),
          connectionId: connectionId,
        );
        await Future<void>.delayed(Duration.zero);
        bossMessages.clear();
      }

      Future<int> invokeAndExpect({
        required int requestId,
        required String procedure,
        required int expectedConnectionId,
      }) async {
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callerState,
          message: call_msg.Call(requestId, procedure),
          connectionId: 131,
        );
        await Future<void>.delayed(Duration.zero);
        final forwards = _extractForwardMessages(bossMessages);
        expect(forwards, hasLength(1));
        final forward = forwards.single;
        expect(forward['connectionId'], equals(expectedConnectionId));
        final invocation = forward['message'] as invocation_msg.Invocation;
        bossMessages.clear();
        return invocation.requestId;
      }

      Future<void> completeInvocation({
        required int invocationId,
        required WorkerConnectionState callee,
        required int connectionId,
      }) async {
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: callee,
          message: yield_msg.Yield(invocationId),
          connectionId: connectionId,
        );
        await Future<void>.delayed(Duration.zero);
        bossMessages.clear();
      }

      // First policy: always choose first callee.
      const procedureFirst = 'com.advanced.policy.first';
      final firstPolicyOptions = register_msg.RegisterOptions(
        invoke: register_msg.RegisterOptions.invocationPolicyFirst,
      );
      await registerProcedure(
        callee: firstCallee,
        connectionId: 132,
        requestId: 9701,
        procedure: procedureFirst,
        options: firstPolicyOptions,
      );
      await registerProcedure(
        callee: secondCallee,
        connectionId: 133,
        requestId: 9702,
        procedure: procedureFirst,
        options: firstPolicyOptions,
      );

      var invocationId = await invokeAndExpect(
        requestId: 9711,
        procedure: procedureFirst,
        expectedConnectionId: 132,
      );
      await completeInvocation(
        invocationId: invocationId,
        callee: firstCallee,
        connectionId: 132,
      );

      invocationId = await invokeAndExpect(
        requestId: 9712,
        procedure: procedureFirst,
        expectedConnectionId: 132,
      );
      await completeInvocation(
        invocationId: invocationId,
        callee: firstCallee,
        connectionId: 132,
      );

      // Last policy: choose most recently registered callee.
      const procedureLast = 'com.advanced.policy.last';
      final lastPolicyOptions = register_msg.RegisterOptions(
        invoke: register_msg.RegisterOptions.invocationPolicyLast,
      );

      await registerProcedure(
        callee: secondCallee,
        connectionId: 133,
        requestId: 9722,
        procedure: procedureLast,
        options: lastPolicyOptions,
      );

      await registerProcedure(
        callee: thirdCallee,
        connectionId: 134,
        requestId: 9723,
        procedure: procedureLast,
        options: lastPolicyOptions,
      );

      invocationId = await invokeAndExpect(
        requestId: 9724,
        procedure: procedureLast,
        expectedConnectionId: 134,
      );
      await completeInvocation(
        invocationId: invocationId,
        callee: thirdCallee,
        connectionId: 134,
      );

      invocationId = await invokeAndExpect(
        requestId: 9725,
        procedure: procedureLast,
        expectedConnectionId: 134,
      );
      await completeInvocation(
        invocationId: invocationId,
        callee: thirdCallee,
        connectionId: 134,
      );
    });

    test('enforces authid include/exclude lists for EVENT delivery', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final publisherState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      publisherState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 9290;

      final memberState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      memberState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 9291;

      final guestState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      guestState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 9292;

      final adminState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      adminState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 9293;

      _openSession(
        stateStore,
        sessionId: 9290,
        listener: listener,
        connectionId: 140,
        authId: 'publisher-user',
        authRole: 'member',
      );
      _openSession(
        stateStore,
        sessionId: 9291,
        listener: listener,
        connectionId: 141,
        authId: 'member-user',
        authRole: 'member',
      );
      _openSession(
        stateStore,
        sessionId: 9292,
        listener: listener,
        connectionId: 142,
        authId: 'guest-user',
        authRole: 'member',
      );
      _openSession(
        stateStore,
        sessionId: 9293,
        listener: listener,
        connectionId: 143,
        authId: 'admin-user',
        authRole: 'member',
      );
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      addTearDown(realmContexts.dispose);

      Future<int> subscribe({
        required WorkerConnectionState state,
        required int connectionId,
        required int requestId,
      }) async {
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: state,
          message: subscribe_msg.Subscribe(requestId, 'com.authid.topic'),
          connectionId: connectionId,
        );
        await Future<void>.delayed(Duration.zero);
        final frame =
            jsonDecode(
                  utf8.decode(
                    _extractWorkerSend(bossMessages)['payload'] as Uint8List,
                  ),
                )
                as List<dynamic>;
        bossMessages.clear();
        return frame[2] as int;
      }

      final memberSubscription = await subscribe(
        state: memberState,
        connectionId: 141,
        requestId: 9791,
      );
      final guestSubscription = await subscribe(
        state: guestState,
        connectionId: 142,
        requestId: 9792,
      );
      final adminSubscription = await subscribe(
        state: adminState,
        connectionId: 143,
        requestId: 9793,
      );

      final publish =
          publish_msg.Publish(
              98991,
              'com.authid.topic',
              arguments: const ['payload'],
            )
            ..options = publish_msg.PublishOptions(
              excludeAuthId: ['guest-user'],
              eligibleAuthId: ['member-user', 'guest-user'],
            );

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: publisherState,
        message: publish,
        connectionId: 140,
      );
      await Future<void>.delayed(Duration.zero);

      final forwards = _extractForwardMessages(bossMessages);
      expect(forwards, hasLength(1));
      final forward = forwards.single;
      expect(forward['connectionId'], equals(141));
      final event = forward['message'] as event_msg.Event;
      expect(event.subscriptionId, equals(memberSubscription));
      expect(event.arguments, equals(['payload']));

      final workerSends = _collectWorkerSends(bossMessages);
      expect(workerSends, isEmpty);

      expect(guestSubscription, isNotNull);
      expect(adminSubscription, isNotNull);
    });

    test(
      'enforces authrole include/exclude lists for EVENT delivery',
      () async {
        final bossMessages = <Map<String, Object?>>[];
        final bossPort = ReceivePort()
          ..listen((dynamic message) {
            if (message is Map<String, Object?>) {
              bossMessages.add(message);
            }
          });
        addTearDown(bossPort.close);

        final listener = _buildListener();
        final publisherState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        publisherState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 9300;

        final memberState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        memberState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 9301;

        final guestState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        guestState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 9302;

        final adminState =
            createWorkerStateForTest(
                  listener: listener,
                  listenerSettings: routerSettings.listeners.first,
                )
                as WorkerConnectionState;
        adminState
          ..serializer = NativeMessageSerializer.json
          ..phase = HandshakePhase.open
          ..realmUri = 'realm1'
          ..realmSettings = routerSettings.realms.first
          ..sessionId = 9303;

        _openSession(
          stateStore,
          sessionId: 9300,
          listener: listener,
          connectionId: 150,
          authRole: 'publisher',
        );
        _openSession(
          stateStore,
          sessionId: 9301,
          listener: listener,
          connectionId: 151,
          authRole: 'member',
        );
        _openSession(
          stateStore,
          sessionId: 9302,
          listener: listener,
          connectionId: 152,
          authRole: 'guest',
        );
        _openSession(
          stateStore,
          sessionId: 9303,
          listener: listener,
          connectionId: 153,
          authRole: 'admin',
        );
        await Future<void>.delayed(Duration.zero);

        final realmContexts = RealmContextCache(
          statePort: stateStore.commandPort,
        );
        addTearDown(realmContexts.dispose);

        Future<int> subscribe({
          required WorkerConnectionState state,
          required int connectionId,
          required int requestId,
        }) async {
          await handleSessionMessageForTest(
            bossPort: bossPort.sendPort,
            statePort: stateStore.commandPort,
            realmContexts: realmContexts,
            state: state,
            message: subscribe_msg.Subscribe(requestId, 'com.filters.topic'),
            connectionId: connectionId,
          );
          await Future<void>.delayed(Duration.zero);
          final frame =
              jsonDecode(
                    utf8.decode(
                      _extractWorkerSend(bossMessages)['payload'] as Uint8List,
                    ),
                  )
                  as List<dynamic>;
          bossMessages.clear();
          return frame[2] as int;
        }

        final memberSubscription = await subscribe(
          state: memberState,
          connectionId: 151,
          requestId: 9801,
        );
        final guestSubscription = await subscribe(
          state: guestState,
          connectionId: 152,
          requestId: 9802,
        );
        final adminSubscription = await subscribe(
          state: adminState,
          connectionId: 153,
          requestId: 9803,
        );

        final publish =
            publish_msg.Publish(
                99001,
                'com.filters.topic',
                arguments: const ['payload'],
              )
              ..options = publish_msg.PublishOptions(
                excludeAuthRole: ['guest'],
                eligibleAuthRole: ['member', 'guest'],
              );

        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: publisherState,
          message: publish,
          connectionId: 150,
        );
        await Future<void>.delayed(Duration.zero);

        final forwards = _extractForwardMessages(bossMessages);
        expect(forwards, hasLength(1));
        final forward = forwards.single;
        expect(forward['connectionId'], equals(151));
        final event = forward['message'] as event_msg.Event;
        expect(event.subscriptionId, equals(memberSubscription));
        expect(event.arguments, equals(['payload']));

        final workerSends = _collectWorkerSends(bossMessages);
        expect(workerSends, isEmpty);

        expect(guestSubscription, isNotNull);
        expect(adminSubscription, isNotNull);
      },
    );

    test('eligible authroles skip subscribers without a role', () async {
      final bossMessages = <Map<String, Object?>>[];
      final bossPort = ReceivePort()
        ..listen((dynamic message) {
          if (message is Map<String, Object?>) {
            bossMessages.add(message);
          }
        });
      addTearDown(bossPort.close);

      final listener = _buildListener();
      final publisherState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      publisherState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 9310;

      final memberState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      memberState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 9311;

      final guestState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      guestState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 9312;

      final anonymousState =
          createWorkerStateForTest(
                listener: listener,
                listenerSettings: routerSettings.listeners.first,
              )
              as WorkerConnectionState;
      anonymousState
        ..serializer = NativeMessageSerializer.json
        ..phase = HandshakePhase.open
        ..realmUri = 'realm1'
        ..realmSettings = routerSettings.realms.first
        ..sessionId = 9313;

      _openSession(
        stateStore,
        sessionId: 9310,
        listener: listener,
        connectionId: 160,
        authRole: 'publisher',
      );
      _openSession(
        stateStore,
        sessionId: 9311,
        listener: listener,
        connectionId: 161,
        authRole: 'member',
      );
      _openSession(
        stateStore,
        sessionId: 9312,
        listener: listener,
        connectionId: 162,
        authRole: 'guest',
      );
      _openSession(
        stateStore,
        sessionId: 9313,
        listener: listener,
        connectionId: 163,
        authRole: null,
      );
      await Future<void>.delayed(Duration.zero);

      final realmContexts = RealmContextCache(
        statePort: stateStore.commandPort,
      );
      addTearDown(realmContexts.dispose);

      Future<int> subscribe({
        required WorkerConnectionState state,
        required int connectionId,
        required int requestId,
      }) async {
        await handleSessionMessageForTest(
          bossPort: bossPort.sendPort,
          statePort: stateStore.commandPort,
          realmContexts: realmContexts,
          state: state,
          message: subscribe_msg.Subscribe(requestId, 'com.filters.topic2'),
          connectionId: connectionId,
        );
        await Future<void>.delayed(Duration.zero);
        final frame =
            jsonDecode(
                  utf8.decode(
                    _extractWorkerSend(bossMessages)['payload'] as Uint8List,
                  ),
                )
                as List<dynamic>;
        bossMessages.clear();
        return frame[2] as int;
      }

      final memberSubscription = await subscribe(
        state: memberState,
        connectionId: 161,
        requestId: 9811,
      );
      final guestSubscription = await subscribe(
        state: guestState,
        connectionId: 162,
        requestId: 9812,
      );
      final anonymousSubscription = await subscribe(
        state: anonymousState,
        connectionId: 163,
        requestId: 9813,
      );

      final publish = publish_msg.Publish(
        99011,
        'com.filters.topic2',
        arguments: const ['payload'],
      )..options = publish_msg.PublishOptions(eligibleAuthRole: ['member']);

      await handleSessionMessageForTest(
        bossPort: bossPort.sendPort,
        statePort: stateStore.commandPort,
        realmContexts: realmContexts,
        state: publisherState,
        message: publish,
        connectionId: 160,
      );
      await Future<void>.delayed(Duration.zero);

      final forwards = _extractForwardMessages(bossMessages);
      expect(forwards, hasLength(1));
      final forward = forwards.single;
      expect(forward['connectionId'], equals(161));
      final event = forward['message'] as event_msg.Event;
      expect(event.subscriptionId, equals(memberSubscription));
      expect(event.arguments, equals(['payload']));

      final workerSends = _collectWorkerSends(bossMessages);
      expect(workerSends, isEmpty);

      expect(guestSubscription, isNotNull);
      expect(anonymousSubscription, isNotNull);
    });
  });
}

void _openSession(
  RouterStateStore store, {
  required int sessionId,
  required RouterListener listener,
  int connectionId = 99,
  String? authRole = 'member',
  String? authId = 'tester',
  int serializerId = 1,
  SendPort? internalSendPort,
}) {
  final session = SessionRecord(
    id: sessionId,
    authId: authId,
    authRole: authRole,
    roles: const {},
    workerId: 1,
    connectionId: connectionId,
    lastActivity: DateTime.now(),
    listener: listener,
    serializerId: serializerId,
    internalSendPort: internalSendPort,
  );
  store.commandPort.send(
    SessionOpenCommand(realmUri: 'realm1', session: session),
  );
}

Future<RealmSnapshot> _fetchSnapshot(SendPort commandPort) async {
  final replyPort = ReceivePort();
  commandPort.send(
    RealmSnapshotCommand(
      realmUri: 'realm1',
      knownVersion: null,
      replyPort: replyPort.sendPort,
    ),
  );
  final response = await replyPort.first as RealmSnapshotResponse;
  replyPort.close();
  return response.snapshot;
}

Map<String, Object?> _extractWorkerSend(List<Map<String, Object?>> messages) {
  final workerSend = messages
      .where((message) => message['type'] == 'worker_send')
      .toList();
  expect(workerSend, hasLength(1));
  return workerSend.single;
}

List<Map<String, Object?>> _collectWorkerSends(
  List<Map<String, Object?>> messages,
) => messages
    .where((message) => message['type'] == 'worker_send')
    .cast<Map<String, Object?>>()
    .toList();

List<Map<String, Object?>> _extractForwardMessages(
  List<Map<String, Object?>> messages,
) => messages
    .where((message) => message['type'] == 'worker_forward_message')
    .cast<Map<String, Object?>>()
    .toList();

Uint8List _jsonFragmentBytes(Object? value) =>
    Uint8List.fromList(utf8.encode(jsonEncode(value)));

RouterSettings _buildRouterSettings() {
  final realm = RealmSettings(
    name: 'realm1',
    autoCreate: false,
    auth: const RealmAuthSettings(methods: [], methodOptions: {}),
    roles: const [],
    limits: const RealmLimitSettings(),
  );

  final listener = ListenerSettings(
    type: 'rawsocket',
    endpoint: '127.0.0.1:8000',
    authmethods: const [],
    options: const {},
  );

  return RouterSettings(
    realms: [realm],
    listeners: [listener],
    metrics: null,
    authenticators: const <String, AuthenticatorDefinition>{},
  );
}

RouterListener _buildListener() => RouterListener(
  listenerId: 1,
  endpoint: Endpoint(
    host: '127.0.0.1',
    port: 8000,
    tlsMode: TlsMode.disabled,
    maxRawSocketSizeExponent: 16,
  ),
  port: 8000,
  http3Port: 0,
);

enum _ThrowMode { subscribe, register }

class _ThrowingRealmContextCache extends RealmContextCache {
  _ThrowingRealmContextCache._(this._dummyPort, this._mode)
    : super(statePort: _dummyPort.sendPort);

  factory _ThrowingRealmContextCache.subscribe() =>
      _ThrowingRealmContextCache._(ReceivePort(), _ThrowMode.subscribe);

  factory _ThrowingRealmContextCache.register() =>
      _ThrowingRealmContextCache._(ReceivePort(), _ThrowMode.register);

  final ReceivePort _dummyPort;
  final _ThrowMode _mode;
  final Map<String, RealmContext> _overrides = {};

  @override
  RealmContext contextFor(String realmUri) => _overrides.putIfAbsent(
    realmUri,
    () => _ThrowingRealmContext(
      mode: _mode,
      realmUri: realmUri,
      statePort: _dummyPort.sendPort,
    ),
  );

  @override
  void invalidate(String realmUri) {
    super.invalidate(realmUri);
    _overrides.remove(realmUri);
  }

  @override
  void dispose() {
    _dummyPort.close();
  }
}

class _ThrowingRealmContext extends RealmContext {
  _ThrowingRealmContext({
    required this.mode,
    required super.realmUri,
    required super.statePort,
  });

  final _ThrowMode mode;

  @override
  Future<int> addSubscription({
    required int sessionId,
    required String topic,
    required TopicMatchPolicy matchPolicy,
    Map<String, Object?> details = const {},
  }) {
    if (mode == _ThrowMode.subscribe) {
      return Future<int>.error(Exception('subscribe failure'));
    }
    return Future<int>.error(UnsupportedError('addSubscription not supported'));
  }

  @override
  Future<int> registerProcedure({
    required int sessionId,
    required String procedure,
    Map<String, Object?> details = const {},
  }) {
    if (mode == _ThrowMode.register) {
      return Future<int>.error(Exception('register failure'));
    }
    return Future<int>.error(
      UnsupportedError('registerProcedure not supported'),
    );
  }
}

class _StaticRealmContextCache extends RealmContextCache {
  _StaticRealmContextCache({
    required super.statePort,
    required Map<String, RealmContext> overrides,
  }) : _overrides = Map<String, RealmContext>.from(overrides);

  final Map<String, RealmContext> _overrides;

  @override
  RealmContext contextFor(String realmUri) {
    final override = _overrides[realmUri];
    if (override == null) {
      throw StateError('No context override registered for $realmUri');
    }
    return override;
  }

  @override
  void invalidate(String realmUri) {
    // Tests control the contexts explicitly; nothing to invalidate.
  }

  @override
  void dispose() {
    _overrides.clear();
    super.dispose();
  }
}

class _StateErrorRealmContext extends RealmContext {
  _StateErrorRealmContext({
    required super.realmUri,
    required super.statePort,
    required this.snapshot,
    required this.invocationId,
    required this.registrationId,
    required this.callerRequestId,
    required this.callerSessionId,
    required this.calleeSessionId,
    required this.calleeConnectionId,
    required this.allowProgress,
    this.cancelThrows = false,
    this.cancelFailureMessage = 'cancel failure',
    this.completeThrows = false,
    this.completeFailureMessage = 'completion failure',
  });

  final RealmSnapshot snapshot;
  final int invocationId;
  final int registrationId;
  final int callerRequestId;
  final int callerSessionId;
  final int calleeSessionId;
  final int calleeConnectionId;
  final bool allowProgress;
  final bool cancelThrows;
  final String cancelFailureMessage;
  final bool completeThrows;
  final String completeFailureMessage;

  PendingInvocation _buildInvocation() => PendingInvocation(
    invocationId: invocationId,
    registrationId: registrationId,
    procedure: 'com.example.proc',
    callerRequestId: callerRequestId,
    calleeSessionId: calleeSessionId,
    calleeConnectionId: calleeConnectionId,
    allowProgress: allowProgress,
    callerSessionId: callerSessionId,
  );

  @override
  Future<RealmSnapshot> ensureSnapshot({bool forceRefresh = false}) async =>
      snapshot;

  @override
  Future<PendingInvocation?> findInvocationByCaller({
    required int callerSessionId,
    required int requestId,
  }) async {
    if (callerSessionId == this.callerSessionId &&
        requestId == callerRequestId) {
      return _buildInvocation();
    }
    return null;
  }

  @override
  Future<bool> cancelInvocation({
    required int invocationId,
    required String mode,
    required bool waitForAck,
  }) {
    if (cancelThrows) {
      return Future<bool>.error(StateError(cancelFailureMessage));
    }
    return Future.value(true);
  }

  @override
  Future<PendingInvocation?> getInvocation(int invocationId) async {
    if (invocationId == this.invocationId) {
      return _buildInvocation();
    }
    return null;
  }

  @override
  Future<PendingInvocation?> completeInvocation(int invocationId) {
    if (completeThrows) {
      return Future<PendingInvocation?>.error(
        StateError(completeFailureMessage),
      );
    }
    return Future.value(_buildInvocation());
  }
}

class _ThrowingSendPort implements SendPort {
  _ThrowingSendPort({this.onSend, String? message})
    : _message = message ?? 'zero-copy forwarding failed';

  final void Function(Object? message)? onSend;
  final String _message;

  @override
  void send(Object? message) {
    onSend?.call(message);
    throw StateError(_message);
  }

  @override
  bool operator ==(Object other) => identical(this, other);

  @override
  int get hashCode => identityHashCode(this);

  @override
  String toString() => 'ThrowingSendPort($_message)';
}

class _FailAfterNSendPort implements SendPort {
  _FailAfterNSendPort({
    required this.failOnSendNumber,
    this.onSend,
    String? message,
  }) : _message = message ?? 'zero-copy forwarding failed';

  final int failOnSendNumber;
  final void Function(Object? message)? onSend;
  final String _message;
  int _sendCount = 0;

  @override
  void send(Object? message) {
    _sendCount += 1;
    onSend?.call(message);
    if (_sendCount >= failOnSendNumber) {
      throw StateError(_message);
    }
  }

  @override
  bool operator ==(Object other) => identical(this, other);

  @override
  int get hashCode => identityHashCode(this);

  @override
  String toString() => 'FailAfterNSendPort($failOnSendNumber, $_message)';
}
