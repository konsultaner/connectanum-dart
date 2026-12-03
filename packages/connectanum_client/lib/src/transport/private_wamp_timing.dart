import 'dart:convert';
import 'dart:io';

// PRIVATE diagnostic only. Never port this instrumentation to the PR.
class PrivateWampTiming {
  static final _data = <String, List<int>>{};
  static void _record(String key, int bytes, Stopwatch timer) {
    timer.stop();
    final row = _data.putIfAbsent(key, () => [0, 0, 0]);
    row[0]++;
    row[1] += bytes;
    row[2] += timer.elapsedMicroseconds;
  }

  static T measure<T>(String key, int bytes, T Function() operation) {
    final timer = Stopwatch()..start();
    try {
      return operation();
    } finally {
      _record(key, bytes, timer);
    }
  }

  static Future<T> measureAsync<T>(
    String key,
    int bytes,
    Future<T> Function() operation,
  ) async {
    final timer = Stopwatch()..start();
    try {
      return await operation();
    } finally {
      _record(key, bytes, timer);
    }
  }

  static void report(Map<String, Object?> metadata) {
    stderr.writeln(
      'PRIVATE_WAMP_TIMING ${jsonEncode({'metadata': metadata, 'stages': _data})}',
    );
  }
}
