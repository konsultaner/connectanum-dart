import 'dart:typed_data';

import 'package:cbor/cbor.dart';
import 'package:connectanum_core/cbor_serializer.dart' as cbor_serializer;
import 'package:typed_data/typed_buffers.dart';

/// Decodes owned CBOR values, copying flat binary arguments only once.
Object? decodeOwnedCborValue(
  Uint8List bytes, {
  Uint8List Function(Uint8List bytes)? copyBinary,
}) {
  return cbor_serializer.tryDecodeFlatBinaryArguments(
        bytes,
        copyBinary: copyBinary ?? Uint8List.fromList,
      ) ??
      materializeOwnedCborValue(cbor.decode(bytes));
}

/// Materializes a freshly decoded CBOR tree whose byte buffers are exclusively
/// owned by the caller. The caller must not reuse the CBOR tree afterwards.
Object? materializeOwnedCborValue(Object? value) {
  if (value is CborBytes) {
    final bytes = value.bytes;
    if (bytes is Uint8Buffer) {
      // cbor's decoder accumulates each byte string in a fresh Uint8Buffer.
      // Keep that owned storage alive without allocating another payload copy.
      // Its backing capacity may exceed the used byte-string length.
      return Uint8List.view(
        bytes.buffer,
        bytes.offsetInBytes,
        bytes.lengthInBytes,
      );
    }
    return Uint8List.fromList(bytes);
  }
  if (value is CborList) {
    return value.map(materializeOwnedCborValue).toList(growable: false);
  }
  if (value is CborMap) {
    final entries = <MapEntry<Object?, Object?>>[];
    value.forEach((key, nestedValue) {
      entries.add(
        MapEntry<Object?, Object?>(
          materializeOwnedCborValue(key),
          materializeOwnedCborValue(nestedValue),
        ),
      );
    });
    final allStringKeys = entries.every((entry) => entry.key is String);
    if (allStringKeys) {
      return Map<String, Object?>.fromEntries(
        entries.map((entry) => MapEntry(entry.key as String, entry.value)),
      );
    }
    return Map<Object?, Object?>.fromEntries(entries);
  }
  if (value is CborValue) {
    return value.toObject();
  }
  return value;
}
