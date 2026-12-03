@TestOn('vm && (linux || mac-os)')
library;

import 'dart:collection';
import 'dart:ffi' as ffi;
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:connectanum_router/src/native/runtime.dart';
import 'package:test/test.dart';

import '../support/native_lib.dart';

final class _FailDuringFill extends ListBase<Uint8List> {
  _FailDuringFill(this.failure);

  final Object failure;
  int reads = 0;

  @override
  int get length => 1;

  @override
  set length(int value) => throw UnsupportedError('Fixed fragment inventory');

  @override
  Uint8List operator [](int index) {
    RangeError.checkValidIndex(index, this);
    if (++reads == 1) return Uint8List.fromList([17, 29, 43]);
    throw failure;
  }

  @override
  void operator []=(int index, Uint8List value) =>
      throw UnsupportedError('Fixed fragment inventory');
}

void main() {
  late NativeTransportRuntime runtime;
  late void Function(int, int) reset;
  late int Function(int) stat;

  setUpAll(() async {
    final actualLibrary = resolveOrBuildNativeLib();
    expect(actualLibrary, isNotNull);
    final runtimeSource = await Isolate.resolvePackageUri(
      Uri.parse('package:connectanum_router/src/native/runtime.dart'),
    );
    final source = runtimeSource!.resolve(
      '../../../test/fixtures/owned_send_failure.c',
    );
    final directory = Directory.systemTemp.createTempSync(
      'owned-send-failure-',
    );
    addTearDown(() => directory.deleteSync(recursive: true));
    final output =
        '${directory.path}/libfailure.${Platform.isMacOS ? 'dylib' : 'so'}';
    final libraryPath = File(actualLibrary!).absolute.path;
    final compiled = await Process.run('cc', [
      if (Platform.isMacOS) '-dynamiclib' else ...['-shared', '-fPIC'],
      source.toFilePath(),
      libraryPath,
      '-Wl,-rpath,${File(libraryPath).parent.path}',
      '-o',
      output,
    ]);
    expect(
      compiled.exitCode,
      0,
      reason: '${compiled.stdout}\n${compiled.stderr}',
    );
    final library = ffi.DynamicLibrary.open(output);
    reset = library
        .lookupFunction<
          ffi.Void Function(ffi.Uint32, ffi.Int32),
          void Function(int, int)
        >('fixture_reset');
    stat = library
        .lookupFunction<ffi.Uint64 Function(ffi.Uint32), int Function(int)>(
          'fixture_stat',
        );
    runtime = NativeTransportRuntime(libraryPath: output);
    addTearDown(runtime.dispose);
  });

  setUp(() => reset(0, NativeTransportErrorCode.io));

  tearDown(() {
    expect(stat(4), 0, reason: 'Every allocated buffer must be consumed');
    expect(stat(5), 0, reason: 'Ownership pointer and length must stay intact');
  });

  int copied() =>
      runtime.transportCopyMetricsSnapshot().dartToNativeCopiedBytesTotal;

  test('allocation failure preserves the error and transfers no ownership', () {
    reset(1, NativeTransportErrorCode.io);
    final before = copied();
    expect(
      () => runtime.sendMessage(71, Uint8List.fromList([17, 29, 43])),
      throwsA(
        isA<NativeTransportException>()
            .having((error) => error.code, 'code', NativeTransportErrorCode.io)
            .having(
              (error) => error.message,
              'message',
              'Failed to allocate native outbound message buffer',
            ),
      ),
    );
    expect(stat(0), 1);
    expect(stat(1), 0);
    expect(stat(2), 0);
    expect(stat(3), 0);
    expect(copied(), before);
  });

  test(
    'fill failure frees exactly once and preserves the original exception',
    () {
      final failure = StateError(
        'fragment read failed after length validation',
      );
      final fragments = _FailDuringFill(failure);
      final before = copied();
      expect(
        () => runtime.sendMessageFragments(73, fragments),
        throwsA(same(failure)),
      );
      expect(fragments.reads, 2);
      expect(stat(0), 1);
      expect(stat(1), 1);
      expect(stat(9), 3);
      expect(stat(2), 0);
      expect(stat(3), 0);
      expect(copied(), before);
      runtime.sendMessage(73, Uint8List.fromList([17, 29, 43]));
      expect(stat(2), 1, reason: 'A later valid send must still work');
      expect(stat(3), 1);
      expect(stat(1), 1);
      expect(copied(), before + 3);
    },
  );

  for (final rejected in [false, true]) {
    test(
      'owned send ${rejected ? 'rejection' : 'success'} consumes exactly once',
      () {
        reset(rejected ? 2 : 0, NativeTransportErrorCode.io);
        final before = copied();
        void send() => runtime.sendMessageFragments(79, [
          Uint8List.fromList([17]),
          Uint8List(0),
          Uint8List.fromList([29, 43]),
        ]);
        if (rejected) {
          expect(
            send,
            throwsA(
              isA<NativeTransportException>().having(
                (error) => error.code,
                'code',
                NativeTransportErrorCode.io,
              ),
            ),
          );
        } else {
          send();
        }
        expect(stat(0), 1);
        expect(stat(1), 0, reason: 'The ABI consumes even a rejected enqueue');
        expect(stat(2), 1);
        expect(stat(3), 1);
        expect(stat(6), 3);
        expect(stat(7), 79);
        expect(
          stat(8),
          89,
          reason: 'All fragment bytes must reach the native send',
        );
        expect(copied(), before + 3);
      },
    );
  }
}
