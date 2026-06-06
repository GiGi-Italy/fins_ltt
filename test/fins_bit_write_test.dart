import 'package:test/test.dart';

import 'package:fins_ltt/src/core/fins_frame.dart';
import 'package:fins_ltt/src/core/memory_area.dart';

void main() {
  group('FINS bit write frame', () {
    const addr = FinsAddresses(
      network: 0,
      pcNode: 191,
      plcNode: 5,
      pcUnit: 0,
      plcUnit: 0,
    );

    test('builds HR bit write frame', () {
      final frame = FinsFrame.buildMemoryAreaWriteBits(
        addr: addr,
        area: FinsMemoryArea.hrBit,
        startAddress: 10,
        bitOffset: 0,
        values: [true],
        sid: 0,
      );

      expect(frame[10], 0x01);
      expect(frame[11], 0x02); // write command

      expect(frame[12], 0x32);

      expect(frame[18], 0x01); // bit true
    });
  });
}
