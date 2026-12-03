@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:test/test.dart';

import 'public_source_kernel.dart';
import 'router_example.dart';

void main() {
  late Directory directory;
  late File packages;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('public-kernel-test-');
    packages = File.fromUri((await Isolate.packageConfig)!);
  });
  tearDown(() async {
    if (await directory.exists()) await directory.delete(recursive: true);
  });

  Future<File> compile(PublicSourceKernel kernel, File source) =>
      kernel.compile(
        entryPoint: source,
        packageConfig: packages,
        timeout: const Duration(seconds: 20),
      );

  Future<ProcessResult> run(File kernel) => Process.run(
    Platform.resolvedExecutable,
    ['--disable-dart-dev', '--packages=${packages.path}', kernel.path],
  );

  test(
    'each fixture compiles current source without replacing an older kernel',
    () async {
      final source = File('${directory.path}/main.dart');
      final first = PublicSourceKernel();
      final second = PublicSourceKernel();
      addTearDown(first.close);
      addTearDown(second.close);
      await source.writeAsString("void main() => print('first');");
      final firstKernel = await compile(first, source);
      await source.writeAsString("void main() => print('second');");
      final secondKernel = await compile(second, source);
      expect(firstKernel.path, isNot(secondKernel.path));
      expect((await run(firstKernel)).stdout, 'first\n');
      expect((await run(secondKernel)).stdout, 'second\n');
      await first.close();
      expect(await firstKernel.exists(), isFalse);
      await second.close();
      expect(await secondKernel.exists(), isFalse);
    },
  );

  test(
    'compiler failure closes its output directory and cannot be reused',
    () async {
      final source = await File('${directory.path}/bad.dart').writeAsString(
        'void main( broken;',
      );
      final output = await Directory('${directory.path}/output').create();
      final kernel = PublicSourceKernel(directory: output);
      addTearDown(kernel.close);
      await expectLater(compile(kernel, source), throwsA(isA<StateError>()));
      expect(await output.exists(), isFalse);
      await expectLater(compile(kernel, source), throwsA(isA<StateError>()));
    },
  );

  test(
    'timeout also reaps a compiler that starts after cancellation',
    () async {
      final source = await File('${directory.path}/slow.dart').writeAsString(
        "void main() => print('unused');",
      );
      final output = await Directory('${directory.path}/cancelled').create();
      final kernel = PublicSourceKernel(directory: output);
      addTearDown(kernel.close);
      await expectLater(
        kernel.compile(
          entryPoint: source,
          packageConfig: packages,
          timeout: Duration.zero,
        ),
        throwsA(isA<TimeoutException>()),
      );
      await kernel.close();
      expect(await output.exists(), isFalse);
    },
  );

  test('kernel preserves actual MCP response error source frames', () async {
    final source = await File('${directory.path}/invalid_response.dart')
        .writeAsString(r'''
import 'dart:io';
import 'package:connectanum_client/src/mcp/streamable_http_client.dart';
Future<void> main() async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((request) async {
    await request.drain<void>();
    request.response.headers.contentType = ContentType.json;
    request.response.headers.set('MCP-Protocol-Version', '2025-06-18');
    request.response.headers.set('Mcp-Session-Id', 'kernel-source-test');
    request.response.write('null');
    await request.response.close();
  });
  final client = McpStreamableHttpClient(
    Uri.parse('http://127.0.0.1:${server.port}/mcp'),
  );
  try {
    await client.initialize(protocolVersion: '2025-06-18');
  } finally {
    client.close();
    await server.close(force: true);
  }
}
''');
    final kernel = PublicSourceKernel();
    addTearDown(kernel.close);
    final result = await run(await compile(kernel, source));
    expect(result.exitCode, 255);
    expect(
      RouterExampleSmokeFailure.needsResponseCheck(
        result.exitCode,
        result.stderr as String,
      ),
      isTrue,
      reason: result.stderr as String,
    );
  });
}
