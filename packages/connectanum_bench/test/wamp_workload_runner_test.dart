import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:connectanum_bench/src/wamp_workload_runner.dart';
import 'package:connectanum_client/connectanum.dart' as wamp_client;
import 'package:connectanum_core/connectanum_core.dart' as wamp_core;
import 'package:fake_async/fake_async.dart';
import 'package:logging/logging.dart';
import 'package:test/test.dart';

void main() {
  group('WampWorkloadRunner', () {
    test(
      'RPC and pubsub preserve exact alphabet payloads at chunk boundaries',
      () async {
        for (final mode in [WampMode.rpc, WampMode.pubsub]) {
          for (final size in [
            0,
            1,
            25,
            26,
            27,
            51,
            52,
            53,
            4095,
            4096,
            4097,
            65537,
          ]) {
            final broker = _FakeWampBroker();
            final runner = WampWorkloadRunner(
              sessionFactory: (_) async => _FakeWampSession(broker),
              logger: Logger.detached('payload_identity_test'),
              eventTimeout: const Duration(seconds: 1),
            );
            final expected = Uint8List(size);
            var letter = 65;
            for (var index = 0; index < size; index++) {
              expected[index] = letter;
              letter = letter == 90 ? 65 : letter + 1;
            }
            final samples = await runner.run(
              WampScenario(
                transport: WampTransport.rawsocket,
                serializer: WampSerializer.json,
                mode: mode,
                uri: 'bench.payload.identity',
                iterations: 2,
                concurrency: 2,
                payloadBytes: size,
              ),
            );
            expect(samples, hasLength(4));
            final payloads = mode == WampMode.rpc
                ? broker.lazyCallPayloads
                : broker.lazyPublishPayloads;
            expect(payloads, hasLength(4));
            for (final payload in payloads) {
              final wireArguments =
                  jsonDecode(utf8.decode(payload.argumentsBytes!)) as List;
              expect(wireArguments, hasLength(1));
              expect(
                ascii.encode(wireArguments.single as String),
                orderedEquals(expected),
                reason: 'mode=$mode size=$size',
              );
            }
          }
        }
      },
    );

    test('isolates concurrent per-scenario event timeouts', () async {
      final runner = WampWorkloadRunner(
        sessionFactory: (_) async {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          return _FakeWampSession(_FakeWampBroker());
        },
        logger: Logger.detached('scenario_timeout_isolation_test'),
        eventTimeout: const Duration(seconds: 1),
      );
      WampScenario scenario(int eventTimeoutMs) => WampScenario(
        transport: WampTransport.rawsocket,
        serializer: WampSerializer.json,
        mode: WampMode.authenticate,
        uri: 'bench.auth',
        iterations: 1,
        concurrency: 1,
        payloadBytes: 0,
        eventTimeoutMs: eventTimeoutMs,
      );

      final shortRun = runner.run(scenario(10));
      final longRun = runner.run(scenario(200));

      await expectLater(shortRun, throwsA(isA<TimeoutException>()));
      expect(await longRun, hasLength(1));
    });

    test('applies the scenario timeout to file receiver idleness', () async {
      final broker = _FakeWampBroker();
      final runner = WampWorkloadRunner(
        sessionFactory: (_) async => _FakeWampSession(broker),
        logger: Logger.detached('file_receiver_timeout_test'),
      );
      final scenario = WampScenario(
        transport: WampTransport.rawsocket,
        serializer: WampSerializer.cbor,
        mode: WampMode.fileTransfer,
        uri: 'bench.file.set',
        iterations: 1,
        concurrency: 1,
        payloadBytes: 0,
        eventTimeoutMs: 200,
      );

      expect(await runner.run(scenario), hasLength(1));
      expect(
        broker.fileReceiverIdleTimeout,
        const Duration(milliseconds: 200),
      );
      expect(broker.fileReceiverMaxChunkSize, scenario.fileChunkBytes);
    });

    test(
      'releases foreign pubsub deliveries before publish completes without decoding arguments',
      () async {
        final released = <wamp_core.LazyMessagePayload>[];
        final foreign = <wamp_core.LazyMessagePayload>[];
        var argumentDecodes = 0;
        var deliveries = 0;
        final broker = _FakeWampBroker(
          payloadDelivery: (deliver, original) {
            wamp_core.LazyEventPayload event(int worker) =>
                wamp_core.LazyEventPayload(
                  subscriptionId: original.subscriptionId,
                  publicationId: original.publicationId,
                  payload: wamp_core.LazyMessagePayload.encoded(
                    encoding: wamp_core.LazyPayloadEncoding.json,
                    argumentsBytes: Uint8List.fromList(const [91, 48, 93]),
                    argumentsDecoder: (_) {
                      argumentDecodes += 1;
                      throw StateError('positional payload must stay encoded');
                    },
                    argumentsKeywords: <String, dynamic>{
                      ...original.argumentsKeywords!,
                      'worker': worker,
                    },
                  ),
                );
            final other = event(999);
            foreign.add(other.payload);
            deliveries += 1;
            deliver(other);
            expect(
              released.where((p) => identical(p, other.payload)),
              hasLength(1),
              reason:
                  'release unrelated native payload before the publisher resumes',
            );
            deliveries += 1;
            deliver(event(0));
          },
        );
        final runner = WampWorkloadRunner(
          sessionFactory: (_) async =>
              _FakeWampSession(broker, useDirectEventHandler: true),
          logger: Logger.detached('foreign_pubsub_release_test'),
          releaseMessagePayload: (payload) {
            expect(released.any((p) => identical(p, payload)), isFalse);
            released.add(payload);
            return true;
          },
        );
        final samples = await runner.run(
          WampScenario(
            transport: WampTransport.websocket,
            serializer: WampSerializer.json,
            mode: WampMode.pubsub,
            uri: 'bench.foreign.payload',
            iterations: 3,
            concurrency: 1,
            payloadBytes: 16,
          ),
        );
        expect(samples, hasLength(3));
        expect(broker.lazyPublishPayloads, hasLength(3));
        expect(deliveries, 6);
        expect(released, hasLength(6));
        expect(foreign.every(released.contains), isTrue);
        expect(argumentDecodes, 0);
      },
    );

    test(
      'retains both own-worker deliveries when iterations arrive out of order',
      () async {
        final pending =
            <
              (
                void Function(wamp_core.LazyEventPayload),
                wamp_core.LazyEventPayload,
              )
            >[];
        final released = <wamp_core.LazyMessagePayload>[];
        final order = <int>[];
        final broker = _FakeWampBroker(
          payloadDelivery: (deliver, event) {
            pending.add((deliver, event));
            if (pending.length == 2) {
              for (final (accept, value) in [pending.last, pending.first]) {
                expect(released.contains(value.payload), isFalse);
                order.add(value.argumentsKeywords!['iteration'] as int);
                accept(value);
              }
            }
          },
        );
        final runner = WampWorkloadRunner(
          sessionFactory: (_) async =>
              _FakeWampSession(broker, useDirectEventHandler: true),
          logger: Logger.detached('own_pubsub_reordering_test'),
          releaseMessagePayload: (payload) {
            expect(released.contains(payload), isFalse);
            released.add(payload);
            return true;
          },
        );
        final samples = await runner.run(
          WampScenario(
            transport: WampTransport.websocket,
            serializer: WampSerializer.cbor,
            mode: WampMode.pubsub,
            uri: 'bench.own.reordered',
            iterations: 2,
            concurrency: 1,
            inFlightPerSession: 2,
            payloadBytes: 16,
          ),
        );
        expect(order, [1, 0]);
        expect(samples.map((s) => s.iteration), unorderedEquals([0, 1]));
        expect(broker.lazyPublishPayloads, hasLength(2));
        expect(released, unorderedEquals(broker.deliveredPayloads));
        expect(released, hasLength(2));
      },
    );

    test(
      'preserves metadata decoder errors and releases the failed delivery',
      () async {
        final failure = StateError('malformed worker metadata');
        final failed = <wamp_core.LazyMessagePayload>[];
        final released = <wamp_core.LazyMessagePayload>[];
        final broker = _FakeWampBroker(
          payloadDelivery: (deliver, original) {
            final payload = wamp_core.LazyMessagePayload.encoded(
              encoding: wamp_core.LazyPayloadEncoding.json,
              argumentsKeywordsBytes: Uint8List.fromList(const [123, 125]),
              argumentsKeywordsDecoder: (_) => throw failure,
            );
            failed.add(payload);
            deliver(
              wamp_core.LazyEventPayload(
                subscriptionId: original.subscriptionId,
                publicationId: original.publicationId,
                payload: payload,
              ),
            );
          },
        );
        final runner = WampWorkloadRunner(
          sessionFactory: (_) async =>
              _FakeWampSession(broker, useDirectEventHandler: true),
          logger: Logger.detached('pubsub_metadata_error_test'),
          releaseMessagePayload: (payload) {
            released.add(payload);
            return true;
          },
        );
        await expectLater(
          runner.run(
            WampScenario(
              transport: WampTransport.websocket,
              serializer: WampSerializer.json,
              mode: WampMode.pubsub,
              uri: 'bench.malformed.metadata',
              iterations: 1,
              concurrency: 1,
              payloadBytes: 16,
            ),
          ),
          throwsA(same(failure)),
        );
        expect(failed, hasLength(1));
        expect(released, [failed.single]);
      },
    );

    test('completes pubsub scenario after receiving matching events', () async {
      final broker = _FakeWampBroker();
      final released = <wamp_core.LazyMessagePayload>[];
      final runner = WampWorkloadRunner(
        sessionFactory: (_) async => _FakeWampSession(broker),
        logger: Logger.detached('pubsub_test'),
        eventTimeout: const Duration(seconds: 1),
        releaseMessagePayload: (payload) {
          released.add(payload);
          return true;
        },
      );
      final scenario = WampScenario(
        transport: WampTransport.rawsocket,
        serializer: WampSerializer.json,
        mode: WampMode.pubsub,
        uri: 'bench.topic',
        iterations: 3,
        concurrency: 2,
        payloadBytes: 8,
      );

      final samples = await runner.run(scenario);

      expect(samples, hasLength(6));
      expect(samples.where((sample) => sample.worker == 0), hasLength(3));
      expect(samples.where((sample) => sample.worker == 1), hasLength(3));
      expect(samples.every((sample) => sample.latencyMs >= 0), isTrue);
      expect(released, unorderedEquals(broker.deliveredPayloads));
      expect(
        {
          for (final p in released)
            (p.argumentsKeywords!['worker'], p.argumentsKeywords!['iteration']),
        },
        hasLength(6),
      );
    });

    test('supports pubsub workloads through direct event callbacks', () async {
      final broker = _FakeWampBroker();
      final runner = WampWorkloadRunner(
        sessionFactory: (_) async =>
            _FakeWampSession(broker, useDirectEventHandler: true),
        logger: Logger.detached('pubsub_direct_callback_test'),
        eventTimeout: const Duration(seconds: 1),
      );
      final scenario = WampScenario(
        transport: WampTransport.rawsocket,
        serializer: WampSerializer.json,
        mode: WampMode.pubsub,
        uri: 'bench.topic',
        iterations: 2,
        concurrency: 2,
        payloadBytes: 8,
      );

      final samples = await runner.run(scenario);

      expect(samples, hasLength(4));
      expect(samples.every((sample) => sample.latencyMs >= 0), isTrue);
    });

    test(
      'supports pubsub fanout workloads with multiple subscribers',
      () async {
        final broker = _FakeWampBroker();
        final runner = WampWorkloadRunner(
          sessionFactory: (_) async => _FakeWampSession(broker),
          logger: Logger.detached('pubsub_fanout_test'),
          eventTimeout: const Duration(seconds: 1),
        );
        final scenario = WampScenario(
          transport: WampTransport.websocket,
          serializer: WampSerializer.msgpack,
          mode: WampMode.pubsub,
          uri: 'bench.topic',
          iterations: 2,
          concurrency: 1,
          inFlightPerSession: 2,
          peerCount: 3,
          payloadBytes: 32,
        );

        final samples = await runner.run(scenario);

        expect(samples, hasLength(2));
        expect(
          samples.every((sample) => sample.responseBytes == 32 * 3),
          isTrue,
        );
        expect(broker.subscribeAdds, 3);
        expect(broker.subscribeRemoves, greaterThanOrEqualTo(3));
      },
    );

    test('throws when matching events do not arrive before timeout', () async {
      final broker = _FakeWampBroker(dropMetadata: true);
      final runner = WampWorkloadRunner(
        sessionFactory: (_) async => _FakeWampSession(broker),
        logger: Logger.detached('timeout_test'),
        eventTimeout: const Duration(milliseconds: 50),
      );
      final scenario = WampScenario(
        transport: WampTransport.rawsocket,
        serializer: WampSerializer.json,
        mode: WampMode.pubsub,
        uri: 'bench.topic',
        iterations: 1,
        concurrency: 1,
        payloadBytes: 4,
      );

      await expectLater(
        () => runner.run(scenario),
        throwsA(isA<TimeoutException>()),
      );
    });

    test(
      'throws when pubsub session open does not complete before timeout',
      () async {
        final runner = WampWorkloadRunner(
          sessionFactory: (_) => Completer<WampSession>().future,
          logger: Logger.detached('pubsub_open_timeout_test'),
          eventTimeout: const Duration(milliseconds: 50),
        );
        final scenario = WampScenario(
          transport: WampTransport.rawsocket,
          serializer: WampSerializer.json,
          mode: WampMode.pubsub,
          uri: 'bench.topic',
          iterations: 1,
          concurrency: 1,
          payloadBytes: 4,
        );

        await expectLater(
          () => runner.run(scenario),
          throwsA(isA<TimeoutException>()),
        );
      },
    );

    test(
      'throws when rpc peer session open does not complete before timeout',
      () async {
        final broker = _FakeWampBroker();
        var sessionOpenCount = 0;
        final runner = WampWorkloadRunner(
          sessionFactory: (_) async {
            sessionOpenCount += 1;
            if (sessionOpenCount == 1) {
              return _FakeWampSession(broker);
            }
            return Completer<WampSession>().future;
          },
          logger: Logger.detached('rpc_peer_open_timeout_test'),
          eventTimeout: const Duration(milliseconds: 50),
        );
        final scenario = WampScenario(
          transport: WampTransport.rawsocket,
          serializer: WampSerializer.json,
          peerSerializer: WampSerializer.cbor,
          mode: WampMode.rpc,
          uri: 'bench.rpc.echo',
          iterations: 1,
          concurrency: 1,
          payloadBytes: 4,
        );

        await expectLater(
          () => runner.run(scenario),
          throwsA(isA<TimeoutException>()),
        );
      },
    );

    test(
      'throws when rpc peer registration does not complete before timeout',
      () async {
        final broker = _FakeWampBroker();
        var sessionOpenCount = 0;
        final runner = WampWorkloadRunner(
          sessionFactory: (_) async {
            sessionOpenCount += 1;
            if (sessionOpenCount == 1) {
              return _FakeWampSession(broker);
            }
            return _FakeWampSession(broker, hangRegister: true);
          },
          logger: Logger.detached('rpc_peer_register_timeout_test'),
          eventTimeout: const Duration(milliseconds: 50),
        );
        final scenario = WampScenario(
          transport: WampTransport.rawsocket,
          serializer: WampSerializer.json,
          peerSerializer: WampSerializer.cbor,
          mode: WampMode.rpc,
          uri: 'bench.rpc.echo',
          iterations: 1,
          concurrency: 1,
          payloadBytes: 4,
        );

        await expectLater(
          () => runner.run(scenario),
          throwsA(isA<TimeoutException>()),
        );
      },
    );

    test('executes RPC scenario via the single-result call path', () async {
      final broker = _FakeWampBroker(
        callDelay: const Duration(milliseconds: 10),
      );
      final runner = WampWorkloadRunner(
        sessionFactory: (_) async => _FakeWampSession(broker),
        logger: Logger.detached('rpc_test'),
        eventTimeout: const Duration(seconds: 1),
      );
      final scenario = WampScenario(
        transport: WampTransport.rawsocket,
        serializer: WampSerializer.json,
        mode: WampMode.rpc,
        uri: 'bench.rpc.echo',
        iterations: 2,
        concurrency: 3,
        inFlightPerSession: 2,
        payloadBytes: 16,
      );

      final samples = await runner.run(scenario);

      expect(samples, hasLength(6));
      expect(broker.callCounts['bench.rpc.echo'], 6);
      expect(broker.maxConcurrentCalls, greaterThanOrEqualTo(2));
      expect(broker.lazyCallPayloads.toSet(), hasLength(6));
      final argumentsBytes = broker.lazyCallPayloads.first.argumentsBytes;
      expect(argumentsBytes, isNotNull);
      expect(
        broker.lazyCallPayloads.every(
          (payload) => identical(payload.argumentsBytes, argumentsBytes),
        ),
        isTrue,
      );
    });

    test('runs RPC operations until the configured minimum duration', () async {
      final broker = _FakeWampBroker(
        callDelay: const Duration(milliseconds: 2),
      );
      final runner = WampWorkloadRunner(
        sessionFactory: (_) async => _FakeWampSession(broker),
        logger: Logger.detached('rpc_minimum_duration_test'),
        eventTimeout: const Duration(seconds: 1),
      );
      final scenario = WampScenario(
        transport: WampTransport.rawsocket,
        serializer: WampSerializer.cbor,
        mode: WampMode.rpc,
        uri: 'bench.rpc.echo',
        iterations: 1,
        concurrency: 2,
        inFlightPerSession: 2,
        minimumDurationMs: 30,
        payloadBytes: 16,
      );
      final stopwatch = Stopwatch()..start();

      final samples = await runner.run(scenario);

      expect(
        stopwatch.elapsed,
        greaterThanOrEqualTo(const Duration(milliseconds: 30)),
      );
      expect(samples.length, greaterThan(scenario.concurrency));
      expect(broker.callCounts['bench.rpc.echo'], samples.length);
    });

    test('rejects minimum-duration use outside RPC and pubsub', () async {
      final runner = WampWorkloadRunner(
        sessionFactory: (_) async => _FakeWampSession(_FakeWampBroker()),
        logger: Logger.detached('unsupported_minimum_duration_test'),
      );
      final scenario = WampScenario(
        transport: WampTransport.rawsocket,
        serializer: WampSerializer.cbor,
        mode: WampMode.authenticate,
        uri: 'bench.auth',
        iterations: 1,
        concurrency: 1,
        minimumDurationMs: 10,
        payloadBytes: 0,
      );

      await expectLater(
        runner.run(scenario),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('keeps lazy RPC results encoded after timing completes', () async {
      var decoded = false;
      var releases = 0;
      final broker = _FakeWampBroker(
        lazyResultFactory: (_) => wamp_core.LazyResultPayload(
          callRequestId: 1,
          progress: false,
          payload: wamp_core.LazyMessagePayload.encoded(
            encoding: wamp_core.LazyPayloadEncoding.cbor,
            argumentsBytes: Uint8List.fromList(const [0x81, 0x01]),
            argumentsDecoder: (_) {
              decoded = true;
              throw StateError('benchmark must not decode a lazy RPC result');
            },
          ),
        ),
      );
      final runner = WampWorkloadRunner(
        sessionFactory: (_) async => _FakeWampSession(broker),
        logger: Logger.detached('rpc_lazy_result_test'),
        releaseMessagePayload: (payload) {
          releases += 1;
          expect(payload.argumentsBytes, isNotNull);
          return true;
        },
      );

      final samples = await runner.run(
        WampScenario(
          transport: WampTransport.rawsocket,
          serializer: WampSerializer.cbor,
          mode: WampMode.rpc,
          uri: 'bench.rpc.echo',
          iterations: 2,
          concurrency: 1,
          payloadBytes: 16,
        ),
      );

      expect(samples, hasLength(2));
      expect(decoded, isFalse);
      expect(releases, 2);
    });

    test('materializes transformed RPC results while timing', () async {
      var decoded = false;
      var decodedBeforeRelease = false;
      final broker = _FakeWampBroker(
        lazyResultFactory: (_) => wamp_core.LazyResultPayload(
          callRequestId: 1,
          progress: false,
          payload: wamp_core.LazyMessagePayload.encoded(
            encoding: wamp_core.LazyPayloadEncoding.cbor,
            argumentsBytes: Uint8List.fromList(const [0x81, 0x01]),
            argumentsDecoder: (_) {
              decoded = true;
              return const <dynamic>[1];
            },
          ),
        ),
      );
      final runner = WampWorkloadRunner(
        sessionFactory: (_) async => _FakeWampSession(broker),
        logger: Logger.detached('rpc_transformed_result_test'),
        releaseMessagePayload: (payload) {
          decodedBeforeRelease = decoded;
          return true;
        },
      );

      final samples = await runner.run(
        WampScenario(
          transport: WampTransport.rawsocket,
          serializer: WampSerializer.cbor,
          mode: WampMode.rpc,
          uri: 'bench.rpc.echo',
          iterations: 1,
          concurrency: 1,
          payloadBytes: 16,
          pptScheme: 'wamp',
          pptSerializer: 'cbor',
          pptCipher: 'aes256gcm',
          pptKeyId: 'benchmark-key',
        ),
      );

      expect(samples, hasLength(1));
      expect(decoded, isTrue);
      expect(decodedBeforeRelease, isTrue);
    });

    test('releases transformed RPC results when decoding fails', () async {
      var releases = 0;
      final broker = _FakeWampBroker(
        lazyResultFactory: (_) => wamp_core.LazyResultPayload(
          callRequestId: 1,
          progress: false,
          payload: wamp_core.LazyMessagePayload.encoded(
            encoding: wamp_core.LazyPayloadEncoding.cbor,
            argumentsBytes: Uint8List.fromList(const [0x81, 0x01]),
            argumentsDecoder: (_) => throw StateError('decode failed'),
          ),
        ),
      );
      final runner = WampWorkloadRunner(
        sessionFactory: (_) async => _FakeWampSession(broker),
        logger: Logger.detached('rpc_failed_decode_release_test'),
        releaseMessagePayload: (_) {
          releases += 1;
          return true;
        },
      );

      await expectLater(
        runner.run(
          WampScenario(
            transport: WampTransport.rawsocket,
            serializer: WampSerializer.cbor,
            mode: WampMode.rpc,
            uri: 'bench.rpc.echo',
            iterations: 1,
            concurrency: 1,
            payloadBytes: 16,
            pptScheme: 'wamp',
            pptSerializer: 'cbor',
            pptCipher: 'aes256gcm',
            pptKeyId: 'benchmark-key',
          ),
        ),
        throwsA(isA<StateError>()),
      );
      expect(releases, 1);
    });

    test('warms up three-chunk progressive RPC workloads', () async {
      final broker = _FakeWampBroker();
      final runner = WampWorkloadRunner(
        sessionFactory: (_) async => _FakeWampSession(broker),
        logger: Logger.detached('progressive_rpc_test'),
        eventTimeout: const Duration(seconds: 1),
      );
      final samples = await runner.run(
        WampScenario(
          transport: WampTransport.rawsocket,
          serializer: WampSerializer.json,
          mode: WampMode.progressiveRpc,
          uri: 'bench.progressive',
          iterations: 2,
          concurrency: 1,
          payloadBytes: 16,
        ),
      );

      expect(samples, hasLength(2));
      expect(samples.every((sample) => sample.requestBytes == 48), isTrue);
      expect(broker.callCounts['bench.progressive.worker.0'], 3);
    });

    test('executes timeout RPC workloads only for timeout errors', () async {
      final broker = _FakeWampBroker();
      final runner = WampWorkloadRunner(
        sessionFactory: (_) async => _FakeWampSession(broker),
        logger: Logger.detached('timeout_rpc_test'),
        eventTimeout: const Duration(seconds: 1),
      );
      final samples = await runner.run(
        WampScenario(
          transport: WampTransport.rawsocket,
          serializer: WampSerializer.json,
          mode: WampMode.timeoutRpc,
          uri: 'bench.timeout',
          iterations: 2,
          concurrency: 1,
          payloadBytes: 0,
          callTimeoutMs: 5,
        ),
      );

      expect(samples, hasLength(2));
      expect(samples.every((sample) => sample.latencyMs >= 5), isTrue);
    });

    test('executes all 15 statistics Meta API procedures', () async {
      final broker = _FakeWampBroker();
      final runner = WampWorkloadRunner(
        sessionFactory: (_) async => _FakeWampSession(broker),
        logger: Logger.detached('meta_api_test'),
        eventTimeout: const Duration(seconds: 1),
      );
      final samples = await runner.run(
        WampScenario(
          transport: WampTransport.websocket,
          serializer: WampSerializer.cbor,
          mode: WampMode.metaApi,
          uri: 'bench.meta',
          iterations: 2,
          concurrency: 1,
          payloadBytes: 0,
        ),
      );

      expect(samples, hasLength(2));
      expect(
        broker.callCounts.values.fold<int>(0, (sum, count) => sum + count),
        30,
      );
      expect(broker.callCounts.keys, hasLength(15));
      expect(broker.callCounts['wamp.session.count'], 2);
      expect(broker.callCounts['wamp.registration.count_callees'], 2);
      expect(broker.callCounts['wamp.subscription.count_subscribers'], 2);
    });

    test(
      'executes authenticate scenario by opening and closing sessions',
      () async {
        final broker = _FakeWampBroker();
        var openedSessions = 0;
        final closedSessions = <_FakeWampSession>[];
        final runner = WampWorkloadRunner(
          sessionFactory: (_) async {
            openedSessions += 1;
            final session = _FakeWampSession(broker);
            closedSessions.add(session);
            return session;
          },
          logger: Logger.detached('authenticate_test'),
          eventTimeout: const Duration(seconds: 1),
        );
        final scenario = WampScenario(
          transport: WampTransport.rawsocket,
          serializer: WampSerializer.json,
          mode: WampMode.authenticate,
          uri: 'bench.auth',
          iterations: 2,
          concurrency: 2,
          payloadBytes: 0,
        );

        final samples = await runner.run(scenario);

        expect(samples, hasLength(4));
        expect(openedSessions, 4);
        expect(closedSessions.every((session) => session.isClosed), isTrue);
      },
    );

    test('passes PPT options through pubsub and rpc workloads', () async {
      final broker = _FakeWampBroker();
      final runner = WampWorkloadRunner(
        sessionFactory: (_) async => _FakeWampSession(broker),
        logger: Logger.detached('ppt_options_test'),
        eventTimeout: const Duration(seconds: 1),
      );

      await runner.run(
        WampScenario(
          transport: WampTransport.rawsocket,
          serializer: WampSerializer.cbor,
          mode: WampMode.pubsub,
          uri: 'bench.topic',
          iterations: 1,
          concurrency: 1,
          payloadBytes: 8,
          pptScheme: 'x_custom_scheme',
        ),
      );
      expect(broker.lastPublishOptions?.pptScheme, 'x_custom_scheme');
      expect(broker.lastPublishOptions?.pptSerializer, 'cbor');

      await runner.run(
        WampScenario(
          transport: WampTransport.websocket,
          serializer: WampSerializer.msgpack,
          mode: WampMode.rpc,
          uri: 'bench.rpc.echo',
          iterations: 1,
          concurrency: 1,
          payloadBytes: 8,
          pptScheme: 'x_custom_scheme',
          pptSerializer: 'json',
          pptCipher: 'x_test_cipher',
          pptKeyId: 'test-key',
        ),
      );
      expect(broker.lastCallOptions?.pptScheme, 'x_custom_scheme');
      expect(broker.lastCallOptions?.pptSerializer, 'json');
      expect(broker.lastCallOptions?.pptCipher, 'x_test_cipher');
      expect(broker.lastCallOptions?.pptKeyId, 'test-key');
    });

    test(
      'executes publish-ack control workloads with direct-bind options',
      () async {
        final broker = _FakeWampBroker();
        final runner = WampWorkloadRunner(
          sessionFactory: (_) async => _FakeWampSession(broker),
          logger: Logger.detached('publish_ack_test'),
          eventTimeout: const Duration(seconds: 1),
        );
        final scenario = WampScenario(
          transport: WampTransport.rawsocket,
          serializer: WampSerializer.cbor,
          mode: WampMode.publishAck,
          uri: 'bench.control.topic',
          iterations: 2,
          concurrency: 2,
          payloadBytes: 8,
        );

        final samples = await runner.run(scenario);

        expect(samples, hasLength(4));
        expect(broker.lastPublishOptions?.acknowledge, isTrue);
        expect(broker.lastPublishOptions?.excludeMe, isTrue);
        expect(broker.lastPublishOptions?.discloseMe, isTrue);
      },
    );

    test(
      'publish-ack scenario times out when publish acknowledgement stalls',
      () async {
        final broker = _FakeWampBroker();
        final runner = WampWorkloadRunner(
          sessionFactory: (_) async =>
              _FakeWampSession(broker, hangPublishLazyPayload: true),
          logger: Logger.detached('publish_ack_timeout_test'),
          eventTimeout: const Duration(milliseconds: 50),
        );
        final scenario = WampScenario(
          transport: WampTransport.rawsocket,
          serializer: WampSerializer.cbor,
          mode: WampMode.publishAck,
          uri: 'bench.control.topic',
          iterations: 1,
          concurrency: 1,
          payloadBytes: 8,
        );

        await expectLater(
          () => runner.run(scenario),
          throwsA(isA<TimeoutException>()),
        );
      },
    );

    test('control workloads can add custom option fields', () async {
      final broker = _FakeWampBroker();
      final runner = WampWorkloadRunner(
        sessionFactory: (_) async => _FakeWampSession(broker),
        logger: Logger.detached('control_custom_fields_test'),
        eventTimeout: const Duration(seconds: 1),
      );
      final scenario = WampScenario(
        transport: WampTransport.rawsocket,
        serializer: WampSerializer.msgpack,
        mode: WampMode.registerCycle,
        uri: 'bench.control.proc',
        iterations: 1,
        concurrency: 1,
        payloadBytes: 0,
        controlCustomFields: true,
      );

      final samples = await runner.run(scenario);

      expect(samples, hasLength(1));
      expect(
        broker.lastRegisterOptions?.custom['_trace'],
        'bench.control.register_cycle',
      );
      expect(broker.lastRegisterOptions?.custom['_serializer'], 'msgpack');
    });

    test('executes subscribe-cycle control workloads', () async {
      final broker = _FakeWampBroker();
      final runner = WampWorkloadRunner(
        sessionFactory: (_) async => _FakeWampSession(broker),
        logger: Logger.detached('subscribe_cycle_test'),
        eventTimeout: const Duration(seconds: 1),
      );
      final scenario = WampScenario(
        transport: WampTransport.websocket,
        serializer: WampSerializer.msgpack,
        mode: WampMode.subscribeCycle,
        uri: 'bench.control.topic',
        iterations: 3,
        concurrency: 1,
        payloadBytes: 0,
      );

      final samples = await runner.run(scenario);

      expect(samples, hasLength(3));
      expect(broker.subscribeAdds, 3);
      expect(broker.subscribeRemoves, greaterThanOrEqualTo(3));
      expect(
        broker.lastSubscribeOptions?.match,
        wamp_core.SubscribeOptions.matchPrefix,
      );
      expect(broker.lastSubscribeOptions?.metaTopic, 'bench.control.meta');
      expect(broker.lastSubscribeOptions?.getRetained, isTrue);
    });

    test(
      'subscribe-cycle scenario times out when subscribe never completes',
      () async {
        final broker = _FakeWampBroker();
        final runner = WampWorkloadRunner(
          sessionFactory: (_) async =>
              _FakeWampSession(broker, hangSubscribe: true),
          logger: Logger.detached('subscribe_cycle_subscribe_timeout_test'),
          eventTimeout: const Duration(milliseconds: 50),
        );
        final scenario = WampScenario(
          transport: WampTransport.websocket,
          serializer: WampSerializer.msgpack,
          mode: WampMode.subscribeCycle,
          uri: 'bench.control.topic',
          iterations: 1,
          concurrency: 1,
          payloadBytes: 0,
        );

        await expectLater(
          () => runner.run(scenario),
          throwsA(isA<TimeoutException>()),
        );
      },
    );

    test(
      'subscribe-cycle scenario times out when unsubscribe never completes',
      () async {
        final broker = _FakeWampBroker();
        final runner = WampWorkloadRunner(
          sessionFactory: (_) async =>
              _FakeWampSession(broker, hangSubscriptionCancel: true),
          logger: Logger.detached('subscribe_cycle_unsubscribe_timeout_test'),
          eventTimeout: const Duration(milliseconds: 50),
          cancelCleanupTimeout: const Duration(milliseconds: 10),
        );
        final scenario = WampScenario(
          transport: WampTransport.websocket,
          serializer: WampSerializer.msgpack,
          mode: WampMode.subscribeCycle,
          uri: 'bench.control.topic',
          iterations: 1,
          concurrency: 1,
          payloadBytes: 0,
        );

        await expectLater(
          () => runner.run(scenario),
          throwsA(isA<TimeoutException>()),
        );
      },
    );

    test('executes register-cycle control workloads', () async {
      final broker = _FakeWampBroker();
      final runner = WampWorkloadRunner(
        sessionFactory: (_) async => _FakeWampSession(broker),
        logger: Logger.detached('register_cycle_test'),
        eventTimeout: const Duration(seconds: 1),
      );
      final scenario = WampScenario(
        transport: WampTransport.rawsocket,
        serializer: WampSerializer.json,
        mode: WampMode.registerCycle,
        uri: 'bench.control.proc',
        iterations: 2,
        concurrency: 2,
        payloadBytes: 0,
      );

      final samples = await runner.run(scenario);

      expect(samples, hasLength(4));
      expect(broker.registerAdds, 4);
      expect(broker.registerRemoves, 4);
      expect(broker.lastRegisterOptions?.discloseCaller, isTrue);
      expect(
        broker.lastRegisterOptions?.match,
        wamp_core.RegisterOptions.matchPrefix,
      );
      expect(
        broker.lastRegisterOptions?.invoke,
        wamp_core.RegisterOptions.invocationPolicyRoundRobin,
      );
    });

    test(
      'register-cycle scenario times out when register never completes',
      () async {
        final broker = _FakeWampBroker();
        final runner = WampWorkloadRunner(
          sessionFactory: (_) async =>
              _FakeWampSession(broker, hangRegister: true),
          logger: Logger.detached('register_cycle_register_timeout_test'),
          eventTimeout: const Duration(milliseconds: 50),
        );
        final scenario = WampScenario(
          transport: WampTransport.rawsocket,
          serializer: WampSerializer.json,
          mode: WampMode.registerCycle,
          uri: 'bench.control.proc',
          iterations: 1,
          concurrency: 1,
          payloadBytes: 0,
        );

        await expectLater(
          () => runner.run(scenario),
          throwsA(isA<TimeoutException>()),
        );
      },
    );

    test(
      'register-cycle scenario times out when unregister never completes',
      () async {
        final broker = _FakeWampBroker();
        final runner = WampWorkloadRunner(
          sessionFactory: (_) async =>
              _FakeWampSession(broker, hangRegistrationCancel: true),
          logger: Logger.detached('register_cycle_unregister_timeout_test'),
          eventTimeout: const Duration(milliseconds: 50),
          cancelCleanupTimeout: const Duration(milliseconds: 10),
        );
        final scenario = WampScenario(
          transport: WampTransport.rawsocket,
          serializer: WampSerializer.json,
          mode: WampMode.registerCycle,
          uri: 'bench.control.proc',
          iterations: 1,
          concurrency: 1,
          payloadBytes: 0,
        );

        await expectLater(
          () => runner.run(scenario),
          throwsA(isA<TimeoutException>()),
        );
      },
    );

    test('executes cancel-cycle control workloads', () async {
      final broker = _FakeWampBroker();
      final runner = WampWorkloadRunner(
        sessionFactory: (_) async => _FakeWampSession(broker),
        logger: Logger.detached('cancel_cycle_test'),
        eventTimeout: const Duration(seconds: 1),
      );
      final scenario = WampScenario(
        transport: WampTransport.websocket,
        serializer: WampSerializer.json,
        mode: WampMode.cancelCycle,
        uri: 'bench.control.cancel',
        iterations: 3,
        concurrency: 1,
        payloadBytes: 0,
      );

      final samples = await runner.run(scenario);

      expect(samples, hasLength(3));
      expect(broker.registerAdds, 1);
      expect(broker.registerRemoves, 1);
      expect(broker.cancelCalls, 3);
      expect(broker.lastCancelMode, wamp_core.CancelOptions.modeKillNoWait);
    });

    test(
      'cancel-cycle cleanup closes sessions when unregister hangs',
      () async {
        final caller = _CancelCleanupSession();
        final callee = _CancelCleanupSession(hangRegistrationCancel: true);
        var sessionFactoryCalls = 0;
        final runner = WampWorkloadRunner(
          sessionFactory: (_) async {
            sessionFactoryCalls += 1;
            return sessionFactoryCalls == 1 ? caller : callee;
          },
          logger: Logger.detached('cancel_cycle_cleanup_test'),
          eventTimeout: const Duration(seconds: 1),
          cancelCleanupTimeout: const Duration(milliseconds: 10),
        );
        final scenario = WampScenario(
          transport: WampTransport.rawsocket,
          serializer: WampSerializer.json,
          mode: WampMode.cancelCycle,
          uri: 'bench.control.cancel',
          iterations: 1,
          concurrency: 1,
          payloadBytes: 0,
        );

        final samples = await runner.run(scenario);

        expect(samples, hasLength(1));
        expect(callee.registrationCancelCalls, 1);
        expect(callee.closed, isTrue);
        expect(caller.closed, isTrue);
      },
    );

    test('cancel-cycle scenario times out when cancel calls never finish', () {
      final caller = _CancelCleanupSession(hangCancelCall: true);
      final callee = _CancelCleanupSession();
      var sessionFactoryCalls = 0;
      final runner = WampWorkloadRunner(
        sessionFactory: (_) async {
          sessionFactoryCalls += 1;
          return sessionFactoryCalls == 1 ? caller : callee;
        },
        logger: Logger.detached('cancel_cycle_timeout_test'),
        eventTimeout: const Duration(milliseconds: 10),
        cancelCleanupTimeout: const Duration(milliseconds: 10),
      );
      final scenario = WampScenario(
        transport: WampTransport.rawsocket,
        serializer: WampSerializer.json,
        mode: WampMode.cancelCycle,
        uri: 'bench.control.cancel',
        iterations: 1,
        concurrency: 1,
        payloadBytes: 0,
      );

      expect(() => runner.run(scenario), throwsA(isA<TimeoutException>()));
    });

    test(
      'executes pubsub scenario with multiple in-flight publishes per worker',
      () async {
        final broker = _FakeWampBroker(
          publishDelay: const Duration(milliseconds: 10),
        );
        final runner = WampWorkloadRunner(
          sessionFactory: (_) async => _FakeWampSession(broker),
          logger: Logger.detached('pubsub_inflight_test'),
          eventTimeout: const Duration(seconds: 1),
        );
        final scenario = WampScenario(
          transport: WampTransport.rawsocket,
          serializer: WampSerializer.json,
          mode: WampMode.pubsub,
          uri: 'bench.topic',
          iterations: 4,
          concurrency: 1,
          inFlightPerSession: 2,
          payloadBytes: 16,
        );

        final samples = await runner.run(scenario);

        expect(samples, hasLength(4));
        expect(broker.maxConcurrentPublishes, greaterThanOrEqualTo(2));
        expect(broker.lazyPublishPayloads, hasLength(4));
        final argumentsBytes = broker.lazyPublishPayloads.first.argumentsBytes;
        expect(argumentsBytes, isNotNull);
        expect(
          broker.lazyPublishPayloads.every(
            (payload) => identical(payload.argumentsBytes, argumentsBytes),
          ),
          isTrue,
        );
        expect(
          broker.lazyPublishPayloads
              .map(
                (payload) => (
                  payload.argumentsKeywords!['worker'],
                  payload.argumentsKeywords!['iteration'],
                ),
              )
              .toSet(),
          equals({
            for (var iteration = 0; iteration < 4; iteration++) (0, iteration),
          }),
        );
      },
    );

    test('supports multiple concurrent event waiters', () {
      fakeAsync((async) {
        final buffer = WampEventBuffer();
        final first = _EventObservation(
          buffer.nextWhere(
            (event) => event.argumentsKeywords?['worker'] == 1,
          ),
        );
        final second = _EventObservation(
          buffer.nextWhere(
            (event) => event.argumentsKeywords?['worker'] == 2,
          ),
        );
        final eventOne = _bufferEvent(1);
        final eventTwo = _bufferEvent(2);
        buffer.add(eventTwo);
        async.flushMicrotasks();
        expect(first.values, isEmpty);
        expect(second.values, [eventTwo]);
        expect(first.errors, isEmpty);
        expect(second.errors, isEmpty);
        buffer.add(eventOne);
        async.flushMicrotasks();
        expect(first.values, [eventOne]);
        expect(second.values, [eventTwo]);
        expect(first.values.single.argumentsKeywords?['worker'], 1);
        expect(second.values.single.argumentsKeywords?['worker'], 2);
        buffer.close();
        async.flushMicrotasks();
        expect(first.errors, isEmpty);
        expect(second.errors, isEmpty);
      });
    });

    test('RPC scenario times out when call never yields', () async {
      final runner = WampWorkloadRunner(
        sessionFactory: (_) async => _HangingRpcSession(),
        logger: Logger.detached('rpc_hang_test'),
        eventTimeout: const Duration(milliseconds: 50),
      );
      final scenario = WampScenario(
        transport: WampTransport.rawsocket,
        serializer: WampSerializer.json,
        mode: WampMode.rpc,
        uri: 'bench.rpc.echo',
        iterations: 1,
        concurrency: 1,
        payloadBytes: 8,
      );

      await expectLater(
        () => runner.run(scenario),
        throwsA(isA<TimeoutException>()),
      );
    });

    test('passes scenario transport into the session factory', () async {
      final broker = _FakeWampBroker();
      final seenTransports = <WampTransport>[];
      final seenClientImplementations = <WampClientImplementation>[];
      final seenSerializers = <WampSerializer>[];
      final runner = WampWorkloadRunner(
        sessionFactory: (scenario) async {
          seenTransports.add(scenario.transport);
          seenClientImplementations.add(scenario.clientImplementation);
          seenSerializers.add(scenario.serializer);
          return _FakeWampSession(broker);
        },
        logger: Logger.detached('transport_test'),
        eventTimeout: const Duration(seconds: 1),
      );
      final scenario = WampScenario(
        transport: WampTransport.websocket,
        clientImplementation: WampClientImplementation.native,
        serializer: WampSerializer.msgpack,
        mode: WampMode.rpc,
        uri: 'bench.rpc.echo',
        iterations: 1,
        concurrency: 2,
        payloadBytes: 8,
      );

      final samples = await runner.run(scenario);

      expect(samples, hasLength(2));
      expect(seenTransports, everyElement(equals(WampTransport.websocket)));
      expect(
        seenClientImplementations,
        everyElement(equals(WampClientImplementation.native)),
      );
      expect(seenSerializers, everyElement(equals(WampSerializer.msgpack)));
    });

    test(
      'uses peer serializer sessions for mixed pubsub and rpc workloads',
      () async {
        final broker = _FakeWampBroker();
        final seenSerializers = <WampSerializer>[];
        final runner = WampWorkloadRunner(
          sessionFactory: (scenario) async {
            seenSerializers.add(scenario.serializer);
            return _FakeWampSession(broker);
          },
          logger: Logger.detached('peer_serializer_test'),
          eventTimeout: const Duration(seconds: 1),
        );

        await runner.run(
          WampScenario(
            transport: WampTransport.rawsocket,
            serializer: WampSerializer.json,
            peerSerializer: WampSerializer.cbor,
            mode: WampMode.pubsub,
            uri: 'bench.topic',
            iterations: 1,
            concurrency: 1,
            payloadBytes: 8,
          ),
        );
        await runner.run(
          WampScenario(
            transport: WampTransport.websocket,
            serializer: WampSerializer.msgpack,
            peerSerializer: WampSerializer.json,
            mode: WampMode.rpc,
            uri: 'bench.rpc.echo',
            iterations: 1,
            concurrency: 1,
            payloadBytes: 8,
          ),
        );

        expect(
          seenSerializers,
          equals([
            WampSerializer.json,
            WampSerializer.cbor,
            WampSerializer.msgpack,
            WampSerializer.json,
          ]),
        );
        expect(broker.callCounts['bench.rpc.echo.worker.0'], 1);
      },
    );
  });

  group('WampScenario', () {
    test('defaults transport to rawsocket when omitted', () {
      final scenario = WampScenario.fromJson({
        'mode': 'pubsub',
        'uri': 'bench.topic',
      });

      expect(scenario.transport, WampTransport.rawsocket);
      expect(scenario.clientImplementation, WampClientImplementation.dart);
      expect(scenario.serializer, WampSerializer.json);
      expect(scenario.mode, WampMode.pubsub);
    });

    test('parses native client implementation aliases', () {
      final scenario = WampScenario.fromJson({
        'transport': 'rawsocket',
        'client_impl': 'rust',
        'mode': 'rpc',
        'uri': 'bench.rpc.echo',
      });

      expect(scenario.clientImplementation, WampClientImplementation.native);
    });

    test('parses websocket transport aliases', () {
      final scenario = WampScenario.fromJson({
        'transport': 'ws',
        'mode': 'rpc',
        'uri': 'bench.rpc.echo',
      });

      expect(scenario.transport, WampTransport.websocket);
      expect(scenario.mode, WampMode.rpc);
    });

    test('parses msgpack serializer aliases', () {
      final scenario = WampScenario.fromJson({
        'transport': 'rawsocket',
        'serializer': 'messagepack',
        'mode': 'rpc',
        'uri': 'bench.rpc.echo',
      });

      expect(scenario.serializer, WampSerializer.msgpack);
    });

    test('parses cbor serializer', () {
      final scenario = WampScenario.fromJson({
        'transport': 'ws',
        'serializer': 'cbor',
        'mode': 'pubsub',
        'uri': 'bench.topic',
      });

      expect(scenario.serializer, WampSerializer.cbor);
    });

    test('parses in-flight-per-session overrides', () {
      final scenario = WampScenario.fromJson({
        'transport': 'rawsocket',
        'mode': 'rpc',
        'uri': 'bench.rpc.echo',
        'in_flight_per_session': 4,
      });

      expect(scenario.inFlightPerSession, 4);
    });

    test('parses peer-count overrides', () {
      final scenario = WampScenario.fromJson({
        'transport': 'ws',
        'serializer': 'msgpack',
        'mode': 'pubsub',
        'uri': 'bench.topic',
        'peer_count': 8,
      });

      expect(scenario.peerCount, 8);
      expect(scenario.toJson()['peer_count'], 8);
    });

    test('parses PPT overrides', () {
      final scenario = WampScenario.fromJson({
        'transport': 'ws',
        'serializer': 'cbor',
        'peer_serializer': 'json',
        'mode': 'rpc',
        'uri': 'bench.rpc.echo',
        'ppt_scheme': 'x_custom_scheme',
        'ppt_serializer': 'msgpack',
      });

      expect(scenario.peerSerializer, WampSerializer.json);
      expect(scenario.pptScheme, 'x_custom_scheme');
      expect(scenario.pptSerializer, 'msgpack');
    });

    test('parses and round-trips WAMP E2EE profile fields', () {
      final scenario = WampScenario.fromJson({
        'transport': 'ws',
        'serializer': 'json',
        'mode': 'rpc',
        'uri': 'bench.rpc.echo',
        'ppt_scheme': wamp_core.ConnectanumE2eeProfile.scheme,
        'ppt_serializer': wamp_core.ConnectanumE2eeProfile.serializer,
        'ppt_cipher': wamp_core.ConnectanumE2eeProfile.aes256Gcm,
        'ppt_keyid': 'benchmark-key',
      });

      expect(scenario.pptScheme, wamp_core.ConnectanumE2eeProfile.scheme);
      expect(
        scenario.pptSerializer,
        wamp_core.ConnectanumE2eeProfile.serializer,
      );
      expect(scenario.pptCipher, wamp_core.ConnectanumE2eeProfile.aes256Gcm);
      expect(scenario.pptKeyId, 'benchmark-key');
      expect(scenario.toJson()['ppt_cipher'], 'aes256gcm');
      expect(scenario.toJson()['ppt_keyid'], 'benchmark-key');
    });

    test('rejects incomplete or invalid WAMP E2EE benchmark profiles', () {
      Map<String, Object?> profile({
        String serializer = 'cbor',
        String? cipher = 'aes256gcm',
        String? keyId = 'benchmark-key',
      }) => {
        'mode': 'rpc',
        'uri': 'bench.rpc.echo',
        'ppt_scheme': 'wamp',
        'ppt_serializer': serializer,
        'ppt_cipher': ?cipher,
        'ppt_keyid': ?keyId,
      };

      expect(
        () => WampScenario.fromJson(profile(serializer: 'json')),
        throwsFormatException,
      );
      expect(
        () => WampScenario.fromJson(profile(cipher: null)),
        throwsFormatException,
      );
      expect(
        () => WampScenario.fromJson(profile(cipher: 'unsupported')),
        throwsFormatException,
      );
      expect(
        () => WampScenario.fromJson(profile(keyId: null)),
        throwsFormatException,
      );
    });

    for (final cipher in ['xsalsa20poly1305', 'aes256gcm']) {
      test(
        'round-trips an explicit typed FlatBuffers E2EE $cipher scenario',
        () {
          final scenario = WampScenario.fromJson({
            'transport': 'rawsocket',
            'client_impl': 'dart',
            'serializer': 'json',
            'mode': 'rpc',
            'uri': 'bench.rpc.echo',
            'ppt_scheme': 'wamp',
            'ppt_serializer': 'flatbuffers',
            'ppt_cipher': cipher,
            'ppt_keyid': 'benchmark-key',
          });
          expect(
            WampScenario.fromJson(scenario.toJson()).pptSerializer,
            'flatbuffers',
          );
          final provider = e2eeProviderFactoryForScenario(scenario)!();
          final options = wamp_core.PublishOptions(pptScheme: 'wamp');
          final bytes = Uint8List.fromList([1, 2, 3, 4]);
          final packed = provider.packPayload([bytes], null, options);
          final clear = provider.unpackPayload(packed, options);
          expect(options.pptSerializer, 'flatbuffers');
          final profile = provider as wamp_core.WampE2eeProfileSupport;
          expect(
            profile.supportsE2eeProfile(
              version: 2,
              scheme: 'wamp',
              serializer: 'flatbuffers',
              cipher: cipher,
            ),
            isTrue,
          );
          expect(
            profile.supportsE2eeProfile(
              version: 1,
              scheme: 'wamp',
              serializer: 'flatbuffers',
              cipher: cipher,
            ),
            isFalse,
          );
          expect(clear.arguments, [bytes]);
        },
      );
    }

    test('rejects typed FlatBuffers E2EE file scenarios', () {
      expect(
        () => WampScenario.fromJson({
          'mode': 'file_transfer',
          'uri': 'bench.file.receive',
          'ppt_scheme': 'wamp',
          'ppt_serializer': 'flatbuffers',
          'ppt_cipher': 'aes256gcm',
          'ppt_keyid': 'benchmark-key',
        }),
        throwsFormatException,
      );
    });

    test('builds a real Dart AES-GCM provider for E2EE scenarios', () {
      final scenario = WampScenario.fromJson({
        'transport': 'rawsocket',
        'client_impl': 'dart',
        'serializer': 'cbor',
        'mode': 'pubsub',
        'uri': 'bench.topic',
        'ppt_scheme': 'wamp',
        'ppt_serializer': 'cbor',
        'ppt_cipher': 'aes256gcm',
        'ppt_keyid': 'benchmark-key',
      });
      final provider = e2eeProviderFactoryForScenario(scenario)!();
      final options = wamp_core.PublishOptions(pptScheme: 'wamp');

      final packed = provider.packPayload(
        const ['encrypted benchmark payload'],
        const {'iteration': 7},
        options,
      );
      final unpacked = provider.unpackPayload(packed, options);

      expect(options.pptSerializer, 'cbor');
      expect(options.pptCipher, 'aes256gcm');
      expect(options.pptKeyId, 'benchmark-key');
      expect(unpacked.arguments, const ['encrypted benchmark payload']);
      expect(unpacked.argumentsKeywords, const {'iteration': 7});
    });

    test('parses websocket fragmentation overrides', () {
      final scenario = WampScenario.fromJson({
        'transport': 'ws',
        'serializer': 'msgpack',
        'mode': 'rpc',
        'uri': 'bench.rpc.echo',
        'websocket_fragment_size': 4096,
      });

      expect(scenario.websocketFragmentSize, 4096);
      expect(scenario.toJson()['websocket_fragment_size'], 4096);
    });

    test('parses file chunk size overrides', () {
      final scenario = WampScenario.fromJson({
        'transport': 'rawsocket',
        'serializer': 'cbor',
        'mode': 'file_transfer',
        'uri': 'bench.file.set',
        'file_chunk_bytes': 2 * 1024 * 1024,
      });

      expect(scenario.fileChunkBytes, 2 * 1024 * 1024);
      expect(scenario.toJson()['file_chunk_bytes'], 2 * 1024 * 1024);
    });

    test('rejects non-positive file chunk sizes', () {
      expect(
        () => WampScenario.fromJson({
          'transport': 'rawsocket',
          'serializer': 'cbor',
          'mode': 'file_transfer',
          'uri': 'bench.file.set',
          'file_chunk_bytes': 0,
        }),
        throwsFormatException,
      );
    });

    test('parses and validates event timeout overrides', () {
      final scenario = WampScenario.fromJson({
        'transport': 'rawsocket',
        'serializer': 'cbor',
        'mode': 'file_transfer',
        'uri': 'bench.file.set',
        'event_timeout_ms': 300000,
      });

      expect(scenario.eventTimeoutMs, 300000);
      expect(scenario.toJson()['event_timeout_ms'], 300000);
      expect(scenario.copyWith().eventTimeoutMs, 300000);
      expect(
        () => WampScenario.fromJson({
          'transport': 'rawsocket',
          'serializer': 'cbor',
          'mode': 'file_transfer',
          'uri': 'bench.file.set',
          'event_timeout_ms': 0,
        }),
        throwsFormatException,
      );
    });

    test('parses control custom field overrides', () {
      final scenario = WampScenario.fromJson({
        'transport': 'rawsocket',
        'serializer': 'msgpack',
        'mode': 'register_cycle',
        'uri': 'bench.control.proc',
        'control_custom_fields': true,
      });

      expect(scenario.controlCustomFields, isTrue);
      expect(scenario.toJson()['control_custom_fields'], isTrue);
    });

    test('parses control workload modes', () {
      final authenticate = WampScenario.fromJson({
        'transport': 'rawsocket',
        'mode': 'authenticate',
        'uri': 'bench.auth',
      });
      final publishAck = WampScenario.fromJson({
        'transport': 'rawsocket',
        'serializer': 'json',
        'mode': 'publish_ack',
        'uri': 'bench.control.topic',
      });
      final subscribeCycle = WampScenario.fromJson({
        'transport': 'ws',
        'serializer': 'cbor',
        'mode': 'subscribe_cycle',
        'uri': 'bench.control.topic',
      });
      final registerCycle = WampScenario.fromJson({
        'transport': 'rawsocket',
        'serializer': 'msgpack',
        'mode': 'register_cycle',
        'uri': 'bench.control.proc',
      });
      final cancelCycle = WampScenario.fromJson({
        'transport': 'rawsocket',
        'serializer': 'json',
        'mode': 'cancel_cycle',
        'uri': 'bench.control.cancel',
      });

      expect(authenticate.mode, WampMode.authenticate);
      expect(publishAck.mode, WampMode.publishAck);
      expect(subscribeCycle.mode, WampMode.subscribeCycle);
      expect(registerCycle.mode, WampMode.registerCycle);
      expect(cancelCycle.mode, WampMode.cancelCycle);
      expect(authenticate.toJson()['mode'], 'authenticate');
      expect(publishAck.toJson()['mode'], 'publish_ack');
      expect(subscribeCycle.toJson()['mode'], 'subscribe_cycle');
      expect(registerCycle.toJson()['mode'], 'register_cycle');
      expect(cancelCycle.toJson()['mode'], 'cancel_cycle');
    });

    test('parses final release workload modes and timeout budget', () {
      final progressive = WampScenario.fromJson({
        'transport': 'rawsocket',
        'serializer': 'json',
        'mode': 'progressive_rpc',
        'uri': 'bench.progressive',
      });
      final timeout = WampScenario.fromJson({
        'transport': 'websocket',
        'serializer': 'cbor',
        'mode': 'timeout_rpc',
        'uri': 'bench.timeout',
        'call_timeout_ms': 40,
      });
      final meta = WampScenario.fromJson({
        'transport': 'rawsocket',
        'serializer': 'msgpack',
        'mode': 'meta_api',
        'uri': 'bench.meta',
      });
      final file = WampScenario.fromJson({
        'transport': 'rawsocket',
        'serializer': 'cbor',
        'mode': 'file_transfer',
        'uri': 'bench.file',
        'payload_bytes': 32 * 1024 * 1024,
      });

      expect(progressive.mode, WampMode.progressiveRpc);
      expect(timeout.mode, WampMode.timeoutRpc);
      expect(timeout.callTimeoutMs, 40);
      expect(meta.mode, WampMode.metaApi);
      expect(file.mode, WampMode.fileTransfer);
      expect(file.rawSocketMessageLengthExponent, 30);
      expect(progressive.rawSocketMessageLengthExponent, 24);
      expect(progressive.toJson()['mode'], 'progressive_rpc');
      expect(timeout.toJson()['call_timeout_ms'], 40);
      expect(meta.toJson()['mode'], 'meta_api');
      expect(file.toJson()['mode'], 'file_transfer');
    });

    test('parses realm and WAMP auth fields', () {
      final scenario = WampScenario.fromJson({
        'realm': 'bench.secure',
        'auth_method': 'ticket',
        'auth_id': 'bench-user',
        'auth_secret': 'bench-ticket',
        'transport': 'rawsocket',
        'mode': 'rpc',
        'uri': 'bench.rpc.echo',
      });

      expect(scenario.realmUri, 'bench.secure');
      expect(scenario.authMethod, 'ticket');
      expect(scenario.authId, 'bench-user');
      expect(scenario.authSecret, 'bench-ticket');
      expect(scenario.toJson()['realm'], 'bench.secure');
      expect(scenario.toJson()['auth_method'], 'ticket');
    });

    test('parses secure transport selection', () {
      final scenario = WampScenario.fromJson({
        'realm': 'bench.secure',
        'auth_method': 'ticket',
        'transport': 'ws',
        'mode': 'rpc',
        'uri': 'bench.rpc.echo',
        'secure_transport': true,
      });

      expect(scenario.secureTransport, isTrue);
      expect(scenario.toJson()['secure_transport'], isTrue);
    });
  });

  group('authenticationMethodsForScenario', () {
    test('returns null for anonymous auth', () {
      final scenario = WampScenario(
        transport: WampTransport.rawsocket,
        serializer: WampSerializer.json,
        mode: WampMode.rpc,
        uri: 'bench.rpc.echo',
        iterations: 1,
        concurrency: 1,
        payloadBytes: 0,
      );

      expect(authenticationMethodsForScenario(scenario), isNull);
    });

    test('builds ticket auth for ticket scenarios', () {
      final scenario = WampScenario(
        realmUri: 'bench.secure',
        authMethod: 'ticket',
        authId: 'bench-user',
        authSecret: 'bench-ticket',
        transport: WampTransport.rawsocket,
        serializer: WampSerializer.json,
        mode: WampMode.rpc,
        uri: 'bench.rpc.echo',
        iterations: 1,
        concurrency: 1,
        payloadBytes: 0,
      );

      final methods = authenticationMethodsForScenario(scenario);

      expect(methods, isNotNull);
      expect(methods, hasLength(1));
      expect(methods!.single.getName(), 'ticket');
    });
  });

  group('WampEventBuffer', () {
    test('replays buffered matching events to later waiters', () {
      fakeAsync((async) {
        final buffer = WampEventBuffer();
        final event = _bufferEvent(1, iteration: 2);
        buffer.add(event);
        final replay = _EventObservation(
          buffer.nextWhere(
            (event) =>
                event.argumentsKeywords?['worker'] == 1 &&
                event.argumentsKeywords?['iteration'] == 2,
          ),
        );
        async.flushMicrotasks();
        expect(replay.values, [event]);
        expect(replay.errors, isEmpty);
        expect(replay.values.single.argumentsKeywords?['worker'], 1);
        expect(replay.values.single.argumentsKeywords?['iteration'], 2);
        buffer.close();
      });
    });

    test('completes pending waiter when matching event arrives later', () {
      fakeAsync((async) {
        final buffer = WampEventBuffer();
        final wanted = _EventObservation(
          buffer.nextWhere(
            (event) => event.argumentsKeywords?['worker'] == 7,
          ),
        );
        final other = _bufferEvent(3);
        final event = _bufferEvent(7);
        buffer.add(other);
        async.flushMicrotasks();
        expect(wanted.values, isEmpty);
        expect(wanted.errors, isEmpty);
        buffer.add(event);
        async.flushMicrotasks();
        expect(wanted.values, [event]);
        expect(wanted.values.single.argumentsKeywords?['worker'], 7);
        expect(wanted.errors, isEmpty);
        final replay = _EventObservation(buffer.nextWhere((_) => true));
        async.flushMicrotasks();
        expect(replay.values, [other]);
        expect(replay.errors, isEmpty);
        buffer.close();
      });
    });

    test('propagates matcher failures without dropping the event', () {
      fakeAsync((async) {
        final buffer = WampEventBuffer();
        final error = StateError('payload decode failed');
        final failed = _EventObservation(buffer.nextWhere((_) => throw error));
        final event = _bufferEvent(9);
        buffer.add(event);
        async.flushMicrotasks();
        expect(failed.values, isEmpty);
        expect(failed.errors, hasLength(1));
        expect(failed.errors.single, same(error));
        final replay = _EventObservation(buffer.nextWhere((_) => true));
        async.flushMicrotasks();
        expect(replay.values, [event]);
        expect(replay.errors, isEmpty);
        buffer.close();
      });
    });
  });
}

class _EventObservation {
  _EventObservation(Future<wamp_core.LazyEventPayload> future) {
    future.then<void>(
      values.add,
      onError: (Object error) {
        errors.add(error);
      },
    );
  }

  final values = <wamp_core.LazyEventPayload>[];
  final errors = <Object>[];
}

wamp_core.LazyEventPayload _bufferEvent(int worker, {int? iteration}) =>
    wamp_core.Event(
      1,
      worker,
      wamp_core.EventDetails(),
      argumentsKeywords: {
        'worker': worker,
        'iteration': ?iteration,
      },
    ).toLazyEventPayload();

class _FakeWampBroker {
  _FakeWampBroker({
    this.dropMetadata = false,
    this.callDelay = Duration.zero,
    this.publishDelay = Duration.zero,
    this.lazyResultFactory,
    this.payloadDelivery,
  });

  final Map<String, List<StreamController<wamp_core.Event>>> _subscribers = {};
  final Map<String, List<StreamController<wamp_core.LazyEventPayload>>>
  _payloadSubscribers = {};
  final Map<String, List<void Function(wamp_core.Event event)>>
  _callbackSubscribers = {};
  final Map<String, List<void Function(wamp_core.LazyEventPayload event)>>
  _payloadCallbackSubscribers = {};
  final Map<String, int> callCounts = {};
  final List<wamp_core.LazyMessagePayload> lazyCallPayloads = [];
  final List<wamp_core.LazyMessagePayload> lazyPublishPayloads = [];
  final List<wamp_core.LazyMessagePayload> deliveredPayloads = [];
  final void Function(
    void Function(wamp_core.LazyEventPayload),
    wamp_core.LazyEventPayload,
  )?
  payloadDelivery;
  final bool dropMetadata;
  final Duration callDelay;
  final Duration publishDelay;
  final wamp_core.LazyResultPayload Function(wamp_core.LazyMessagePayload)?
  lazyResultFactory;
  wamp_core.CallOptions? lastCallOptions;
  wamp_core.PublishOptions? lastPublishOptions;
  wamp_core.SubscribeOptions? lastSubscribeOptions;
  wamp_core.RegisterOptions? lastRegisterOptions;
  String? lastCancelMode;
  Duration? fileReceiverIdleTimeout;
  int? fileReceiverMaxChunkSize;
  int _activeCalls = 0;
  int maxConcurrentCalls = 0;
  int _activePublishes = 0;
  int maxConcurrentPublishes = 0;
  int subscribeAdds = 0;
  int subscribeRemoves = 0;
  int registerAdds = 0;
  int registerRemoves = 0;
  int cancelCalls = 0;
  final Map<String, FutureOr<void> Function(wamp_core.LazyInvocationPayload)>
  _lazyRegistrations = {};

  void addSubscriber(
    String topic,
    StreamController<wamp_core.Event> controller,
  ) {
    subscribeAdds += 1;
    final list = _subscribers.putIfAbsent(topic, () => []);
    list.add(controller);
  }

  void removeSubscriber(
    String topic,
    StreamController<wamp_core.Event> controller,
  ) {
    subscribeRemoves += 1;
    final list = _subscribers[topic];
    if (list == null) {
      return;
    }
    list.remove(controller);
    if (list.isEmpty) {
      _subscribers.remove(topic);
    }
  }

  void addCallbackSubscriber(
    String topic,
    void Function(wamp_core.Event event) onEvent,
  ) {
    subscribeAdds += 1;
    final list = _callbackSubscribers.putIfAbsent(topic, () => []);
    list.add(onEvent);
  }

  void removeCallbackSubscriber(
    String topic,
    void Function(wamp_core.Event event) onEvent,
  ) {
    subscribeRemoves += 1;
    final list = _callbackSubscribers[topic];
    if (list == null) {
      return;
    }
    list.remove(onEvent);
    if (list.isEmpty) {
      _callbackSubscribers.remove(topic);
    }
  }

  void addPayloadSubscriber(
    String topic,
    StreamController<wamp_core.LazyEventPayload> controller,
  ) {
    subscribeAdds += 1;
    final list = _payloadSubscribers.putIfAbsent(topic, () => []);
    list.add(controller);
  }

  void removePayloadSubscriber(
    String topic,
    StreamController<wamp_core.LazyEventPayload> controller,
  ) {
    subscribeRemoves += 1;
    final list = _payloadSubscribers[topic];
    if (list == null) {
      return;
    }
    list.remove(controller);
    if (list.isEmpty) {
      _payloadSubscribers.remove(topic);
    }
  }

  void addPayloadCallbackSubscriber(
    String topic,
    void Function(wamp_core.LazyEventPayload event) onEvent,
  ) {
    subscribeAdds += 1;
    final list = _payloadCallbackSubscribers.putIfAbsent(topic, () => []);
    list.add(onEvent);
  }

  void removePayloadCallbackSubscriber(
    String topic,
    void Function(wamp_core.LazyEventPayload event) onEvent,
  ) {
    subscribeRemoves += 1;
    final list = _payloadCallbackSubscribers[topic];
    if (list == null) {
      return;
    }
    list.remove(onEvent);
    if (list.isEmpty) {
      _payloadCallbackSubscribers.remove(topic);
    }
  }

  void publish(
    String topic, {
    List<dynamic>? arguments,
    Map<String, Object?>? argumentsKeywords,
  }) {
    final event = wamp_core.Event(
      1,
      1,
      wamp_core.EventDetails(),
      arguments: arguments,
      argumentsKeywords: dropMetadata ? null : argumentsKeywords,
    );
    final subscribers = _subscribers[topic];
    if (subscribers != null) {
      for (final controller in subscribers) {
        controller.add(event);
      }
    }
    void deliverPayload(
      void Function(wamp_core.LazyEventPayload) callback, {
      bool recordDelivery = true,
    }) {
      void accept(wamp_core.LazyEventPayload payload) {
        if (recordDelivery) deliveredPayloads.add(payload.payload);
        callback(payload);
      }

      // Actual subscriptions receive distinct native message owners.
      final payload = event.toLazyEventPayload(anchor: event);
      final delivery = payloadDelivery;
      if (delivery == null) {
        accept(payload);
      } else {
        delivery(accept, payload);
      }
    }

    final payloadSubscribers = _payloadSubscribers[topic];
    if (payloadSubscribers != null) {
      for (final controller in payloadSubscribers) {
        deliverPayload(controller.add, recordDelivery: false);
      }
    }
    final callbackSubscribers = _callbackSubscribers[topic];
    if (callbackSubscribers != null) {
      for (final callback in callbackSubscribers) {
        callback(event);
      }
    }
    final payloadCallbacks = _payloadCallbackSubscribers[topic];
    if (payloadCallbacks == null) {
      return;
    }
    for (final callback in payloadCallbacks) {
      deliverPayload(callback);
    }
  }

  void recordCall(String procedure) {
    callCounts[procedure] = (callCounts[procedure] ?? 0) + 1;
  }

  void beginCall() {
    _activeCalls += 1;
    if (_activeCalls > maxConcurrentCalls) {
      maxConcurrentCalls = _activeCalls;
    }
  }

  void endCall() {
    _activeCalls -= 1;
  }

  void recordCancel(String mode) {
    cancelCalls += 1;
    lastCancelMode = mode;
  }

  void beginPublish() {
    _activePublishes += 1;
    if (_activePublishes > maxConcurrentPublishes) {
      maxConcurrentPublishes = _activePublishes;
    }
  }

  void endPublish() {
    _activePublishes -= 1;
  }

  void addLazyRegistration(
    String procedure,
    FutureOr<void> Function(wamp_core.LazyInvocationPayload invocation)
    onInvoke, {
    wamp_core.RegisterOptions? options,
  }) {
    lastRegisterOptions = options;
    registerAdds += 1;
    _lazyRegistrations[procedure] = onInvoke;
  }

  void removeLazyRegistration(String procedure) {
    registerRemoves += 1;
    _lazyRegistrations.remove(procedure);
  }

  Future<wamp_core.LazyResultPayload> callLazy(
    String procedure, {
    required wamp_core.LazyMessagePayload payload,
    wamp_core.CallOptions? options,
  }) async {
    lastCallOptions = options;
    lazyCallPayloads.add(payload);
    recordCall(procedure);
    beginCall();
    try {
      if (callDelay > Duration.zero) {
        await Future<void>.delayed(callDelay);
      }
      final factory = lazyResultFactory;
      if (factory != null) {
        return factory(payload);
      }
      final handler = _lazyRegistrations[procedure];
      if (handler == null) {
        final payloadArguments = options?.pptScheme == null
            ? payload.arguments
            : wamp_core.PPTPayload.packPPTPayload(
                payload.arguments,
                payload.argumentsKeywords,
                options!,
              );
        return wamp_core.Result(
          1,
          wamp_core.ResultDetails(
            progress: false,
            pptScheme: options?.pptScheme,
            pptSerializer: options?.pptSerializer,
          ),
          arguments: payloadArguments,
          argumentsKeywords: options?.pptScheme == null
              ? payload.argumentsKeywords
              : null,
        ).toLazyResultPayload();
      }
      final completer = Completer<wamp_core.LazyResultPayload>();
      var responseClosed = false;
      final invocation = wamp_core.LazyInvocationPayload(
        requestId: 1,
        registrationId: 1,
        receiveProgress: false,
        respondWith:
            ({
              wamp_core.LazyMessagePayload? lazyPayload,
              List<dynamic>? arguments,
              Map<String, dynamic>? argumentsKeywords,
              bool isError = false,
              String? errorUri,
              wamp_core.YieldOptions? options,
            }) {
              responseClosed = true;
              if (isError) {
                completer.completeError(
                  StateError(errorUri ?? 'wamp.error.unknown'),
                );
                return;
              }
              final resultPayload =
                  lazyPayload ??
                  wamp_core.LazyMessagePayload.materialized(
                    arguments: arguments,
                    argumentsKeywords: argumentsKeywords,
                  );
              if (options?.pptScheme != null) {
                completer.complete(
                  wamp_core.Result(
                    1,
                    wamp_core.ResultDetails(
                      progress: false,
                      pptScheme: options?.pptScheme,
                      pptSerializer: options?.pptSerializer,
                      pptCipher: options?.pptCipher,
                      pptKeyId: options?.pptKeyId,
                      custom: options?.custom,
                    ),
                    arguments: [
                      wamp_core.PPTPayload.packPPTPayload(
                        resultPayload.arguments,
                        resultPayload.argumentsKeywords,
                        options!,
                      ),
                    ],
                  ).toLazyResultPayload(),
                );
                return;
              }
              final result = wamp_core.Result(
                1,
                wamp_core.ResultDetails(
                  progress: false,
                  pptScheme: options?.pptScheme,
                  pptSerializer: options?.pptSerializer,
                  pptCipher: options?.pptCipher,
                  pptKeyId: options?.pptKeyId,
                  custom: options?.custom,
                ),
              );
              result.retainLazyPayload(resultPayload);
              if (!resultPayload.hasEncodedArguments) {
                result.arguments = resultPayload.arguments;
              }
              if (!resultPayload.hasEncodedArgumentsKeywords) {
                result.argumentsKeywords = resultPayload.argumentsKeywords;
              }
              completer.complete(result.toLazyResultPayload());
            },
        isResponseClosed: () => responseClosed,
        payload: payload,
        pptScheme: options?.pptScheme,
        pptSerializer: options?.pptSerializer,
      );
      await Future.sync(() => handler(invocation));
      return await completer.future;
    } finally {
      endCall();
    }
  }

  Future<void> cancelingCall(
    String procedure, {
    List<dynamic>? arguments,
    Map<String, Object?>? argumentsKeywords,
    required String cancelMode,
    wamp_core.CallOptions? options,
  }) async {
    lastCallOptions = options;
    recordCall(procedure);
    recordCancel(cancelMode);
    beginCall();
    try {
      if (callDelay > Duration.zero) {
        await Future<void>.delayed(callDelay);
      }
    } finally {
      endCall();
    }
  }
}

class _FakeWampSession implements WampSession, WampFileSession {
  _FakeWampSession(
    this._broker, {
    this.useDirectEventHandler = false,
    this.hangPublishLazyPayload = false,
    this.hangSubscribe = false,
    this.hangSubscriptionCancel = false,
    this.hangRegister = false,
    this.hangRegistrationCancel = false,
  });

  final _FakeWampBroker _broker;
  final bool useDirectEventHandler;
  final bool hangPublishLazyPayload;
  final bool hangSubscribe;
  final bool hangSubscriptionCancel;
  final bool hangRegister;
  final bool hangRegistrationCancel;
  final List<WampSubscription> _subscriptions = [];
  final _disconnectCompleter = Completer<void>();
  var isClosed = false;
  var _nextProgressiveRequestId = 1;

  @override
  int get id => 1;

  @override
  Future<dynamic> get onDisconnect => _disconnectCompleter.future;

  @override
  Future<WampRegistration> registerLazyPayloadHandler(
    String procedure,
    FutureOr<void> Function(wamp_core.LazyInvocationPayload invocation)
    onInvoke, {
    wamp_core.RegisterOptions? options,
  }) async {
    if (hangRegister) {
      return Completer<WampRegistration>().future;
    }
    _broker.addLazyRegistration(procedure, onInvoke, options: options);
    return WampRegistration(
      id: 1,
      cancel: () async {
        if (hangRegistrationCancel) {
          return Completer<void>().future;
        }
        _broker.removeLazyRegistration(procedure);
      },
    );
  }

  @override
  Future<void> publish(
    String topic, {
    List<dynamic>? arguments,
    Map<String, Object?>? argumentsKeywords,
    wamp_core.PublishOptions? options,
  }) async {
    _broker.lastPublishOptions = options;
    _broker.beginPublish();
    try {
      if (_broker.publishDelay > Duration.zero) {
        await Future<void>.delayed(_broker.publishDelay);
      }
      _broker.publish(
        topic,
        arguments: arguments,
        argumentsKeywords: argumentsKeywords,
      );
    } finally {
      _broker.endPublish();
    }
  }

  @override
  Future<void> publishLazyPayload(
    String topic, {
    required wamp_core.LazyMessagePayload payload,
    wamp_core.PublishOptions? options,
  }) {
    if (hangPublishLazyPayload) {
      return Completer<void>().future;
    }
    _broker.lazyPublishPayloads.add(payload);
    return publish(
      topic,
      arguments: payload.arguments,
      argumentsKeywords: payload.argumentsKeywords,
      options: options,
    );
  }

  @override
  Future<WampSubscription> subscribe(
    String topic, {
    wamp_core.SubscribeOptions? options,
  }) async {
    if (hangSubscribe) {
      return Completer<WampSubscription>().future;
    }
    _broker.lastSubscribeOptions = options;
    WampSubscription subscription;
    if (useDirectEventHandler) {
      void Function(wamp_core.LazyEventPayload event)? callback;
      subscription = WampSubscription(
        id: 1,
        attachEventHandler: (onEvent) {
          callback = onEvent;
          _broker.addPayloadCallbackSubscriber(topic, onEvent);
        },
        cancel: () async {
          if (hangSubscriptionCancel) {
            return Completer<void>().future;
          }
          final activeCallback = callback;
          if (activeCallback != null) {
            _broker.removePayloadCallbackSubscriber(topic, activeCallback);
            callback = null;
          }
        },
      );
    } else {
      final controller =
          StreamController<wamp_core.LazyEventPayload>.broadcast();
      _broker.addPayloadSubscriber(topic, controller);
      subscription = WampSubscription(
        id: 1,
        eventStreamFactory: () => controller.stream.map((event) {
          _broker.deliveredPayloads.add(event.payload);
          return event;
        }),
        cancel: () async {
          if (hangSubscriptionCancel) {
            return Completer<void>().future;
          }
          _broker.removePayloadSubscriber(topic, controller);
          await controller.close();
        },
      );
    }
    _subscriptions.add(subscription);
    return subscription;
  }

  @override
  Future<WampSubscription> subscribePayload(
    String topic, {
    wamp_core.SubscribeOptions? options,
  }) async {
    if (hangSubscribe) {
      return Completer<WampSubscription>().future;
    }
    _broker.lastSubscribeOptions = options;
    WampSubscription subscription;
    if (useDirectEventHandler) {
      void Function(wamp_core.LazyEventPayload event)? callback;
      subscription = WampSubscription(
        id: 1,
        attachEventHandler: (onEvent) {
          callback = onEvent;
          _broker.addPayloadCallbackSubscriber(topic, onEvent);
        },
        cancel: () async {
          if (hangSubscriptionCancel) {
            return Completer<void>().future;
          }
          final activeCallback = callback;
          if (activeCallback != null) {
            _broker.removePayloadCallbackSubscriber(topic, activeCallback);
            callback = null;
          }
        },
      );
    } else {
      final controller =
          StreamController<wamp_core.LazyEventPayload>.broadcast();
      _broker.addPayloadSubscriber(topic, controller);
      subscription = WampSubscription(
        id: 1,
        eventStreamFactory: () => controller.stream.map((event) {
          _broker.deliveredPayloads.add(event.payload);
          return event;
        }),
        cancel: () async {
          if (hangSubscriptionCancel) {
            return Completer<void>().future;
          }
          _broker.removePayloadSubscriber(topic, controller);
          await controller.close();
        },
      );
    }
    _subscriptions.add(subscription);
    return subscription;
  }

  @override
  Future<WampSubscription> subscribeLazyPayload(
    String topic, {
    wamp_core.SubscribeOptions? options,
  }) {
    return subscribePayload(topic, options: options);
  }

  @override
  Future<Stream<dynamic>> call(
    String procedure, {
    List<dynamic>? arguments,
    Map<String, Object?>? argumentsKeywords,
    wamp_core.CallOptions? options,
  }) async {
    _broker.lastCallOptions = options;
    _broker.recordCall(procedure);
    _broker.beginCall();
    final response = Future<dynamic>.delayed(
      _broker.callDelay,
    ).whenComplete(_broker.endCall);
    return Stream.fromFuture(response);
  }

  @override
  Future<dynamic> callSingle(
    String procedure, {
    List<dynamic>? arguments,
    Map<String, Object?>? argumentsKeywords,
    wamp_core.CallOptions? options,
  }) async {
    _broker.recordCall(procedure);
    _broker.beginCall();
    try {
      if (_broker.callDelay > Duration.zero) {
        await Future<void>.delayed(_broker.callDelay);
      }
      return null;
    } finally {
      _broker.endCall();
    }
  }

  @override
  Future<wamp_core.ResultPayload> callSinglePayload(
    String procedure, {
    List<dynamic>? arguments,
    Map<String, Object?>? argumentsKeywords,
    wamp_core.CallOptions? options,
  }) async {
    if (options?.timeout != null) {
      await Future<void>.delayed(Duration(milliseconds: options!.timeout!));
      throw wamp_core.Error(
        wamp_core.MessageTypes.codeCall,
        1,
        const {},
        wamp_core.Error.timeout,
      );
    }
    _broker.recordCall(procedure);
    _broker.beginCall();
    try {
      if (_broker.callDelay > Duration.zero) {
        await Future<void>.delayed(_broker.callDelay);
      }
      final decodedPayload = options?.pptScheme == null
          ? (
              arguments: arguments == null
                  ? null
                  : List<dynamic>.from(arguments),
              argumentsKeywords: argumentsKeywords == null
                  ? null
                  : Map<String, dynamic>.from(argumentsKeywords),
            )
          : (() {
              final pptOptions = options!;
              final unpacked = wamp_core.PPTPayload.unpackPPTPayload(
                wamp_core.PPTPayload.packPPTPayload(
                  arguments,
                  argumentsKeywords?.cast<String, dynamic>(),
                  pptOptions,
                ),
                pptOptions,
              );
              return (
                arguments: unpacked.arguments,
                argumentsKeywords: unpacked.argumentsKeywords,
              );
            })();
      return (
        callRequestId: 1,
        progress: false,
        pptScheme: options?.pptScheme,
        pptSerializer: options?.pptSerializer,
        pptCipher: null,
        pptKeyId: null,
        customDetails: null,
        arguments: decodedPayload.arguments,
        argumentsKeywords: decodedPayload.argumentsKeywords,
      );
    } finally {
      _broker.endCall();
    }
  }

  @override
  Future<wamp_core.LazyResultPayload> callSingleLazyPayload(
    String procedure, {
    List<dynamic>? arguments,
    Map<String, Object?>? argumentsKeywords,
    wamp_core.CallOptions? options,
  }) async {
    _broker.lastCallOptions = options;
    _broker.recordCall(procedure);
    _broker.beginCall();
    try {
      if (_broker.callDelay > Duration.zero) {
        await Future<void>.delayed(_broker.callDelay);
      }
      final payloadArguments = options?.pptScheme == null
          ? (arguments == null ? null : List<dynamic>.from(arguments))
          : wamp_core.PPTPayload.packPPTPayload(
              arguments,
              argumentsKeywords?.cast<String, dynamic>(),
              options!,
            );
      return wamp_core.Result(
        1,
        wamp_core.ResultDetails(
          progress: false,
          pptScheme: options?.pptScheme,
          pptSerializer: options?.pptSerializer,
        ),
        arguments: payloadArguments,
        argumentsKeywords: options?.pptScheme == null
            ? argumentsKeywords == null
                  ? null
                  : Map<String, dynamic>.from(argumentsKeywords)
            : null,
      ).toLazyResultPayload();
    } finally {
      _broker.endCall();
    }
  }

  @override
  Future<wamp_core.LazyResultPayload> callSingleWithLazyPayload(
    String procedure, {
    required wamp_core.LazyMessagePayload payload,
    wamp_core.CallOptions? options,
  }) {
    return _broker.callLazy(procedure, payload: payload, options: options);
  }

  @override
  WampProgressiveCall startProgressiveCall(
    String procedure, {
    List<dynamic>? arguments,
    Map<String, Object?>? argumentsKeywords,
    wamp_core.CallOptions? options,
  }) {
    final requestId = _nextProgressiveRequestId++;
    final controller = StreamController<wamp_core.Result>();
    var responseClosed = false;
    _broker.recordCall(procedure);

    void dispatch(List<dynamic>? chunkArguments, bool progress) {
      final handler = _broker._lazyRegistrations[procedure];
      if (handler == null) {
        controller.addError(StateError('No progressive callee for $procedure'));
        return;
      }
      final invocation = wamp_core.LazyInvocationPayload(
        requestId: requestId,
        registrationId: 1,
        progress: progress,
        receiveProgress: false,
        payload: wamp_core.LazyMessagePayload.materialized(
          arguments: chunkArguments,
        ),
        isResponseClosed: () => responseClosed,
        respondWith:
            ({
              wamp_core.LazyMessagePayload? lazyPayload,
              List<dynamic>? arguments,
              Map<String, dynamic>? argumentsKeywords,
              bool isError = false,
              String? errorUri,
              wamp_core.YieldOptions? options,
            }) {
              responseClosed = true;
              if (isError) {
                controller.addError(StateError(errorUri ?? 'unknown'));
              } else {
                controller.add(
                  wamp_core.Result(
                    requestId,
                    wamp_core.ResultDetails(progress: false),
                    arguments: lazyPayload?.arguments ?? arguments,
                    argumentsKeywords:
                        lazyPayload?.argumentsKeywords ?? argumentsKeywords,
                  ),
                );
              }
              unawaited(controller.close());
            },
      );
      Future.sync(() => handler(invocation)).catchError(controller.addError);
    }

    dispatch(arguments, true);
    return WampProgressiveCall(
      results: controller.stream,
      sendChunk: ({arguments}) => dispatch(arguments, true),
      finish: ({arguments}) => dispatch(arguments, false),
    );
  }

  @override
  Future<void> cancelingCall(
    String procedure, {
    List<dynamic>? arguments,
    Map<String, Object?>? argumentsKeywords,
    required String cancelMode,
    wamp_core.CallOptions? options,
  }) {
    return _broker.cancelingCall(
      procedure,
      arguments: arguments,
      argumentsKeywords: argumentsKeywords,
      cancelMode: cancelMode,
      options: options,
    );
  }

  @override
  Future<WampRegistration> registerFileReceiver(
    String procedure, {
    required int maxConcurrentTransfers,
    required int maxChunkSize,
    required Duration idleTimeout,
  }) async {
    _broker.fileReceiverIdleTimeout = idleTimeout;
    _broker.fileReceiverMaxChunkSize = maxChunkSize;
    return WampRegistration(cancel: () async {});
  }

  @override
  Future<void> sendFile(
    String procedure,
    wamp_client.WampFileSource source, {
    required int chunkSize,
    required Duration timeout,
    wamp_core.CallOptions? options,
  }) async {}

  @override
  Future<void> close() async {
    isClosed = true;
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    if (!_disconnectCompleter.isCompleted) {
      _disconnectCompleter.complete();
    }
  }
}

class _HangingRpcSession implements WampSession {
  final _disconnectCompleter = Completer<void>();

  @override
  int get id => 1;

  @override
  Future<dynamic> get onDisconnect => _disconnectCompleter.future;

  @override
  Future<WampRegistration> registerLazyPayloadHandler(
    String procedure,
    FutureOr<void> Function(wamp_core.LazyInvocationPayload invocation)
    onInvoke, {
    wamp_core.RegisterOptions? options,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> close() async {
    if (!_disconnectCompleter.isCompleted) {
      _disconnectCompleter.complete();
    }
  }

  @override
  Future<void> publish(
    String topic, {
    List<dynamic>? arguments,
    Map<String, Object?>? argumentsKeywords,
    wamp_core.PublishOptions? options,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> publishLazyPayload(
    String topic, {
    required wamp_core.LazyMessagePayload payload,
    wamp_core.PublishOptions? options,
  }) {
    return Completer<void>().future;
  }

  @override
  Future<Stream<dynamic>> call(
    String procedure, {
    List<dynamic>? arguments,
    Map<String, Object?>? argumentsKeywords,
    wamp_core.CallOptions? options,
  }) async {
    // Never emits or completes to simulate a stuck RPC.
    final controller = StreamController<dynamic>();
    return controller.stream;
  }

  @override
  Future<dynamic> callSingle(
    String procedure, {
    List<dynamic>? arguments,
    Map<String, Object?>? argumentsKeywords,
    wamp_core.CallOptions? options,
  }) {
    return Completer<dynamic>().future;
  }

  @override
  Future<wamp_core.ResultPayload> callSinglePayload(
    String procedure, {
    List<dynamic>? arguments,
    Map<String, Object?>? argumentsKeywords,
    wamp_core.CallOptions? options,
  }) {
    return Completer<wamp_core.ResultPayload>().future;
  }

  @override
  Future<wamp_core.LazyResultPayload> callSingleLazyPayload(
    String procedure, {
    List<dynamic>? arguments,
    Map<String, Object?>? argumentsKeywords,
    wamp_core.CallOptions? options,
  }) {
    return Completer<wamp_core.LazyResultPayload>().future;
  }

  @override
  Future<wamp_core.LazyResultPayload> callSingleWithLazyPayload(
    String procedure, {
    required wamp_core.LazyMessagePayload payload,
    wamp_core.CallOptions? options,
  }) {
    return Completer<wamp_core.LazyResultPayload>().future;
  }

  @override
  WampProgressiveCall startProgressiveCall(
    String procedure, {
    List<dynamic>? arguments,
    Map<String, Object?>? argumentsKeywords,
    wamp_core.CallOptions? options,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> cancelingCall(
    String procedure, {
    List<dynamic>? arguments,
    Map<String, Object?>? argumentsKeywords,
    required String cancelMode,
    wamp_core.CallOptions? options,
  }) {
    return Completer<void>().future;
  }

  @override
  Future<WampSubscription> subscribe(
    String topic, {
    wamp_core.SubscribeOptions? options,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<WampSubscription> subscribePayload(
    String topic, {
    wamp_core.SubscribeOptions? options,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<WampSubscription> subscribeLazyPayload(
    String topic, {
    wamp_core.SubscribeOptions? options,
  }) {
    throw UnimplementedError();
  }
}

class _CancelCleanupSession implements WampSession {
  _CancelCleanupSession({
    this.hangRegistrationCancel = false,
    this.hangCancelCall = false,
  });

  final bool hangRegistrationCancel;
  final bool hangCancelCall;
  final _disconnectCompleter = Completer<void>();
  int registrationCancelCalls = 0;
  bool closed = false;

  @override
  int get id => 1;

  @override
  Future<dynamic> get onDisconnect => _disconnectCompleter.future;

  @override
  Future<WampRegistration> registerLazyPayloadHandler(
    String procedure,
    FutureOr<void> Function(wamp_core.LazyInvocationPayload invocation)
    onInvoke, {
    wamp_core.RegisterOptions? options,
  }) async {
    return WampRegistration(
      cancel: () async {
        registrationCancelCalls += 1;
        if (hangRegistrationCancel) {
          return Completer<void>().future;
        }
      },
    );
  }

  @override
  Future<void> cancelingCall(
    String procedure, {
    List<dynamic>? arguments,
    Map<String, Object?>? argumentsKeywords,
    required String cancelMode,
    wamp_core.CallOptions? options,
  }) {
    if (hangCancelCall) {
      return Completer<void>().future;
    }
    return Future<void>.value();
  }

  @override
  Future<void> close() async {
    closed = true;
    if (!_disconnectCompleter.isCompleted) {
      _disconnectCompleter.complete();
    }
  }

  @override
  Future<Stream<dynamic>> call(
    String procedure, {
    List<dynamic>? arguments,
    Map<String, Object?>? argumentsKeywords,
    wamp_core.CallOptions? options,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<dynamic> callSingle(
    String procedure, {
    List<dynamic>? arguments,
    Map<String, Object?>? argumentsKeywords,
    wamp_core.CallOptions? options,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<wamp_core.ResultPayload> callSinglePayload(
    String procedure, {
    List<dynamic>? arguments,
    Map<String, Object?>? argumentsKeywords,
    wamp_core.CallOptions? options,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<wamp_core.LazyResultPayload> callSingleLazyPayload(
    String procedure, {
    List<dynamic>? arguments,
    Map<String, Object?>? argumentsKeywords,
    wamp_core.CallOptions? options,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<wamp_core.LazyResultPayload> callSingleWithLazyPayload(
    String procedure, {
    required wamp_core.LazyMessagePayload payload,
    wamp_core.CallOptions? options,
  }) {
    throw UnimplementedError();
  }

  @override
  WampProgressiveCall startProgressiveCall(
    String procedure, {
    List<dynamic>? arguments,
    Map<String, Object?>? argumentsKeywords,
    wamp_core.CallOptions? options,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> publish(
    String topic, {
    List<dynamic>? arguments,
    Map<String, Object?>? argumentsKeywords,
    wamp_core.PublishOptions? options,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> publishLazyPayload(
    String topic, {
    required wamp_core.LazyMessagePayload payload,
    wamp_core.PublishOptions? options,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<WampSubscription> subscribe(
    String topic, {
    wamp_core.SubscribeOptions? options,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<WampSubscription> subscribePayload(
    String topic, {
    wamp_core.SubscribeOptions? options,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<WampSubscription> subscribeLazyPayload(
    String topic, {
    wamp_core.SubscribeOptions? options,
  }) {
    throw UnimplementedError();
  }
}
