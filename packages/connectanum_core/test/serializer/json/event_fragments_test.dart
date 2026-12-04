import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:connectanum_core/connectanum_core.dart';
import 'package:connectanum_core/json_serializer.dart' as json;
import 'package:test/test.dart';

void main() {
  test(
    'JSON Event fragment binary slices preserve wire bytes and ownership',
    () {
      final serializer = json.Serializer();
      for (final length in [0, 1, 2, 3, 4, 16383, 16384, 65536]) {
        for (final readOnly in [false, true]) {
          final expectedBody = List<int>.generate(length, (i) => i % 251);
          final backing = Uint8List(length + 13)
            ..fillRange(0, length + 13, 253);
          final body = Uint8List.sublistView(backing, 7, 7 + length)
            ..setAll(0, expectedBody);
          final event = Event(
            17,
            19,
            EventDetails(
              publisher: 23,
              trustlevel: 4,
              topic: 'topic/"水😀',
              custom: {'mqtt_topic': 'sensors/\n水', 'accepted': true},
            ),
            arguments: [readOnly ? body.asUnmodifiableView() : body],
          );
          final expected = utf8.encode(serializer.serializeToString(event));
          final fragments = serializer.serializeFragments(event);
          expect(
            fragments,
            isNotNull,
            reason: 'length=$length readOnly=$readOnly',
          );
          backing.fillRange(0, backing.length, 0);
          final builder = BytesBuilder(copy: false);
          for (final fragment in fragments!) {
            builder.add(fragment);
          }
          final actual = builder.takeBytes();
          expect(actual, orderedEquals(expected));
          final decoded =
              serializer.deserializeFromString(utf8.decode(actual)) as Event;
          expect(decoded.subscriptionId, 17);
          expect(decoded.publicationId, 19);
          expect(decoded.details.publisher, 23);
          expect(decoded.details.trustlevel, 4);
          expect(decoded.details.topic, 'topic/"水😀');
          expect(decoded.details.custom, {
            'mqtt_topic': 'sensors/\n水',
            'accepted': true,
          });
          expect(decoded.arguments!.single, isA<Uint8List>());
          expect(decoded.arguments!.single, orderedEquals(expectedBody));
        }
      }
    },
  );

  test(
    'unsupported JSON Event fragments retain fallback',
    () {
      final serializer = json.Serializer();
      final binary = Uint8List.fromList([0, 1, 254, 255]);
      for (final event in [
        Event(1, 2, EventDetails(), arguments: [binary], argumentsKeywords: {}),
        Event(1, 2, EventDetails(), arguments: [binary, 7]),
        Event(
          1,
          2,
          EventDetails(),
          arguments: [
            <int>[1, 2, 3],
          ],
        ),
        Event(
          1,
          2,
          EventDetails(pptScheme: 'mqtt', pptSerializer: 'cbor'),
          arguments: [binary],
        ),
        Event(1, 2, EventDetails())..setLazyPayload(
          argumentsBytes: Uint8List.fromList([0x5b, 0x31, 0x5d]),
          argumentsDecoder: (_) => fail('unexpected lazy materialization'),
          encoding: LazyPayloadEncoding.json,
        ),
      ]) {
        expect(serializer.serializeFragments(event), isNull);
      }
    },
  );

  test(
    'unsupported JSON Event fragments leave one-shot metadata untouched',
    () {
      final serializer = json.Serializer();
      final binary = Uint8List.fromList([0, 1, 254, 255]);
      final plain = Event(
        1,
        2,
        EventDetails(custom: {'binary_metadata': binary}),
        arguments: [binary],
        argumentsKeywords: {},
      );
      final transferred = Event(
        1,
        2,
        EventDetails(
          custom: {
            'binary_metadata': TransferableTypedData.fromList([binary]),
          },
        ),
        arguments: [binary],
        argumentsKeywords: {},
      );
      final expected = serializer.serializeToString(plain);
      expect(serializer.serializeFragments(transferred), isNull);
      expect(serializer.serializeToString(transferred), expected);
    },
    testOn: 'vm',
  );

  test('JSON Event fragments honor the installed binary encoder', () {
    final binary = Uint8List.fromList([0, 1, 254, 255]);
    var calls = 0;
    final serializer = json.Serializer(
      canonicalBase64ByteEncoder: (input) {
        calls++;
        expect(input, orderedEquals(binary));
        return Uint8List.fromList(ascii.encode(base64.encode(input)));
      },
    );
    final event = Event(17, 19, EventDetails(), arguments: [binary]);
    final fragments = serializer.serializeFragments(event);
    expect(fragments, isNotNull);
    expect(calls, 1);
    expect(
      utf8.decode(fragments!.expand((f) => f).toList()),
      serializer.serializeToString(event),
    );
  });

  test('JSON Event fragments preserve reserved envelope byte views', () {
    final backing = Uint8List(65549);
    final body = Uint8List.sublistView(backing, 7, 65543)
      ..setAll(0, List.generate(65536, (i) => i % 251));
    final event = Event(
      17,
      19,
      EventDetails(topic: 'sensors/"水😀'),
      arguments: [body.asUnmodifiableView()],
    );
    final serializer = json.Serializer();
    final expected = serializer.serializeToString(event);
    final reservations = <List<int>>[];
    Uint8List? encodedBody;
    serializer.installCanonicalBase64ByteEncoder(
      (_) => fail('unexpected non-envelope encoder fallback'),
      envelopeEncoder: (input, prefixLength, suffixLength) {
        expect(input, orderedEquals(body));
        reservations.add([prefixLength, suffixLength]);
        final encoded = ascii.encode(base64.encode(input));
        final storage = Uint8List(prefixLength + encoded.length + suffixLength)
          ..fillRange(0, prefixLength + encoded.length + suffixLength, 253);
        encodedBody = Uint8List.sublistView(
          storage,
          prefixLength,
          prefixLength + encoded.length,
        )..setAll(0, encoded);
        return encodedBody;
      },
    );
    final fragments = serializer.serializeFragments(event)!;
    expect(reservations, [
      [fragments.first.length, fragments.last.length],
    ]);
    expect(fragments[1], same(encodedBody));
    expect(
      utf8.decode(fragments.expand((fragment) => fragment).toList()),
      expected,
    );
  });
}
