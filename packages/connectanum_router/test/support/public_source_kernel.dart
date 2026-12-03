import 'dart:async';
import 'dart:io';

import 'package:frontend_server_client/frontend_server_client.dart';

/// A fresh compilation of one public source entry point, owned by its fixture.
/// Each instance has its own compiler and output; no mutant can reuse a kernel.
class PublicSourceKernel {
  PublicSourceKernel({Directory? directory})
    : _directory =
          directory ??
          Directory.systemTemp.createTempSync('connectanum-public-source-');

  final Directory _directory;
  FrontendServerClient? _compiler;
  Future<File>? _compilation;
  Future<void>? _closing;
  bool _closed = false;
  bool _started = false;

  Future<File> compile({
    required File entryPoint,
    required File packageConfig,
    required Duration timeout,
  }) async {
    if (_closed || _started) {
      throw StateError('A public source kernel can only be compiled once.');
    }
    _started = true;
    try {
      final compilation = _compile(entryPoint, packageConfig);
      _compilation = compilation;
      return await compilation.timeout(timeout);
    } catch (_) {
      await close();
      rethrow;
    }
  }

  Future<File> _compile(File entryPoint, File packageConfig) async {
    final sdk = File(Platform.resolvedExecutable).resolveSymbolicLinksSync();
    final sdkRoot = File(sdk).parent.parent.path;
    final compiler = await FrontendServerClient.start(
      entryPoint.absolute.uri.toString(),
      '${_directory.path}/public.dill',
      '$sdkRoot/lib/_internal/vm_platform_strong.dill',
      packagesJson: packageConfig.absolute.path,
      sdkRoot: sdkRoot,
    );
    if (_closed) {
      await _stopCompiler(compiler);
      await _deleteDirectory();
      throw StateError('Public source compilation was cancelled.');
    }
    _compiler = compiler;
    final result = await compiler.compile();
    if (result.errorCount != 0 || result.dillOutput == null) {
      throw StateError(
        'Public source compilation failed:\n'
        '${result.compilerOutputLines.join('\n')}',
      );
    }
    final exitCode = await compiler.shutdown();
    _compiler = null;
    if (_closed || exitCode != 0) {
      throw StateError('Public source compiler did not finish ($exitCode).');
    }
    final output = File(result.dillOutput!);
    if (!await output.exists()) {
      throw StateError('Public source compiler did not produce its kernel.');
    }
    return output;
  }

  Future<void> close() {
    _closed = true;
    return _closing ??= () async {
      final compiler = _compiler;
      _compiler = null;
      if (compiler != null) await _stopCompiler(compiler);
      // A timeout may happen before Process.start has yielded its handle.
      // The late-start guard also kills that compiler before cleanup returns.
      try {
        await _compilation;
      } catch (_) {
        // The original compile error/timeout is propagated by compile().
      }
      await _deleteDirectory();
    }();
  }

  static Future<void> _stopCompiler(FrontendServerClient compiler) async {
    // Obtain its exit future before killing it, then reap the owned process.
    final stopped = compiler.shutdown();
    compiler.kill(processSignal: ProcessSignal.sigkill);
    try {
      await stopped;
    } catch (_) {
      // Cancellation can close the compiler protocol before its quit reply.
    }
  }

  Future<void> _deleteDirectory() async {
    if (await _directory.exists()) await _directory.delete(recursive: true);
  }
}
