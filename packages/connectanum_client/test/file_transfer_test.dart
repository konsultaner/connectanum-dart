import 'package:connectanum_client/src/file/owned_file_chunks.dart';
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:connectanum_client/connectanum.dart';
import 'package:connectanum_client/src/transport/native/e2ee_file_segment.dart';
import 'package:crypto/crypto.dart';
import 'package:test/test.dart';

part 'support/file_receiver_failure_cases.dart';
part 'support/file_receiver_admission_cases.dart';
part 'support/file_receiver_chunk_cases.dart';
part 'support/file_transfer_edge_cases.dart';
part 'support/file_source_io_cases.dart';

void main() {
  _fileReceiverFailureCases();
  _fileReceiverAdmissionCases();
  _fileReceiverChunkCases();
  _fileTransferEdgeCases();
  _fileSourceIoCases();
  group('progressive file transfer', () {
    test('setFile sends metadata then bounded binary chunks', () async {
      final transport = _FileTransferTransport();
      final session = await Client(
        realm: 'test.realm',
        transport: transport,
      ).connect().first;
      final bytes = Uint8List.fromList(<int>[0, 1, 2, 3, 4]);

      final result = await session.setFile(
        'files.set',
        WampFileSource.bytes(
          bytes,
          name: 'sample.bin',
          contentType: 'application/octet-stream',
          sha256Digest: sha256.convert(bytes).toString(),
        ),
        chunkSize: 2,
      );

      expect(result.arguments, equals(const <dynamic>['ok']));
      expect(transport.calls, hasLength(4));
      expect(
        transport.calls.map((call) => call.requestId).toSet(),
        hasLength(1),
      );
      expect(transport.calls.first.options?.progress, isTrue);
      expect(
        transport.calls.first.argumentsKeywords,
        equals(<String, dynamic>{
          wampFileMetadataKey: <String, dynamic>{
            'version': 1,
            'name': 'sample.bin',
            'size': 5,
            'chunk_size': 2,
            'content_type': 'application/octet-stream',
            'sha256': sha256.convert(bytes).toString(),
          },
        }),
      );
      expect(
        transport.calls.skip(1).map((call) => call.options?.progress),
        equals(const <bool>[true, true, false]),
      );
      expect(
        transport.calls
            .skip(1)
            .map((call) => (call.arguments?.single as Uint8List).toList()),
        equals(const <List<int>>[
          <int>[0, 1],
          <int>[2, 3],
          <int>[4],
        ]),
      );
    });

    test('setFile coalesces fragmented source blocks to chunkSize', () async {
      final transport = _FileTransferTransport();
      final session = await Client(
        realm: 'test.realm',
        transport: transport,
      ).connect().first;
      final source = WampFileSource(
        name: 'fragmented.bin',
        length: 5,
        openRead: () => Stream<Uint8List>.fromIterable(<Uint8List>[
          Uint8List.fromList(const <int>[0, 1]),
          Uint8List.fromList(const <int>[2, 3, 4]),
        ]),
      );

      await session.setFile('files.set', source, chunkSize: 3);

      expect(
        transport.calls
            .skip(1)
            .map((call) => (call.arguments!.single as Uint8List).toList()),
        equals(const <List<int>>[
          <int>[0, 1, 2],
          <int>[3, 4],
        ]),
      );
      expect(
        transport.calls.skip(1).map((call) => call.options?.progress),
        equals(const <bool>[true, false]),
      );
    });

    test('setFile drains buffered progressive chunks', () async {
      final transport = _DrainableFileTransferTransport();
      final session = await Client(
        realm: 'test.realm',
        transport: transport,
      ).connect().first;

      await session.setFile(
        'files.set',
        WampFileSource.bytes(
          Uint8List.fromList(const <int>[0, 1, 2, 3, 4]),
          name: 'drained.bin',
        ),
        chunkSize: 2,
      );

      expect(transport.drainCount, equals(2));
      expect(
        transport.calls.skip(1).map((call) => call.options?.progress),
        equals(const <bool>[true, true, false]),
      );
    });

    test('setFile waits for each buffered progressive drain', () async {
      final transport = _ControllableDrainFileTransferTransport();
      final session = await Client(
        realm: 'test.realm',
        transport: transport,
      ).connect().first;

      final transfer = session.setFile(
        'files.set',
        WampFileSource.bytes(
          Uint8List.fromList(const <int>[0, 1, 2, 3, 4]),
          name: 'paced.bin',
        ),
        chunkSize: 2,
      );
      var settled = false;
      Object? failure;
      Result? result;
      final observed = transfer.then<void>(
        (value) {
          result = value;
          settled = true;
        },
        onError: (Object error, StackTrace stack) {
          failure = error;
          settled = true;
        },
      );

      await _waitUntil(() => transport.drainCount == 1 || settled);
      expect(failure, isNull);
      expect(
        settled,
        isFalse,
        reason: 'The first drain must hold the transfer',
      );
      expect(transport.drainCount, 1);
      expect(transport.calls, hasLength(2));

      transport.releaseNextDrain();
      await _waitUntil(() => transport.drainCount == 2 || settled);
      expect(failure, isNull);
      expect(
        settled,
        isFalse,
        reason: 'The second drain must hold the transfer',
      );
      expect(transport.drainCount, 2);
      expect(transport.calls, hasLength(3));

      transport.releaseNextDrain();
      await observed;
      expect(failure, isNull);
      expect(result?.arguments, ['ok']);
      expect(transport.calls, hasLength(4));
    });

    test('setFile cancels when draining buffered writes fails', () async {
      final failure = StateError('socket drain failed');
      final transport = _DrainableFileTransferTransport(failure: failure);
      final session = await Client(
        realm: 'test.realm',
        transport: transport,
      ).connect().first;

      await expectLater(
        session.setFile(
          'files.set',
          WampFileSource.bytes(
            Uint8List.fromList(const <int>[0, 1, 2]),
            name: 'drain-failure.bin',
          ),
          chunkSize: 1,
        ),
        throwsA(same(failure)),
      );

      await _waitUntil(() => transport.cancels.isNotEmpty);
      expect(transport.drainCount, equals(1));
      expect(transport.calls, hasLength(2));
      expect(
        transport.cancels.single.options?.mode,
        CancelOptions.modeKillNoWait,
      );
    });

    test(
      'setFile stops and preserves a protocol error received during drain',
      () async {
        final transport = _RemoteErrorDrainFileTransferTransport();
        final session = await Client(
          realm: 'test.realm',
          transport: transport,
        ).connect().first;

        await expectLater(
          session.setFile(
            'files.set',
            WampFileSource.bytes(
              Uint8List.fromList(const <int>[0, 1, 2, 3, 4]),
              name: 'remote-error.bin',
            ),
            chunkSize: 1,
          ),
          throwsA(same(transport.protocolError)),
        );

        expect(transport.drainCount, equals(1));
        expect(transport.calls, hasLength(2));
        expect(transport.cancels, isEmpty);
      },
    );

    test(
      'setFile falls back when native E2EE segments are unavailable',
      () async {
        final transport = _NativeE2eeFileSegmentTransferTransport(
          supportsNativeSegments: false,
        );
        final provider = _NativeFileSegmentE2eeProvider();
        final session = await Client(
          realm: 'test.realm',
          transport: transport,
          e2eeProvider: provider,
        ).connect().first;
        var bufferedOpenCount = 0;
        final source = WampFileSource(
          name: 'encrypted.bin',
          length: 5,
          nativePath: '/tmp/encrypted.bin',
          openRead: () {
            bufferedOpenCount++;
            return Stream<Uint8List>.value(
              Uint8List.fromList(const <int>[1, 2, 3, 4, 5]),
            );
          },
        );

        final result = await session.setFile(
          'files.set',
          source,
          chunkSize: 2,
          options: CallOptions(
            pptScheme: ConnectanumE2eeProfile.scheme,
            pptSerializer: 'cbor',
            pptCipher: ConnectanumE2eeProfile.aes256Gcm,
            pptKeyId: 'test-key',
          ),
        );

        expect(result.arguments, equals(const <dynamic>['ok']));
        expect(bufferedOpenCount, 1);
        expect(transport.openedPath, isNull);
        expect(transport.nativeSegments, isEmpty);
        expect(provider.preparedOptions, isEmpty);
      },
    );

    test(
      'setFile uses source-provided exact chunks without rechunking',
      () async {
        final transport = _FileTransferTransport();
        final session = await Client(
          realm: 'test.realm',
          transport: transport,
        ).connect().first;
        var requestedChunkSize = 0;
        final source = WampFileSource(
          name: 'exact.bin',
          length: 5,
          openRead: () =>
              throw StateError('fallback source must not be opened'),
          openReadChunks: (chunkSize) {
            requestedChunkSize = chunkSize;
            return Stream<Uint8List>.fromIterable(<Uint8List>[
              Uint8List.fromList(const <int>[0, 1, 2]),
              Uint8List.fromList(const <int>[3, 4]),
            ]);
          },
        );

        await session.setFile('files.set', source, chunkSize: 3);

        expect(requestedChunkSize, equals(3));
        expect(
          transport.calls
              .skip(1)
              .map((call) => (call.arguments!.single as Uint8List).toList()),
          equals(const <List<int>>[
            <int>[0, 1, 2],
            <int>[3, 4],
          ]),
        );
      },
    );

    test('setFile requests the production default chunk size', () async {
      final transport = _FileTransferTransport();
      final session = await Client(
        realm: 'test.realm',
        transport: transport,
      ).connect().first;
      var requestedChunkSize = 0;
      final source = WampFileSource(
        name: 'default.bin',
        length: 1,
        openRead: () => throw StateError('fallback source must not be opened'),
        openReadChunks: (chunkSize) {
          requestedChunkSize = chunkSize;
          return Stream<Uint8List>.value(Uint8List(1));
        },
      );

      await session.setFile('files.set', source);

      expect(requestedChunkSize, equals(defaultWampFileChunkSize));
      expect(defaultWampFileChunkSize, equals(4 * 1024 * 1024));
    });

    test('setFile rejects oversized source-provided chunks', () async {
      final transport = _FileTransferTransport();
      final session = await Client(
        realm: 'test.realm',
        transport: transport,
      ).connect().first;
      final source = WampFileSource(
        name: 'oversized.bin',
        length: 4,
        openRead: () => throw StateError('fallback source must not be opened'),
        openReadChunks: (_) => Stream<Uint8List>.value(
          Uint8List.fromList(const <int>[0, 1, 2, 3]),
        ),
      );

      await expectLater(
        session.setFile('files.set', source, chunkSize: 3),
        throwsA(isA<WampFileTransferException>()),
      );
      await _waitUntil(() => transport.cancels.isNotEmpty);
      expect(
        transport.cancels.single.options?.mode,
        CancelOptions.modeKillNoWait,
      );
    });

    test(
      'setFile terminates an empty file with an empty binary chunk',
      () async {
        final transport = _FileTransferTransport();
        final session = await Client(
          realm: 'test.realm',
          transport: transport,
        ).connect().first;

        await session.setFile(
          'files.set',
          WampFileSource.bytes(Uint8List(0), name: 'empty.bin'),
        );

        expect(transport.calls, hasLength(2));
        expect(transport.calls.last.options?.progress, isFalse);
        expect(
          transport.calls.last.arguments,
          equals(<dynamic>[Uint8List(0)]),
        );
      },
    );

    test(
      'setFile uses file-backed segments when the transport supports them',
      () async {
        final transport = _DrainableFileSegmentTransferTransport();
        final session = await Client(
          realm: 'test.realm',
          transport: transport,
        ).connect().first;
        final source = WampFileSource(
          name: 'native.bin',
          length: 5,
          nativePath: '/tmp/native.bin',
          openRead: () =>
              throw StateError('buffered source must not be opened'),
        );

        final result = await session.setFile(
          'files.set',
          source,
          chunkSize: 2,
          timeout: const Duration(milliseconds: 100),
        );

        expect(result.arguments, equals(const <dynamic>['ok']));
        expect(transport.openedPath, equals('/tmp/native.bin'));
        expect(transport.openedLength, equals(5));
        expect(
          transport.segments,
          equals(const <_SentFileSegment>[
            _SentFileSegment(offset: 0, length: 2, progress: true),
            _SentFileSegment(offset: 2, length: 2, progress: true),
            _SentFileSegment(offset: 4, length: 1, progress: false),
          ]),
        );
        expect(transport.source?.closed, isTrue);
        expect(transport.drainCount, equals(2));
      },
    );

    test(
      'setFile stops native segments after a remote error during drain',
      () async {
        final transport = _RemoteErrorDrainFileSegmentTransferTransport();
        final session = await Client(
          realm: 'test.realm',
          transport: transport,
        ).connect().first;
        final source = WampFileSource(
          name: 'native-error.bin',
          length: 5,
          nativePath: '/tmp/native-error.bin',
          openRead: () =>
              throw StateError('buffered source must not be opened'),
        );

        await expectLater(
          session.setFile(
            'files.set',
            source,
            chunkSize: 1,
            timeout: const Duration(milliseconds: 100),
          ),
          throwsA(same(transport.protocolError)),
        );

        expect(transport.drainCount, equals(1));
        expect(
          transport.segments,
          equals(const <_SentFileSegment>[
            _SentFileSegment(offset: 0, length: 1, progress: true),
          ]),
        );
        expect(transport.source?.closed, isTrue);
        expect(transport.cancels, isEmpty);
      },
    );

    test(
      'setFile lets same-session calls interleave native segments',
      () async {
        final transport = _DrainableFileSegmentTransferTransport();
        final session = await Client(
          realm: 'test.realm',
          transport: transport,
        ).connect().first;
        final source = WampFileSource(
          name: 'native-interleave.bin',
          length: 5,
          nativePath: '/tmp/native-interleave.bin',
          openRead: () =>
              throw StateError('buffered source must not be opened'),
        );

        final transfer = session.setFile(
          'files.set',
          source,
          chunkSize: 2,
          timeout: const Duration(milliseconds: 100),
        );
        expect(transport.segments, hasLength(1));

        final controlCompleter = Completer<Result>();
        Timer.run(() {
          try {
            final control = session.callSingle('control.ping');
            final controlCall = transport.calls.last;
            if (controlCall.procedure != 'control.ping') {
              throw StateError('Control call was not sent synchronously.');
            }
            transport._inbound.add(
              Result(
                controlCall.requestId,
                ResultDetails(progress: false),
                arguments: const <dynamic>['pong'],
              ),
            );
            control.then(
              controlCompleter.complete,
              onError: controlCompleter.completeError,
            );
          } catch (error, stackTrace) {
            controlCompleter.completeError(error, stackTrace);
          }
        });

        expect(
          (await controlCompleter.future).arguments,
          equals(const <dynamic>['pong']),
        );
        await transfer;
        final procedures = transport.calls
            .map((call) => call.procedure)
            .toList(growable: false);
        expect(
          procedures.where((procedure) => procedure == 'files.set'),
          hasLength(4),
        );
        expect(procedures.first, equals('files.set'));
        expect(
          procedures.indexOf('control.ping'),
          lessThan(procedures.length - 1),
        );
        expect(procedures.last, equals('files.set'));
      },
    );

    test(
      'setFile uses native E2EE file segments without opening buffered bytes',
      () async {
        final transport = _NativeE2eeFileSegmentTransferTransport();
        final provider = _NativeFileSegmentE2eeProvider();
        final session = await Client(
          realm: 'test.realm',
          transport: transport,
          e2eeProvider: provider,
        ).connect().first;
        final source = WampFileSource(
          name: 'encrypted.bin',
          length: 5,
          nativePath: '/tmp/encrypted.bin',
          openRead: () =>
              throw StateError('buffered source must not be opened'),
        );

        final result = await session.setFile(
          'files.set',
          source,
          chunkSize: 2,
          options: CallOptions(
            pptScheme: ConnectanumE2eeProfile.scheme,
            pptSerializer: 'cbor',
            pptCipher: ConnectanumE2eeProfile.aes256Gcm,
            pptKeyId: 'test-key',
          ),
          timeout: const Duration(milliseconds: 100),
        );

        expect(result.arguments, equals(const <dynamic>['ok']));
        expect(transport.openedPath, equals('/tmp/encrypted.bin'));
        expect(transport.segments, isEmpty);
        expect(
          transport.nativeSegments,
          equals(const <_SentFileSegment>[
            _SentFileSegment(offset: 0, length: 2, progress: true),
            _SentFileSegment(offset: 2, length: 2, progress: true),
            _SentFileSegment(offset: 4, length: 1, progress: false),
          ]),
        );
        expect(
          transport.contexts.map((context) => context.sessionHandle),
          everyElement(17),
        );
        expect(provider.preparedOptions, hasLength(3));
        expect(transport.source?.closed, isTrue);
      },
    );

    test('native E2EE segment lengths cover CBOR header boundaries', () {
      const aesOverheadWithoutFile = 15 + 12 + 16;
      const xsalsaOverheadWithoutFile = 15 + 24 + 16;
      const cases = <int, int>{
        0: 1,
        23: 1,
        24: 2,
        255: 2,
        256: 3,
        65535: 3,
        65536: 5,
      };

      for (final MapEntry(key: fileLength, value: headerLength)
          in cases.entries) {
        expect(
          nativeE2eeFileSegmentCiphertextLength(
            fileLength,
            ConnectanumE2eeProfile.aes256Gcm,
          ),
          fileLength + headerLength + aesOverheadWithoutFile,
        );
        expect(
          nativeE2eeFileSegmentCiphertextLength(
            fileLength,
            ConnectanumE2eeProfile.xsalsa20Poly1305,
          ),
          fileLength + headerLength + xsalsaOverheadWithoutFile,
        );
      }
      expect(
        () => nativeE2eeFileSegmentCiphertextLength(
          -1,
          ConnectanumE2eeProfile.aes256Gcm,
        ),
        throwsArgumentError,
      );
      expect(
        () => nativeE2eeFileSegmentCiphertextLength(0, 'unsupported'),
        throwsArgumentError,
      );
    });

    test('setFile cancels when the source is shorter than declared', () async {
      final transport = _FileTransferTransport();
      final session = await Client(
        realm: 'test.realm',
        transport: transport,
      ).connect().first;
      final source = WampFileSource(
        name: 'short.bin',
        length: 3,
        openRead: () => Stream<Uint8List>.value(
          Uint8List.fromList(const <int>[1, 2]),
        ),
      );

      await expectLater(
        session.setFile('files.set', source),
        throwsA(isA<WampFileTransferException>()),
      );
      await _waitUntil(() => transport.cancels.isNotEmpty);
      expect(
        transport.cancels.single.options?.mode,
        CancelOptions.modeKillNoWait,
      );
    });

    test(
      'receiver applies backpressure and returns a verified receipt',
      () async {
        final transport = _FileTransferTransport();
        final session = await Client(
          realm: 'test.realm',
          transport: transport,
        ).connect().first;
        final sink = _CollectingFileSink();
        final bytes = Uint8List.fromList(const <int>[1, 2, 3]);
        final receiver = await WampFileReceiver.register(
          session,
          'files.set',
          (_) => sink,
        );

        transport.invokeHeader(
          requestId: 77,
          metadata: WampFileMetadata(
            name: 'received.bin',
            size: bytes.length,
            chunkSize: 2,
            sha256Digest: sha256.convert(bytes).toString(),
          ),
        );
        transport.invokeChunk(
          requestId: 77,
          bytes: Uint8List.sublistView(bytes, 0, 2),
          progress: true,
        );
        transport.invokeChunk(
          requestId: 77,
          bytes: Uint8List.sublistView(bytes, 2),
          progress: false,
        );

        await _settleChunkContinuations();
        expect(transport.errors, isEmpty);
        expect(transport.yields, hasLength(1));
        expect(sink.bytes, equals(bytes));
        expect(sink.receipt?.receivedBytes, equals(3));
        expect(
          transport.yields.single.argumentsKeywords?['file'],
          equals(<String, dynamic>{
            'name': 'received.bin',
            'size': 3,
            'sha256': sha256.convert(bytes).toString(),
          }),
        );
        expect(receiver.activeTransfers, equals(0));
        expect(receiver.bufferedBytes, equals(0));
        await receiver.close();
      },
    );

    test(
      'receiver rejects data beyond its global buffered-byte limit',
      () async {
        final transport = _FileTransferTransport();
        final session = await Client(
          realm: 'test.realm',
          transport: transport,
        ).connect().first;
        final sink = _BlockingFileSink();
        final receiver = await WampFileReceiver.register(
          session,
          'files.set',
          (_) => sink,
          maxBufferedBytes: 3,
        );

        transport.invokeHeader(
          requestId: 88,
          metadata: WampFileMetadata(
            name: 'bounded.bin',
            size: 4,
            chunkSize: 2,
          ),
        );
        transport.invokeChunk(
          requestId: 88,
          bytes: Uint8List.fromList(const <int>[1, 2]),
          progress: true,
        );
        transport.invokeChunk(
          requestId: 88,
          bytes: Uint8List.fromList(const <int>[3, 4]),
          progress: false,
        );

        await _settleChunkContinuations();
        expect(transport.errors, hasLength(1));
        expect(
          transport.errors.single.error,
          WampFileReceiver.capacityExceededError,
        );
        expect(sink.aborted, isTrue);
        expect(receiver.bufferedBytes, 0);
        expect(receiver.activeTransfers, equals(0));
        await receiver.close();
      },
    );

    test('receiver releases synchronous sink capacity immediately', () async {
      final transport = _FileTransferTransport();
      final session = await Client(
        realm: 'test.realm',
        transport: transport,
      ).connect().first;
      final sink = _CollectingFileSink();
      final receiver = await WampFileReceiver.register(
        session,
        'files.set',
        (_) => sink,
        maxChunkSize: 2,
        maxBufferedBytes: 2,
      );

      transport.invokeHeader(
        requestId: 89,
        metadata: WampFileMetadata(
          name: 'synchronous.bin',
          size: 4,
          chunkSize: 2,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      transport.invokeChunk(
        requestId: 89,
        bytes: Uint8List.fromList(const <int>[1, 2]),
        progress: true,
      );
      expect(sink.bytes, const <int>[1, 2]);
      expect(receiver.bufferedBytes, 0);
      transport.invokeChunk(
        requestId: 89,
        bytes: Uint8List.fromList(const <int>[3, 4]),
        progress: false,
      );

      await _settleChunkContinuations();
      expect(transport.errors, isEmpty);
      expect(transport.yields, hasLength(1));
      expect(sink.bytes, const <int>[1, 2, 3, 4]);
      expect(receiver.bufferedBytes, 0);
      await receiver.close();
    });

    test('native-backed chunk consumption requires explicit sink opt-in', () {
      expect(_CollectingFileSink(), isNot(isA<WampFileSinkConsumesChunks>()));
      expect(_ImmediateConsumingFileSink(), isA<WampFileSinkConsumesChunks>());
    });

    test('receiver aborts an idle transfer and releases capacity', () async {
      final transport = _FileTransferTransport();
      final session = await Client(
        realm: 'test.realm',
        transport: transport,
      ).connect().first;
      final sink = _CollectingFileSink();
      final receiver = await WampFileReceiver.register(
        session,
        'files.set',
        (_) => sink,
        idleTimeout: const Duration(milliseconds: 20),
      );

      transport.invokeHeader(
        requestId: 99,
        metadata: WampFileMetadata(
          name: 'idle.bin',
          size: 1,
          chunkSize: 1,
        ),
      );

      await _waitUntil(() => transport.errors.isNotEmpty);
      expect(transport.errors.single.error, WampFileReceiver.timeoutError);
      expect(sink.aborted, isTrue);
      expect(receiver.activeTransfers, equals(0));
      await receiver.close();
    });

    test('receiver rejects a mismatched SHA-256 digest', () async {
      final transport = _FileTransferTransport();
      final session = await Client(
        realm: 'test.realm',
        transport: transport,
      ).connect().first;
      final sink = _CollectingFileSink();
      final receiver = await WampFileReceiver.register(
        session,
        'files.set',
        (_) => sink,
      );

      transport.invokeHeader(
        requestId: 100,
        metadata: WampFileMetadata(
          name: 'checksum.bin',
          size: 1,
          chunkSize: 1,
          sha256Digest: '0' * 64,
        ),
      );
      transport.invokeChunk(
        requestId: 100,
        bytes: Uint8List.fromList(const <int>[1]),
        progress: false,
      );

      await _waitUntil(
        () => transport.errors.isNotEmpty || transport.yields.isNotEmpty,
      );
      expect(
        transport.yields,
        isEmpty,
        reason: 'A checksum mismatch cannot succeed',
      );
      expect(transport.errors, hasLength(1));
      expect(
        transport.errors.single.error,
        WampFileReceiver.checksumMismatchError,
      );
      expect(sink.aborted, isTrue);
      await receiver.close();
    });

    test('Dart IO path source reports and streams the file', () async {
      final directory = await Directory.systemTemp.createTemp(
        'connectanum-file-source-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/source.bin');
      await file.writeAsBytes(const <int>[4, 5, 6], flush: true);
      final exactFile = File('${directory.path}/exact.bin');
      await exactFile.writeAsBytes(const <int>[1, 2, 3, 4], flush: true);
      final emptyFile = File('${directory.path}/empty.bin');
      await emptyFile.writeAsBytes(const <int>[], flush: true);

      final source = await wampFileSourceFromPath(file.path);
      final streamed = <int>[];
      await for (final chunk in source.openRead()) {
        streamed.addAll(chunk);
      }
      final exactChunks = await source.openReadChunks!(2)
          .map((chunk) => chunk.toList())
          .toList();
      final exactSource = await wampFileSourceFromPath(exactFile.path);
      final boundaryChunks = await exactSource.openReadChunks!(2)
          .map((chunk) => chunk.toList())
          .toList();
      final emptySource = await wampFileSourceFromPath(emptyFile.path);
      final emptyChunks = await emptySource.openReadChunks!(2).toList();

      expect(source.name, equals('source.bin'));
      expect(source.length, equals(3));
      expect(streamed, equals(const <int>[4, 5, 6]));
      expect(
        exactChunks,
        equals(const <List<int>>[
          <int>[4, 5],
          <int>[6],
        ]),
      );
      expect(
        boundaryChunks,
        equals(const <List<int>>[
          <int>[1, 2],
          <int>[3, 4],
        ]),
      );
      expect(emptyChunks, isEmpty);
    });
  });
}

Future<void> _waitUntil(bool Function() predicate) async {
  final deadline = DateTime.now().add(const Duration(seconds: 2));
  while (!predicate()) {
    if (DateTime.now().isAfter(deadline)) {
      fail('Timed out waiting for asynchronous file-transfer state');
    }
    await Future<void>.delayed(const Duration(milliseconds: 2));
  }
}

class _CollectingFileSink extends WampFileSink {
  final List<int> _bytes = <int>[];
  WampFileReceipt? receipt;
  bool aborted = false;
  int abortCount = 0;

  Uint8List get bytes => Uint8List.fromList(_bytes);

  @override
  void add(Uint8List chunk) {
    _bytes.addAll(chunk);
  }

  @override
  Map<String, dynamic> close(WampFileReceipt receipt) {
    this.receipt = receipt;
    return const <String, dynamic>{'stored': true};
  }

  @override
  void abort(Object error) {
    aborted = true;
    abortCount++;
  }
}

class _ImmediateConsumingFileSink extends _CollectingFileSink
    implements WampFileSinkConsumesChunks {}

class _BlockingFileSink extends WampFileSink {
  final Completer<void> _write = Completer<void>();
  bool aborted = false;

  @override
  Future<void> add(Uint8List chunk) => _write.future;

  @override
  Map<String, dynamic>? close(WampFileReceipt receipt) => null;

  @override
  void abort(Object error) {
    aborted = true;
    if (!_write.isCompleted) {
      _write.complete();
    }
  }
}

class _FileTransferTransport extends AbstractTransport {
  final StreamController<AbstractMessage> _inbound =
      StreamController<AbstractMessage>.broadcast(sync: true);
  final List<Call> calls = <Call>[];
  final List<Cancel> cancels = <Cancel>[];
  final List<Yield> yields = <Yield>[];
  final List<Error> errors = <Error>[];
  int unregisterCount = 0;
  Completer<void>? _disconnect;
  Completer<void>? _connectionLost;
  bool _open = false;

  @override
  Completer<void>? get onDisconnect => _disconnect;

  @override
  Completer<void>? get onConnectionLost => _connectionLost;

  @override
  bool get isOpen => _open;

  @override
  bool get isReady => _open;

  @override
  Future<void> get onReady => Future<void>.value();

  @override
  Future<void> open({Duration? pingInterval}) async {
    _open = true;
    _disconnect = Completer<void>();
    _connectionLost = Completer<void>();
  }

  @override
  Future<void> close({error}) async {
    _open = false;
    if (_disconnect?.isCompleted == false) {
      _disconnect!.complete();
    }
  }

  @override
  Stream<AbstractMessage> receive() => _inbound.stream;

  @override
  void send(AbstractMessage message) {
    if (message is Hello) {
      _inbound.add(Welcome(1, Details.forWelcome()));
      return;
    }
    if (message is Register) {
      _inbound.add(Registered(message.requestId, 20));
      return;
    }
    if (message is Unregister) {
      unregisterCount++;
      _inbound.add(Unregistered(message.requestId));
      return;
    }
    if (message is Call) {
      calls.add(message);
      if (message.options?.progress == false) {
        _inbound.add(
          Result(
            message.requestId,
            ResultDetails(progress: false),
            arguments: const <dynamic>['ok'],
          ),
        );
      }
      return;
    }
    if (message is Cancel) {
      cancels.add(message);
      return;
    }
    if (message is Yield) {
      yields.add(message);
      return;
    }
    if (message is Error) {
      errors.add(message);
    }
  }

  void invokeHeader({
    required int requestId,
    required WampFileMetadata metadata,
  }) {
    expect(
      () => WampFileMetadata.fromJson(metadata.toJson()),
      returnsNormally,
      reason: 'Valid wire metadata must be accepted before waiting for a sink',
    );
    final details = InvocationDetails(1, 'files.set', false)..progress = true;
    _inbound.add(
      Invocation(
        requestId,
        20,
        details,
        argumentsKeywords: <String, dynamic>{
          wampFileMetadataKey: metadata.toJson(),
        },
      ),
    );
  }

  void invokeChunk({
    required int requestId,
    required Uint8List bytes,
    required bool progress,
  }) {
    final details = InvocationDetails(1, 'files.set', false)
      ..progress = progress;
    final invocation = Invocation(
      requestId,
      20,
      details,
      arguments: <dynamic>[bytes],
    );
    _inbound.add(invocation);
  }
}

class _DrainableFileTransferTransport extends _FileTransferTransport
    implements DrainableTransport {
  _DrainableFileTransferTransport({this.failure});

  final Object? failure;
  int drainCount = 0;

  @override
  Future<void> drain() async {
    drainCount++;
    final error = failure;
    if (error != null) {
      throw error;
    }
  }
}

class _ControllableDrainFileTransferTransport extends _FileTransferTransport
    implements DrainableTransport {
  final List<Completer<void>> _drains = <Completer<void>>[];

  int get drainCount => _drains.length;

  @override
  Future<void> drain() {
    final drain = Completer<void>();
    _drains.add(drain);
    return drain.future;
  }

  void releaseNextDrain() {
    _drains.firstWhere((drain) => !drain.isCompleted).complete();
  }

  void failNextDrain(Object error) {
    _drains.firstWhere((drain) => !drain.isCompleted).completeError(error);
  }
}

class _RemoteErrorDrainFileTransferTransport extends _FileTransferTransport
    implements DrainableTransport {
  final Error protocolError = Error(
    MessageTypes.codeCall,
    0,
    const <String, dynamic>{},
    Error.runtimeError,
    arguments: const <dynamic>['receiver rejected the file'],
  );
  int drainCount = 0;

  @override
  Future<void> drain() async {
    drainCount++;
    if (drainCount != 1) {
      return;
    }
    protocolError.requestId = calls.first.requestId;
    _inbound.add(protocolError);
    await Future<void>.delayed(Duration.zero);
  }
}

class _TestTransportFileSource implements TransportFileSource {
  bool closed = false;

  @override
  void close() {
    closed = true;
  }
}

class _SentFileSegment {
  const _SentFileSegment({
    required this.offset,
    required this.length,
    required this.progress,
  });

  final int offset;
  final int length;
  final bool progress;

  @override
  bool operator ==(Object other) =>
      other is _SentFileSegment &&
      other.offset == offset &&
      other.length == length &&
      other.progress == progress;

  @override
  int get hashCode => Object.hash(offset, length, progress);
}

class _FileSegmentTransferTransport extends _FileTransferTransport
    implements FileSegmentTransport {
  final List<_SentFileSegment> segments = <_SentFileSegment>[];
  String? openedPath;
  int? openedLength;
  _TestTransportFileSource? source;

  @override
  bool get supportsFileSegments => true;

  @override
  TransportFileSource openFileSegmentSource(String path, int expectedLength) {
    openedPath = path;
    openedLength = expectedLength;
    return source = _TestTransportFileSource();
  }

  @override
  void sendFileSegment(
    AbstractMessage message, {
    required TransportFileSource source,
    required int offset,
    required int length,
  }) {
    final call = message as Call;
    calls.add(call);
    segments.add(
      _SentFileSegment(
        offset: offset,
        length: length,
        progress: call.options?.progress ?? false,
      ),
    );
    if (call.options?.progress == false) {
      _inbound.add(
        Result(
          call.requestId,
          ResultDetails(progress: false),
          arguments: const <dynamic>['ok'],
        ),
      );
    }
  }
}

class _DrainableFileSegmentTransferTransport
    extends _FileSegmentTransferTransport
    implements DrainableTransport {
  int drainCount = 0;

  @override
  Future<void> drain() async {
    drainCount++;
    await Future<void>.delayed(Duration.zero);
  }
}

class _RemoteErrorDrainFileSegmentTransferTransport
    extends _FileSegmentTransferTransport
    implements DrainableTransport {
  final Error protocolError = Error(
    MessageTypes.codeCall,
    0,
    const <String, dynamic>{},
    Error.runtimeError,
    arguments: const <dynamic>['receiver rejected the file'],
  );
  int drainCount = 0;

  @override
  Future<void> drain() async {
    drainCount++;
    if (drainCount != 1) {
      return;
    }
    protocolError.requestId = calls.first.requestId;
    _inbound.add(protocolError);
    await Future<void>.delayed(Duration.zero);
  }
}

class _NativeE2eeFileSegmentTransferTransport
    extends _FileSegmentTransferTransport
    implements NativeE2eeFileSegmentTransport {
  _NativeE2eeFileSegmentTransferTransport({
    this.supportsNativeSegments = true,
  });

  final bool supportsNativeSegments;
  final List<_SentFileSegment> nativeSegments = <_SentFileSegment>[];
  final List<NativeE2eeFileSegmentContext> contexts =
      <NativeE2eeFileSegmentContext>[];

  @override
  bool get supportsNativeE2eeFileSegments => supportsNativeSegments;

  @override
  void sendNativeE2eeFileSegment(
    AbstractMessage message, {
    required TransportFileSource source,
    required int offset,
    required int length,
    required NativeE2eeFileSegmentContext e2ee,
  }) {
    final call = message as Call;
    calls.add(call);
    nativeSegments.add(
      _SentFileSegment(
        offset: offset,
        length: length,
        progress: call.options?.progress ?? false,
      ),
    );
    contexts.add(e2ee);
    if (call.options?.progress == false) {
      _inbound.add(
        Result(
          call.requestId,
          ResultDetails(progress: false),
          arguments: const <dynamic>['ok'],
        ),
      );
    }
  }
}

class _NativeFileSegmentE2eeProvider
    implements WampE2eeProvider, NativeE2eeFileSegmentProvider {
  final List<PPTOptions> preparedOptions = <PPTOptions>[];

  @override
  bool get supportsNativeE2eeFileSegments => true;

  @override
  List<dynamic> packPayload(
    List<dynamic>? arguments,
    Map<String, dynamic>? argumentsKeywords,
    PPTOptions options, {
    WampE2eeRuntimeContext? runtimeContext,
  }) {
    return <dynamic>[
      Uint8List.fromList(const <int>[1]),
    ];
  }

  @override
  NativeE2eeFileSegmentContext prepareNativeE2eeFileSegment(
    PPTOptions options, {
    WampE2eeRuntimeContext? runtimeContext,
  }) {
    preparedOptions.add(options);
    return const NativeE2eeFileSegmentContext(
      runtimeIdentity: 'test-runtime',
      sessionHandle: 17,
      keyId: 'test-key',
      cipher: ConnectanumE2eeProfile.aes256Gcm,
    );
  }

  @override
  E2EEPayloadView unpackPayload(
    List<dynamic>? arguments,
    PPTOptions options, {
    WampE2eeRuntimeContext? runtimeContext,
  }) {
    throw UnsupportedError('The test transport does not receive E2EE payloads');
  }
}
