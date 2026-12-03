import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:connectanum_client/src/transport/native/external_byte_buffer.dart';

bool _forIn(Uint8List bytes, int start, int end) {
  while (start < end && (bytes.offsetInBytes + start) % 8 != 0) {
    if (bytes[start++] > 127) return false;
  }
  if (start == end) return true;
  final words = Uint64List.view(
    bytes.buffer,
    bytes.offsetInBytes + start,
    (end - start) ~/ 8,
  );
  for (final word in words) {
    if (word & 0x8080808080808080 != 0) return false;
  }
  start += words.length * 8;
  while (start < end) {
    if (bytes[start++] > 127) return false;
  }
  return true;
}

bool _indexed(Uint8List bytes, int start, int end) {
  while (start < end && (bytes.offsetInBytes + start) % 8 != 0) {
    if (bytes[start++] > 127) return false;
  }
  if (start == end) return true;
  final words = Uint64List.view(
    bytes.buffer,
    bytes.offsetInBytes + start,
    (end - start) ~/ 8,
  );
  for (var index = 0; index < words.length; index++) {
    if (words[index] & 0x8080808080808080 != 0) return false;
  }
  start += words.length * 8;
  while (start < end) {
    if (bytes[start++] > 127) return false;
  }
  return true;
}

bool _unrolled(Uint8List bytes, int start, int end) {
  while (start < end && (bytes.offsetInBytes + start) % 8 != 0) {
    if (bytes[start++] > 127) return false;
  }
  if (start == end) return true;
  final words = Uint64List.view(
    bytes.buffer,
    bytes.offsetInBytes + start,
    (end - start) ~/ 8,
  );
  var index = 0;
  for (; index + 3 < words.length; index += 4) {
    if ((words[index] |
                words[index + 1] |
                words[index + 2] |
                words[index + 3]) &
            0x8080808080808080 !=
        0) {
      return false;
    }
  }
  for (; index < words.length; index++) {
    if (words[index] & 0x8080808080808080 != 0) return false;
  }
  start += words.length * 8;
  while (start < end) {
    if (bytes[start++] > 127) return false;
  }
  return true;
}

int _runForIn(Uint8List b, int n) {
  var count = 0;
  for (var i = 0; i < n; i++) {
    b[(i * 8192) % b.length] ^= 1;
    if (_forIn(b, 0, b.length)) count++;
  }
  return count;
}

int _runIndexed(Uint8List b, int n) {
  var count = 0;
  for (var i = 0; i < n; i++) {
    b[(i * 8192) % b.length] ^= 1;
    if (_indexed(b, 0, b.length)) count++;
  }
  return count;
}

int _runUnrolled(Uint8List b, int n) {
  var count = 0;
  for (var i = 0; i < n; i++) {
    b[(i * 8192) % b.length] ^= 1;
    if (_unrolled(b, 0, b.length)) count++;
  }
  return count;
}

void main() {
  // Exact production predicate above; keep the same alignment/tail semantics.
  for (var offset = 0; offset < 16; offset++) {
    for (var length = 0; length < 96; length++) {
      final storage = Uint8List(offset + length + 1)
        ..fillRange(0, offset + length + 1, 65);
      final b = Uint8List.sublistView(storage, offset, offset + length);
      for (var bad = -1; bad < length; bad++) {
        if (bad >= 0) b[bad] = 128;
        final expected = bad < 0;
        if (_forIn(b, 0, b.length) != expected ||
            _indexed(b, 0, b.length) != expected ||
            _unrolled(b, 0, b.length) != expected) {
          throw StateError('Mismatch $offset/$length/$bad');
        }
        if (bad >= 0) b[bad] = 65;
      }
    }
  }
  const length = 5592461;
  final storage = allocateNativeExternalBytes(length + 10);
  final bytes = Uint8List.sublistView(storage, 10);
  final runs = <String, int Function(Uint8List, int)>{
    'forIn': _runForIn,
    'indexed': _runIndexed,
    'unrolled': _runUnrolled,
  };
  for (final run in runs.values) {
    bytes.fillRange(0, bytes.length, 65);
    run(bytes, 8);
  }
  for (final name in [
    'forIn',
    'indexed',
    'unrolled',
    'unrolled',
    'indexed',
    'forIn',
  ]) {
    bytes.fillRange(0, bytes.length, 65);
    final timer = Stopwatch()..start();
    final count = runs[name]!(bytes, 64);
    timer.stop();
    if (count != 64) throw StateError('Wrong predicate result');
    print(
      jsonEncode({
        'variant': name,
        'mode': const bool.fromEnvironment('dart.vm.product')
            ? 'product'
            : 'nonproduct',
        'bytesPerScan': bytes.length,
        'scans': 64,
        'elapsedUs': timer.elapsedMicroseconds,
        'maxRss': ProcessInfo.maxRss,
      }),
    );
  }
}
