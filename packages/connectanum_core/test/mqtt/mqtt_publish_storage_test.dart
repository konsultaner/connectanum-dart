import 'dart:typed_data';

import 'package:connectanum_core/mqtt.dart';
import 'package:test/test.dart';

void main() {
  for (final version in MqttVersion.values) {
    for (final length in [0, 1, 16384, 65536]) {
      test('PUBLISH storage preserves wire and ownership $version $length', () {
        final original = List.generate(length, (i) => i % 251);
        final input = Uint8List(length + 6);
        final payload = Uint8List.sublistView(input, 3, 3 + length)
          ..setAll(0, original);
        final expected = MqttPacketCodec.encodePublish(
          version,
          topic: 'sensor/é',
          payload: payload,
          retain: length.isEven,
        );
        late Uint8List storage;
        late Uint8List output;
        var allocations = 0;
        final packet = MqttPacketCodec.encodePublish(
          version,
          topic: 'sensor/é',
          payload: payload,
          retain: length.isEven,
          allocatePacket: (size) {
            allocations++;
            storage = Uint8List(size + 8)..fillRange(0, size + 8, 0xa5);
            return output = Uint8List.sublistView(storage, 4, size + 4);
          },
        );
        expect(allocations, 1);
        expect(packet, same(output));
        expect(packet, expected);
        expect(storage.take(4), everyElement(0xa5));
        expect(storage.skip(packet.length + 4), everyElement(0xa5));
        payload.fillRange(0, payload.length, 0xff);
        final publication = MqttPacketCodec.decodePublish(
          MqttFrameDecoder().add(packet).single,
          version,
        );
        expect(publication.topic, 'sensor/é');
        expect(publication.payload, original);
        expect(publication.retain, length.isEven);
      });
    }
  }

  for (final delta in [-1, 1]) {
    test('rejects packet allocator size mismatch $delta', () {
      expect(
        () => MqttPacketCodec.encodePublish(
          MqttVersion.v5,
          topic: 'a',
          payload: Uint8List(3),
          allocatePacket: (size) => Uint8List(size + delta),
        ),
        throwsStateError,
      );
    });
  }

  test('validates topic and packet limit before calling the allocator', () {
    var allocations = 0;
    Uint8List allocate(int length) {
      allocations++;
      return Uint8List(length);
    }

    for (final (topic, length) in [('#', 1), ('a', 1 << 20)]) {
      expect(
        () => MqttPacketCodec.encodePublish(
          MqttVersion.v5,
          topic: topic,
          payload: Uint8List(length),
          allocatePacket: allocate,
        ),
        throwsA(isA<MqttProtocolException>()),
      );
    }
    expect(allocations, 0);
  });
}
