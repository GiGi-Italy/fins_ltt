import 'package:test/test.dart';

import 'package:fins_ltt/src/core/fins_frame.dart';
import 'package:fins_ltt/src/core/memory_area.dart';

void main() {
  group('FINS bit read frame', () {
    const addr = FinsAddresses(
      network: 0,
      pcNode: 191,
      plcNode: 5,
      pcUnit: 0,
      plcUnit: 0,
    );

    test('builds HR bit read frame H10.0', () {
      final frame = FinsFrame.buildMemoryAreaRead(
        addr: addr,
        area: FinsMemoryArea.hrBit,
        startAddress: 10,
        bitOffset: 0,
        elementCount: 1,
        sid: 0,
      );

      expect(frame.length, 18);

      expect(frame[10], 0x01); // MRC
      expect(frame[11], 0x01); // SRC

      expect(frame[12], 0x32); // HR bit area

      expect(frame[13], 0x00);
      expect(frame[14], 0x0A); // word 10

      expect(frame[15], 0x00); // bit 0

      expect(frame[16], 0x00);
      expect(frame[17], 0x01); // count
    });

    test('builds HR bit read frame H10.15', () {
      final frame = FinsFrame.buildMemoryAreaRead(
        addr: addr,
        area: FinsMemoryArea.hrBit,
        startAddress: 10,
        bitOffset: 15,
        elementCount: 1,
        sid: 0,
      );

      expect(frame[15], 15);
    });
  });
}
