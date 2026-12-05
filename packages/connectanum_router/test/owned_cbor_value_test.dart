import 'dart:typed_data';

import 'package:cbor/cbor.dart';
import 'package:connectanum_router/src/router/owned_cbor_value.dart';
import 'package:test/test.dart';
import 'package:typed_data/typed_buffers.dart';

void main() {
  test(
    'consumes the owned decoder buffer without another payload allocation',
    () {
      final input = Uint8List.fromList([0x44, 1, 2, 3, 4]);
      final decoded = cbor.decode(input) as CborBytes;
      final owned = decoded.bytes;
      expect(owned, isA<Uint8Buffer>());
      final result = materializeOwnedCborValue(decoded) as Uint8List;
      result[0] = 9;
      expect(owned[0], 9);
      expect(input, [0x44, 1, 2, 3, 4]);
      input[2] = 8;
      expect(result, [9, 2, 3, 4]);
    },
  );

  test('view includes only used bytes after the owned buffer has grown', () {
    final owned = Uint8Buffer()..addAll(List.filled(4096, 7));
    owned.length = 3;
    final result = materializeOwnedCborValue(CborBytes(owned)) as Uint8List;
    expect(result, [7, 7, 7]);
    expect(result.lengthInBytes, 3);
    result[2] = 8;
    expect(owned[2], 8);
    // Replacing the wrapper backing store must not invalidate an exposed view.
    owned.addAll(List.filled(8192, 5));
    expect(result, [7, 7, 8]);
  });

  test('empty decoder byte strings stay mutable and empty', () {
    final result = materializeOwnedCborValue(cbor.decode([0x40])) as Uint8List;
    expect(result, isEmpty);
  });

  test('ordinary and read-only lists use an independent mutable fallback', () {
    for (final source in <List<int>>[
      [1, 2, 3],
      Uint8List.fromList([1, 2, 3]),
      Uint8List.fromList([1, 2, 3]).asUnmodifiableView(),
      List<int>.unmodifiable([1, 2, 3]),
    ]) {
      final result = materializeOwnedCborValue(CborBytes(source)) as Uint8List;
      result[0] = 9;
      expect(result, [9, 2, 3]);
      expect(source, [1, 2, 3]);
    }
  });

  test('nested maps and lists preserve typed keys and mutable byte values', () {
    final encoded = cbor.encode(
      CborValue({
        'bytes': Uint8List.fromList([1, 2]),
        'nested': [
          Uint8List.fromList([3, 4]),
          null,
          true,
          1.5,
        ],
      }),
    );
    final result = materializeOwnedCborValue(cbor.decode(encoded));
    expect(result, isA<Map<String, Object?>>());
    final map = result as Map<String, Object?>;
    (map['bytes'] as Uint8List)[0] = 9;
    expect(map['nested'], [
      [3, 4],
      null,
      true,
      1.5,
    ]);
    expect(materializeOwnedCborValue(cbor.decode(encoded)), {
      'bytes': [1, 2],
      'nested': [
        [3, 4],
        null,
        true,
        1.5,
      ],
    });
    final integerKeys = materializeOwnedCborValue(
      cbor.decode([0xa1, 1, 0x41, 5]),
    );
    expect(integerKeys, isA<Map<Object?, Object?>>());
    expect(integerKeys, {
      1: [5],
    });
  });

  test('nested indefinite byte strings concatenate and remain mutable', () {
    final result =
        materializeOwnedCborValue(
              cbor.decode([
                0x81,
                0xbf,
                0x61,
                0x78,
                0x5f,
                0x42,
                1,
                2,
                0x41,
                3,
                0xff,
                0xff,
              ]),
            )
            as List;
    final bytes = (result.single as Map)['x'] as Uint8List;
    expect(bytes, [1, 2, 3]);
    bytes[1] = 9;
    expect(bytes, [1, 9, 3]);
  });

  test('separately decoded payloads do not share their mutable buffers', () {
    final encoded = [0x43, 1, 2, 3];
    final first = materializeOwnedCborValue(cbor.decode(encoded)) as Uint8List;
    final second = materializeOwnedCborValue(cbor.decode(encoded)) as Uint8List;
    first[0] = 9;
    expect(second, [1, 2, 3]);
  });
  test(
    'flat native arguments use independent writable copies exactly once',
    () {
      final payload = Uint8List.fromList(List.generate(65536, (i) => i % 251));
      final input = Uint8List.fromList(
        cbor.encode(CborValue(['topic', payload])),
      );
      var copies = 0;
      final first =
          decodeOwnedCborValue(
                input,
                copyBinary: (view) {
                  copies++;
                  expect(view, payload);
                  return Uint8List.fromList(view);
                },
              )
              as List;
      final second = decodeOwnedCborValue(input) as List;
      expect(copies, 1);
      input.fillRange(0, input.length, 0);
      expect(first, ['topic', payload]);
      (first.last as Uint8List)[0] = 252;
      expect((second.last as Uint8List).first, 0);
      expect(payload.first, 0);
    },
  );

  test(
    'complex documents keep whole-decoder semantics without binary copies',
    () {
      final documents = <List<int>>[
        [0x82, 0x41, 7, 0x81, 0x41, 8],
        [0x82, 0x41, 7, 0xa1, 0x61, 0x78, 0x41, 8],
        [0x82, 0xd8, 0x1c, 0x81, 0x41, 7, 0xd8, 0x1d, 0],
        [0x82, 0x41, 7, 0xd8, 0x2a, 0x41, 8],
        [0x9f, 0x41, 7, 0x5f, 0x41, 8, 0xff, 0xff],
        [0x82, 0x41, 7, 0x7f, 0x61, 0x78, 0xff],
        [0xa1, 0x61, 0x78, 0x41, 8],
        [0xf6],
      ];
      for (final document in documents) {
        final expected = materializeOwnedCborValue(cbor.decode(document));
        final input = Uint8List.fromList(document);
        final actual = decodeOwnedCborValue(
          input,
          copyBinary: (_) => fail('Unsupported shape must decode as a whole'),
        );
        expect(actual, expected);
        input.fillRange(0, input.length, 0);
        expect(actual, expected);
      }
    },
  );

  test(
    'truncated and invalid fragments preserve the original decoder outcome',
    () {
      for (final document in <List<int>>[
        [0x81, 0x42, 7],
        [0x81, 0x59, 0],
        [0x82, 0x41, 7, 0x61, 0xff],
      ]) {
        Object? originalError;
        Object? expected;
        try {
          expected = materializeOwnedCborValue(cbor.decode(document));
        } catch (error) {
          originalError = error;
        }
        if (originalError == null) {
          expect(decodeOwnedCborValue(Uint8List.fromList(document)), expected);
        } else {
          expect(
            () => decodeOwnedCborValue(Uint8List.fromList(document)),
            throwsA(
              predicate(
                (error) => error.runtimeType == originalError.runtimeType,
              ),
            ),
          );
        }
      }
    },
  );
}
