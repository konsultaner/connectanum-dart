@TestOn('vm && (linux || mac-os)')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:connectanum_client/src/transport/direct_read_socket_io.dart';
import 'package:connectanum_client/src/transport/websocket/websocket_transport_io.dart';
import 'package:connectanum_core/connectanum_core.dart' show Result;
import 'package:test/test.dart';

Future<(Socket, Socket)> pair(
  Future<Socket> Function(String, int) connect,
) async {
  final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final accepted = server.first;
  final client = await connect('127.0.0.1', server.port);
  final peer = await accepted;
  await server.close();
  addTearDown(client.destroy);
  addTearDown(peer.destroy);
  return (client, peer);
}

class ControlledRaw extends StreamView<RawSocketEvent> implements RawSocket {
  ControlledRaw._(this.events, this.quotas) : super(events.stream);
  factory ControlledRaw([List<int> quotas = const []]) => ControlledRaw._(
    StreamController<RawSocketEvent>(sync: true),
    List.of(quotas),
  );
  final StreamController<RawSocketEvent> events;
  final List<int> quotas;
  final written = <int>[];
  final blocked = Completer<void>();
  int closes = 0;
  @override
  bool readEventsEnabled = false;
  @override
  bool writeEventsEnabled = false;
  @override
  int write(List<int> data, [int offset = 0, int? count]) {
    final quota = quotas.isEmpty ? 0 : quotas.removeAt(0);
    if (quota == 0) {
      if (!blocked.isCompleted) blocked.complete();
      return 0;
    }
    final accepted = quota.clamp(0, count ?? data.length - offset);
    written.addAll(data.getRange(offset, offset + accepted));
    return accepted;
  }

  @override
  int available() => 0;
  @override
  Uint8List? read([int? count]) => null;
  @override
  void shutdown(SocketDirection direction) {}
  @override
  Future<RawSocket> close() async {
    closes++;
    return this;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class ImmediateWritableRaw extends ControlledRaw {
  ImmediateWritableRaw()
    : super._(StreamController<RawSocketEvent>(sync: true), [0, 100]);

  @override
  set writeEventsEnabled(bool value) {
    super.writeEventsEnabled = value;
    if (value) events.add(RawSocketEvent.write);
  }
}

class ReadableRaw extends ControlledRaw {
  ReadableRaw() : super._(StreamController<RawSocketEvent>(sync: true), [100]);
  final chunks = [
    Uint8List.fromList([1, 2]),
    Uint8List.fromList([3, 4]),
  ];
  int reads = 0;
  @override
  int available() => chunks.isEmpty ? 0 : chunks.first.length;
  @override
  Uint8List? read([int? count]) {
    reads++;
    return chunks.isEmpty ? null : chunks.removeAt(0);
  }
}

void main() {
  test('writable notification during arming preserves all output', () async {
    final raw = ImmediateWritableRaw();
    final socket = DirectReadSocket.fromRaw(raw);
    addTearDown(raw.events.close);
    final input = socket.listen((_) {});
    socket.add([1, 2, 3]);
    await socket.flush().timeout(const Duration(seconds: 2));
    expect(raw.written, [1, 2, 3]);
    await input.cancel();
    await socket.close();
    expect(raw.closes, 1);
  });

  test('cancellation inside input delivery stops further reads', () async {
    final raw = ReadableRaw();
    final socket = DirectReadSocket.fromRaw(raw);
    addTearDown(raw.events.close);
    Future<void>? cancellation;
    final received = <int>[];
    late StreamSubscription<Uint8List> input;
    input = socket.listen((bytes) {
      received.addAll(bytes);
      cancellation = input.cancel();
    });
    raw.events.add(RawSocketEvent.read);
    await cancellation!;
    expect(received, [1, 2]);
    expect(raw.reads, 1);
    socket.add([8, 9]);
    await socket.flush();
    expect(raw.written, [8, 9]);
    await socket.close();
    expect(raw.closes, 1);
  });

  for (final signal in ['closed event', 'event stream EOF']) {
    test(
      'native $signal rejects blocked output and preserves the error',
      () async {
        final raw = ControlledRaw();
        final socket = DirectReadSocket.fromRaw(raw);
        addTearDown(raw.events.close);
        final errors = <Object>[];
        final eof = Completer<void>();
        socket.listen((_) {}, onError: errors.add, onDone: eof.complete);
        socket.add([1]);
        final flushed = socket.flush();
        final outputError = expectLater(
          flushed,
          throwsA(isA<SocketException>()),
        );
        final doneError = expectLater(
          socket.done,
          throwsA(isA<SocketException>()),
        );
        await raw.blocked.future;
        if (signal == 'closed event') {
          raw.events.add(RawSocketEvent.closed);
        } else {
          await raw.events.close();
        }
        await Future.wait([outputError, doneError, eof.future]);
        expect(errors, [isA<SocketException>()]);
        final closing = socket.close();
        expect(identical(closing, socket.done), isTrue);
        await expectLater(closing, throwsA(same(errors.single)));
        expect(raw.closes, 1);
      },
    );
  }

  test(
    'native closure after output close completes input without an error',
    () async {
      final raw = ControlledRaw();
      final socket = DirectReadSocket.fromRaw(raw);
      addTearDown(raw.events.close);
      final errors = <Object>[];
      final eof = Completer<void>();
      socket.listen((_) {}, onError: errors.add, onDone: eof.complete);
      final closing = socket.close();
      expect(identical(closing, socket.done), isTrue);
      await closing;
      raw.events.add(RawSocketEvent.closed);
      await eof.future;
      expect(errors, isEmpty);
      expect(await socket.done, same(socket));
    },
  );

  for (final mode in [
    'trusted-redirect',
    'insecure-redirect',
    'reject-redirect',
    'trusted-wss',
  ]) {
    test('real WebSocket TLS $mode preserves security policy', () async {
      final library = await Isolate.resolvePackageUri(
        Uri.parse('package:connectanum_client/connectanum.dart'),
      );
      final fixtureDirectory = File.fromUri(
        library!,
      ).parent.parent.uri.resolve('test/fixtures/direct_read_tls/');
      String fixture(String name) =>
          File.fromUri(fixtureDirectory.resolve(name)).path;
      final context = SecurityContext()
        ..useCertificateChain(fixture('server_cert.pem'))
        ..usePrivateKey(fixture('server_key.pem'));
      final secure = await HttpServer.bindSecure(
        InternetAddress.loopbackIPv4,
        0,
        context,
      );
      addTearDown(() => secure.close(force: true));
      var upgrades = 0;
      secure.listen((request) async {
        final ws = await WebSocketTransformer.upgrade(
          request,
          protocolSelector: (protocols) => 'wamp.2.json',
          compression: CompressionOptions.compressionOff,
        );
        upgrades++;
        ws.listen((_) {});
        ws.add('[50,42,{},["secured"]]');
      }, onError: (Object _) {});
      final clear = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => clear.close(force: true));
      var redirects = 0;
      clear.listen((request) async {
        redirects++;
        request.response.statusCode = HttpStatus.found;
        request.response.headers.set(
          HttpHeaders.locationHeader,
          'https://127.0.0.1:${secure.port}/wamp',
        );
        await request.response.close();
      });
      final trusted = mode.startsWith('trusted');
      final clientContext = trusted
          ? (SecurityContext(withTrustedRoots: false)
              ..setTrustedCertificates(fixture('ca_cert.pem')))
          : null;
      final directTls = mode == 'trusted-wss';
      final transport = WebSocketTransport.withJsonSerializer(
        directTls
            ? 'wss://127.0.0.1:${secure.port}/wamp'
            : 'ws://127.0.0.1:${clear.port}/start',
        null,
        mode == 'insecure-redirect',
        clientContext,
      );
      addTearDown(transport.close);
      await transport.open().timeout(const Duration(seconds: 5));
      if (mode == 'reject-redirect') {
        expect(transport.isOpen, isFalse);
        expect(
          await transport.onConnectionLost!.future.timeout(
            const Duration(seconds: 2),
          ),
          isA<HandshakeException>(),
        );
        expect(upgrades, 0);
      } else {
        expect(transport.isOpen, isTrue);
        final result = await transport.receive().first.timeout(
          const Duration(seconds: 2),
        );
        expect((result as Result).arguments, ['secured']);
        expect(upgrades, 1);
      }
      expect(redirects, directTls ? 0 : 1);
    });
  }

  test(
    'partial writes resume after peer half-close without dropping output',
    () async {
      final raw = ControlledRaw([2, 0, 1, 100]);
      final socket = DirectReadSocket.fromRaw(raw);
      addTearDown(raw.events.close);
      final inputDone = Completer<void>();
      socket.listen((_) {}, onDone: inputDone.complete);
      socket.add([1, 2, 3, 4, 5, 6, 7, 8]);
      final flushed = socket.flush();
      await raw.blocked.future;
      raw.events.add(RawSocketEvent.readClosed);
      await inputDone.future;
      raw.events.add(RawSocketEvent.write);
      await flushed;
      expect(raw.written, [1, 2, 3, 4, 5, 6, 7, 8]);
      await socket.close();
      await socket.done;
      expect(raw.closes, 1);
    },
  );

  test(
    'read error unblocks pending output and reentrant destroy preserves error',
    () async {
      final raw = ControlledRaw();
      final socket = DirectReadSocket.fromRaw(raw);
      addTearDown(raw.events.close);
      final failure = const SocketException('peer reset');
      final errors = <Object>[];
      socket.listen(
        (_) {},
        onError: (Object error) {
          errors.add(error);
          socket.destroy();
        },
      );
      final done = expectLater(socket.done, throwsA(same(failure)));
      socket.add([1, 2, 3]);
      final flushed = expectLater(socket.flush(), throwsA(same(failure)));
      await raw.blocked.future;
      raw.events.addError(failure, StackTrace.current);
      await Future.wait([done, flushed]);
      expect(errors, [same(failure)]);
      expect(raw.closes, 1);
      raw.events.add(RawSocketEvent.write);
      expect(raw.closes, 1);
    },
  );

  test(
    'destroy unblocks pending output despite a late writable event',
    () async {
      final raw = ControlledRaw();
      final socket = DirectReadSocket.fromRaw(raw);
      addTearDown(raw.events.close);
      socket.listen((_) {});
      socket.add([1, 2, 3]);
      final flushed = expectLater(
        socket.flush(),
        throwsA(isA<SocketException>()),
      );
      await raw.blocked.future;
      socket.destroy();
      raw.events.add(RawSocketEvent.write);
      await flushed;
      await socket.done;
      expect(raw.closes, 1);
    },
  );

  test(
    'error before any output reaches input and done without a write',
    () async {
      final raw = ControlledRaw();
      final socket = DirectReadSocket.fromRaw(raw);
      addTearDown(raw.events.close);
      final failure = const SocketException('early reset');
      final errors = <Object>[];
      socket.listen((_) {}, onError: errors.add);
      final done = expectLater(socket.done, throwsA(same(failure)));
      raw.events.addError(failure, StackTrace.current);
      await done;
      expect(errors, [same(failure)]);
      expect(raw.closes, 1);
    },
  );

  for (final (name, connect)
      in <(String, Future<Socket> Function(String, int))>[
        ('sdk', (host, port) => Socket.connect(host, port)),
        ('direct', DirectReadSocket.connect),
      ]) {
    group(name, () {
      test('outgoing stream error closes input with EOF', () async {
        final (client, _) = await pair(connect);
        client.done.ignore();
        final errors = <Object>[];
        final eof = Completer<void>();
        client.listen((_) {}, onError: errors.add, onDone: eof.complete);
        final failure = StateError('outgoing source failed');
        await expectLater(
          client.addStream(Stream<List<int>>.error(failure)),
          throwsA(same(failure)),
        );
        await eof.future.timeout(const Duration(seconds: 2));
        expect(errors, isEmpty);
        final closing = client.close();
        expect(identical(closing, client.done), isTrue);
        await closing;
      });

      test('endpoint, options, text output and close match Socket', () async {
        final (client, peer) = await pair(connect);
        final received = peer.fold<List<int>>(
          [],
          (bytes, chunk) => bytes..addAll(chunk),
        );
        expect(client.address.address, '127.0.0.1');
        expect(client.remoteAddress.address, '127.0.0.1');
        expect(client.port, peer.remotePort);
        expect(client.remotePort, peer.port);
        expect(client.setOption(SocketOption.tcpNoDelay, true), isTrue);
        if (Platform.isLinux || Platform.isMacOS) {
          // TCP_NODELAY is option 1 on both supported direct-read platforms.
          int noDelay() => ByteData.sublistView(
            client.getRawOption(
              RawSocketOption.fromInt(RawSocketOption.levelTcp, 1, 0),
            ),
          ).getInt32(0, Endian.host);
          expect(noDelay(), isNot(0));
          client.setRawOption(
            RawSocketOption.fromBool(RawSocketOption.levelTcp, 1, false),
          );
          expect(noDelay(), 0);
        }
        client.encoding = ascii;
        expect(client.encoding, same(ascii));
        expect(
          () => client.addError(StateError('not wire data')),
          throwsUnsupportedError,
        );
        client.writeAll(['A', 'B'], '|');
        client.writeCharCode(10);
        client.write('C');
        client.writeln('D');
        await client.flush();
        final closing = client.close();
        expect(identical(closing, client.done), isTrue);
        await closing;
        expect(await client.done, same(client));
        expect(await received, ascii.encode('A|B\nCD\n'));
      });

      test(
        'writes after destroy preserve SDK asynchronous sink behavior',
        () async {
          final (client, peer) = await pair(connect);
          client.done.ignore();
          client.destroy();
          expect(() => client.add([1]), returnsNormally);
          peer.destroy();
        },
      );

      test(
        'large inbound data continues after pausing beyond the read quota',
        () async {
          final (client, peer) = await pair(connect);
          final payload = Uint8List.fromList(
            List.generate(16 * 1024 * 1024, (i) => (i * 7) & 255),
          );
          final bytes = BytesBuilder(copy: false);
          final done = Completer<void>();
          var paused = false;
          late StreamSubscription<Uint8List> input;
          input = client.listen((chunk) {
            bytes.add(chunk);
            if (!paused) {
              paused = true;
              input.pause();
              Timer(const Duration(milliseconds: 20), input.resume);
            }
          }, onDone: done.complete);
          peer.add(payload);
          await peer.close();
          await done.future;
          expect(bytes.takeBytes(), orderedEquals(payload));
          await client.close();
        },
      );

      test('inbound bytes survive split reads and peer EOF', () async {
        final (client, peer) = await pair(connect);
        final payload = Uint8List.fromList(
          List.generate(1024 * 1024, (i) => i & 255),
        );
        final received = client.fold<BytesBuilder>(
          BytesBuilder(copy: false),
          (b, data) => b..add(data),
        );
        for (var start = 0; start < payload.length; start += 3333) {
          final end = (start + 3333).clamp(0, payload.length);
          peer.add(Uint8List.sublistView(payload, start, end));
        }
        await peer.close();
        expect((await received).takeBytes(), orderedEquals(payload));
        await client.close();
      });

      test('output half-close still permits receiving peer response', () async {
        final (client, peer) = await pair(connect);
        final request = peer.fold<BytesBuilder>(
          BytesBuilder(copy: false),
          (b, data) => b..add(data),
        );
        final response = client.fold<BytesBuilder>(
          BytesBuilder(copy: false),
          (b, data) => b..add(data),
        );
        client.add([1, 2, 3, 4]);
        await client.close();
        expect((await request).takeBytes(), [1, 2, 3, 4]);
        peer.add([9, 8, 7]);
        await peer.close();
        expect((await response).takeBytes(), [9, 8, 7]);
      });

      test('paused input does not stall output', () async {
        final (client, peer) = await pair(connect);
        final gotReply = Completer<void>();
        final input = client.listen((bytes) {
          if (!gotReply.isCompleted) gotReply.complete();
        });
        input.pause();
        final request = peer.first;
        client.add([4, 5, 6]);
        await client.flush();
        expect(await request, [4, 5, 6]);
        peer.add([7, 8, 9]);
        await peer.flush();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(gotReply.isCompleted, isFalse);
        input.resume();
        await gotReply.future;
        await input.cancel();
        await client.close();
        await peer.close();
      });

      test('large addStream flushes through output backpressure', () async {
        final (client, peer) = await pair(connect);
        final payload = Uint8List.fromList(
          List.generate(8 * 1024 * 1024, (i) => (i * 13) & 255),
        );
        final received = BytesBuilder(copy: false);
        final done = Completer<void>();
        final input = peer.listen(received.add, onDone: done.complete);
        input.pause();
        final write = client.addStream(Stream.value(payload));
        await Future<void>.delayed(const Duration(milliseconds: 30));
        input.resume();
        await write;
        await client.flush();
        await client.close();
        await done.future;
        expect(received.takeBytes(), orderedEquals(payload));
        await peer.close();
      });

      test('empty output close reaches peer EOF', () async {
        final (client, peer) = await pair(connect);
        final input = peer.toList();
        await client.close();
        expect(await input, isEmpty);
        await peer.close();
      });

      test('cancel input and close output release both directions', () async {
        final (client, peer) = await pair(connect);
        final sub = client.listen((_) {});
        await sub.cancel();
        await client.close();
        await client.done;
        peer.destroy();
      });
    });
  }
}
