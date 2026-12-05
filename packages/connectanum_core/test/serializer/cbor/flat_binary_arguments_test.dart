import 'dart:typed_data';

import 'package:cbor/cbor.dart';
import 'package:connectanum_core/src/serializer/cbor/serializer.dart';
import 'package:test/test.dart';

void main() {
  for (final length in [0, 23, 24, 255, 256, 16383, 16384, 65535, 65536]) {
    for (final indefinite in [false, true]) {
      test(
        'owns offset binary input, length=$length indefinite=$indefinite',
        () {
          final payload = Uint8List.fromList(
            List.generate(length, (i) => i % 251),
          );
          final encoded = cbor.encode(CborValue(['topic/ü', payload]));
          final wire = Uint8List.fromList([
            0,
            0,
            if (indefinite) 0x9f else encoded.first,
            ...encoded.skip(1),
            if (indefinite) 0xff,
            0,
          ]);
          final input = Uint8List.sublistView(wire, 2, wire.length - 1);
          var copies = 0;
          final decoded = tryDecodeFlatBinaryArguments(
            input,
            copyBinary: (view) {
              copies++;
              expect(view, payload);
              return Uint8List.fromList(view);
            },
          )!;
          expect(copies, 1);
          expect(decoded, ['topic/ü', payload]);
          final result = decoded.last as Uint8List;
          input.fillRange(0, input.length, 0);
          expect(result, payload);
          if (length != 0) {
            result[0] = 252;
            expect(payload.first, 0);
            expect(input.every((byte) => byte == 0), isTrue);
          }
        },
      );
    }
  }

  test('preserves long argument arrays and each independent binary', () {
    final expected = <dynamic>[
      Uint8List.fromList([1, 2]),
      ...List.generate(25, (i) => i),
      null,
      Uint8List.fromList([3, 4]),
    ];
    var copies = 0;
    final result = tryDecodeFlatBinaryArguments(
      Uint8List.fromList(cbor.encode(CborValue(expected))),
      copyBinary: (bytes) {
        copies++;
        return Uint8List.fromList(bytes);
      },
    )!;
    expect(result, expected);
    expect(copies, 2);
    (result.first as Uint8List)[0] = 9;
    expect(expected.first, [1, 2]);
    expect(result.last, [3, 4]);
  });

  test('accepts valid definite byte-string length encodings', () {
    for (final header in <List<int>>[
      [0x41],
      [0x58, 1],
      [0x59, 0, 1],
      [0x5a, 0, 0, 0, 1],
      [0x5b, 0, 0, 0, 0, 0, 0, 0, 1],
    ]) {
      final wire = Uint8List.fromList([0x81, ...header, 7]);
      expect(
        tryDecodeFlatBinaryArguments(
          wire,
          copyBinary: Uint8List.fromList,
        ),
        [
          [7],
        ],
      );
      expect((cbor.decode(wire) as CborList).single.toObject(), [7]);
    }
  });

  final scalarFragments = <List<int>>[
    [0x00],
    [0x20],
    [0x18, 0xff],
    [0x39, 0xff, 0xff],
    [0x1b, ...List.filled(8, 0xff)],
    [0x3b, ...List.filled(8, 0xff)],
    [0xf4],
    [0xf5],
    [0xf6],
    [0xf7],
    [0xf0],
    [0xf8, 0x20],
    [0xf9, 0x3e, 0x00],
    [0xf9, 0x80, 0x00],
    [0xf9, 0x7e, 0x00],
    [0xfa, 0x3f, 0xc0, 0, 0],
    [0xfb, 0x3f, 0xf8, 0, 0, 0, 0, 0, 0],
    [0x63, 0xe2, 0x82, 0xac],
  ];
  for (var index = 0; index < scalarFragments.length; index++) {
    test('matches whole-decoder scalar semantics $index', () {
      final wire = Uint8List.fromList([
        0x82,
        ...scalarFragments[index],
        0x41,
        7,
      ]);
      final expected = (cbor.decode(wire) as CborList).first.toObject();
      final result = tryDecodeFlatBinaryArguments(
        wire,
        copyBinary: Uint8List.fromList,
      )!;
      expect(result.last, [7]);
      if (expected is double && expected.isNaN) {
        expect((result.first as double).isNaN, isTrue);
      } else {
        expect(result.first, expected);
        if (expected is double && expected == 0) {
          expect(1 / (result.first as double), 1 / expected);
        }
      }
    });
  }

  test('unsupported or malformed documents never allocate binary copies', () {
    final cases = <List<int>>[
      [], [0x80], [0x81, 1], [0x41, 7],
      [0x82, 0x41, 7, 0x80], // nested array after a binary
      [0x82, 0x41, 7, 0xa0], // nested map
      [0x82, 0x41, 7, 0xc0, 0x61, 0x78], // tagged value
      [0x82, 0x41, 7, 0x5f, 0x41, 8, 0xff], // indefinite bytes
      [0x9f, 0x41, 7, 0x7f, 0x61, 0x78, 0xff, 0xff],
      [0x81, 0x5b, ...List.filled(8, 0xff)], // overflowing length
      [0x81, 0x59, 0], // incomplete length
      [0x81, 0x42, 7], // incomplete binary
      [0x82, 0x41, 7], // missing second argument
      [0x81, 0x41, 7, 0], // trailing data
      [0x9f, 0x41, 7], // missing break
      [0x82, 0x41, 7, 0x1c], // reserved integer
      [0x82, 0x41, 7, 0xff], // break outside indefinite array
    ];
    for (final bytes in cases) {
      expect(
        tryDecodeFlatBinaryArguments(
          Uint8List.fromList(bytes),
          copyBinary: (_) => fail('Unexpected binary allocation for $bytes'),
        ),
        isNull,
        reason: '$bytes',
      );
    }
  });

  test('invalid text fails before allocating a preceding binary', () {
    final input = Uint8List.fromList([0x82, 0x41, 7, 0x61, 0xff]);
    expect(() => cbor.decode(input), throwsFormatException);
    var copies = 0;
    expect(
      () => tryDecodeFlatBinaryArguments(
        input,
        copyBinary: (bytes) {
          copies++;
          return Uint8List.fromList(bytes);
        },
      ),
      throwsFormatException,
    );
    expect(copies, 0);
  });

  test('rejects a copy callback with a different byte length', () {
    expect(
      () => tryDecodeFlatBinaryArguments(
        Uint8List.fromList([0x81, 0x41, 7]),
        copyBinary: (_) => Uint8List(0),
      ),
      throwsArgumentError,
    );
  });
}
