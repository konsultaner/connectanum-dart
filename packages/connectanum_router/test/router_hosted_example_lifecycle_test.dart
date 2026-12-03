@TestOn('vm')
library;

import 'dart:io';

import 'package:test/test.dart';

import 'support/router_example.dart';

void main() {
  test(
    'prebuilt-library router source exits cleanly on SIGINT alone',
    () async {
      final router = await RouterExample.start();
      await router.close(signal: ProcessSignal.sigint);
    },
  );

  test('router example exits cleanly on SIGINT alone', () async {
    final router = await RouterExample.start(useDartRun: true);
    await router.close(signal: ProcessSignal.sigint);
  });
}
