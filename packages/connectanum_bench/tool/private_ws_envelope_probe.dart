import 'dart:convert';
import 'dart:ffi' as ffi;
import 'dart:io';
import 'dart:typed_data';

import 'package:connectanum_core/connectanum_core.dart';
import 'package:connectanum_core/json_serializer.dart' as json;
import 'package:connectanum_client/src/transport/native/runtime.dart';
import 'package:connectanum_client/src/transport/native/canonical_base64_io.dart';

Future<void> main(List<String> args) async {
  final runtime = NativeClientRuntime.instance(libraryPath: args.single);
  final vm = ffi.DynamicLibrary.process();
  print(
    jsonEncode({
      'sdk': Platform.version,
      'system': Platform.operatingSystem,
      'supportsCanonicalByteFrames': runtime.supportsCanonicalByteFrames,
      'symbols': {
        for (final n in [
          'Dart_TypedDataAcquireData',
          'Dart_TypedDataReleaseData',
          'Dart_IsError',
        ])
          n: vm.providesSymbol(n),
      },
    }),
  );
  final bytes = Uint8List(4 * 1024 * 1024);
  final dir = await Directory.systemTemp.createTemp('ws-envelope-probe-');
  try {
    final file = File('${dir.path}/data');
    await file.writeAsBytes(bytes);
    final opened = await file.open();
    late final Uint8List read;
    try {
      read = await opened.read(bytes.length);
    } finally {
      await opened.close();
    }
    for (final entry in {
      'ordinary': bytes,
      'unmodifiable': bytes.asUnmodifiableView(),
      'file-read-buffer': read,
    }.entries) {
      for (final lazy in [false, true]) {
        final serializer = json.Serializer();
        installNativeCanonicalBase64Codecs(
          serializer,
          reserveWebSocketEnvelope: true,
        );
        final message = Call(
          42,
          'bench.file.set',
          options: CallOptions(progress: true),
        );
        if (lazy) {
          final payload = LazyMessagePayload.materialized(
            arguments: [entry.value],
          );
          message.setLazyPayload(encoding: payload.encoding);
          message.arguments = payload.arguments;
          message.argumentsKeywords = payload.argumentsKeywords;
          message.retainLazyPayload(message.toLazyPayload(anchor: payload));
        } else {
          message.arguments = [entry.value];
        }
        final fragments = serializer.serializeFragments(message)!;
        final frame = takeNativeCanonicalBase64Frame(fragments);
        final wire =
            frame?.bytes ??
            Uint8List.fromList(fragments.expand((p) => p).toList());
        final expected = serializer.serializeToString(message);
        if (utf8.decode(wire) != expected) throw StateError('Wire changed');
        print(
          jsonEncode({
            'input': entry.key,
            'type': entry.value.runtimeType.toString(),
            'lazy': lazy,
            'hasLazyArguments': message.hasLazyArguments,
            'hasOwnedEnvelope': frame != null,
            'fragmentLengths': fragments.map((p) => p.length).toList(),
            'joinCopyBytes': frame?.copiedBytes ?? wire.length,
            'wireLength': wire.length,
            'wireMatchesExpected': true,
          }),
        );
      }
    }
  } finally {
    await dir.delete(recursive: true);
  }
}
