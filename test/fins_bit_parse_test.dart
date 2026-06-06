import 'dart:typed_data';
import 'package:test/test.dart';

import 'package:fins_ltt/src/core/fins_frame.dart';

void main() {
  group('parseMemoryAreaReadBitResponse', () {
    test('parses single true bit', () {
      final resp = Uint8List.fromList([
        // header (10 byte)
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0,

        // command echo
        0x01, 0x01,

        // end code
        0x00, 0x00,

        // data
        0x01
      ]);

      final bits = FinsFrame.parseMemoryAreaReadBitResponse(
        resp,
        bitCount: 1,
      );

      expect(bits.first, true);
    });

    test('parses single false bit', () {
      final resp = Uint8List.fromList(
          [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0x01, 0x01, 0x00, 0x00, 0x00]);

      final bits = FinsFrame.parseMemoryAreaReadBitResponse(
        resp,
        bitCount: 1,
      );

      expect(bits.first, false);
    });
  });
}
