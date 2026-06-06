import 'dart:typed_data';

import 'package:test/test.dart';

import 'package:fins_ltt/src/core/errors.dart';
import 'package:fins_ltt/src/core/fins_frame.dart';
import 'package:fins_ltt/src/core/memory_area.dart';

void main() {
  group('FinsFrame.buildMemoryAreaRead', () {
    test('builds correct DM read frame', () {
      const addr = FinsAddresses(
        network: 0,
        pcNode: 191,
        plcNode: 5,
        pcUnit: 0,
        plcUnit: 0,
      );

      final frame = FinsFrame.buildMemoryAreaRead(
        addr: addr,
        area: FinsMemoryArea.dmWord,
        startAddress: 100,
        elementCount: 10,
        sid: 0,
      );

      expect(frame.length, 18);

      // FINS header
      expect(frame[0], 0x80); // ICF
      expect(frame[1], 0x00); // RSV
      expect(frame[2], 0x02); // GCT
      expect(frame[3], 0x00); // DNA
      expect(frame[4], 0x05); // DA1 = plcNode
      expect(frame[5], 0x00); // DA2 = plcUnit
      expect(frame[6], 0x00); // SNA = network
      expect(frame[7], 0xBF); // SA1 = pcNode = 191
      expect(frame[8], 0x00); // SA2 = pcUnit
      expect(frame[9], 0x00); // SID

      // Command 0101
      expect(frame[10], 0x01);
      expect(frame[11], 0x01);

      // DM area
      expect(frame[12], 0x82);

      // Start address = 100 = 0x0064
      expect(frame[13], 0x00);
      expect(frame[14], 0x64);
      expect(frame[15], 0x00); // bit offset

      // Word count = 10 = 0x000A
      expect(frame[16], 0x00);
      expect(frame[17], 0x0A);
    });

    test('builds correct WR read frame', () {
      const addr = FinsAddresses(
        network: 0,
        pcNode: 191,
        plcNode: 5,
        pcUnit: 0,
        plcUnit: 0,
      );

      final frame = FinsFrame.buildMemoryAreaRead(
        addr: addr,
        area: FinsMemoryArea.wrWord,
        startAddress: 20,
        elementCount: 5,
        sid: 3,
      );

      expect(frame.length, 18);

      // Header base
      expect(frame[0], 0x80);
      expect(frame[1], 0x00);
      expect(frame[2], 0x02);
      expect(frame[3], 0x00);
      expect(frame[4], 0x05);
      expect(frame[5], 0x00);
      expect(frame[6], 0x00);
      expect(frame[7], 0xBF);
      expect(frame[8], 0x00);
      expect(frame[9], 0x03);

      // Command
      expect(frame[10], 0x01);
      expect(frame[11], 0x01);

      // WR area
      expect(frame[12], 0xB1);

      // Start address = 20 = 0x0014
      expect(frame[13], 0x00);
      expect(frame[14], 0x14);
      expect(frame[15], 0x00);

      // Word count = 5
      expect(frame[16], 0x00);
      expect(frame[17], 0x05);
    });

    test('builds correct HR read frame', () {
      const addr = FinsAddresses(
        network: 0,
        pcNode: 191,
        plcNode: 5,
        pcUnit: 0,
        plcUnit: 0,
      );

      final frame = FinsFrame.buildMemoryAreaRead(
        addr: addr,
        area: FinsMemoryArea.hrWord,
        startAddress: 7,
        elementCount: 2,
        sid: 1,
      );

      expect(frame.length, 18);

      // HR area
      expect(frame[12], 0xB2);

      // Start address = 7
      expect(frame[13], 0x00);
      expect(frame[14], 0x07);
      expect(frame[15], 0x00);

      // Word count = 2
      expect(frame[16], 0x00);
      expect(frame[17], 0x02);
    });

    test('throws if startAddress is out of range', () {
      const addr = FinsAddresses(
        network: 0,
        pcNode: 191,
        plcNode: 5,
        pcUnit: 0,
        plcUnit: 0,
      );

      expect(
        () => FinsFrame.buildMemoryAreaRead(
          addr: addr,
          area: FinsMemoryArea.dmWord,
          startAddress: 0x10000,
          elementCount: 10,
        ),
        throwsA(isA<FinsProtocolException>()),
      );
    });

    test('throws if wordCount is out of range', () {
      const addr = FinsAddresses(
        network: 0,
        pcNode: 191,
        plcNode: 5,
        pcUnit: 0,
        plcUnit: 0,
      );

      expect(
        () => FinsFrame.buildMemoryAreaRead(
          addr: addr,
          area: FinsMemoryArea.dmWord,
          startAddress: 100,
          elementCount: 0,
        ),
        throwsA(isA<FinsProtocolException>()),
      );
    });
  });

  group('FinsFrame.parseMemoryAreaReadResponse', () {
    test('extracts data bytes correctly', () {
      final resp = Uint8List.fromList([
        // 10-byte FINS header
        0xC0, 0x00, 0x02,
        0x00, 0xBF, 0x00,
        0x00, 0x05, 0x00,
        0x00,

        // MRC/SRC echo
        0x01, 0x01,

        // End code = 0000
        0x00, 0x00,

        // Data: 3 words
        0x12, 0x34,
        0xAB, 0xCD,
        0x00, 0x01,
      ]);

      final data = FinsFrame.parseMemoryAreaReadResponse(
        resp,
        wordCount: 3,
      );

      expect(
        data,
        Uint8List.fromList([
          0x12,
          0x34,
          0xAB,
          0xCD,
          0x00,
          0x01,
        ]),
      );
    });

    test('throws if response is too short', () {
      final resp = Uint8List.fromList([0x00, 0x01, 0x02]);

      expect(
        () => FinsFrame.parseMemoryAreaReadResponse(
          resp,
          wordCount: 1,
        ),
        throwsA(isA<FinsProtocolException>()),
      );
    });

    test('throws if end code is not zero', () {
      final resp = Uint8List.fromList([
        // 10-byte FINS header
        0xC0, 0x00, 0x02,
        0x00, 0xBF, 0x00,
        0x00, 0x05, 0x00,
        0x00,

        // MRC/SRC echo
        0x01, 0x01,

        // End code = 0001
        0x00, 0x01,
      ]);

      expect(
        () => FinsFrame.parseMemoryAreaReadResponse(
          resp,
          wordCount: 1,
        ),
        throwsA(isA<FinsEndCodeException>()),
      );
    });

    test('throws if response data is incomplete', () {
      final resp = Uint8List.fromList([
        // 10-byte FINS header
        0xC0, 0x00, 0x02,
        0x00, 0xBF, 0x00,
        0x00, 0x05, 0x00,
        0x00,

        // MRC/SRC echo
        0x01, 0x01,

        // End code = 0000
        0x00, 0x00,

        // only 1 word, but we'll ask for 2
        0x12, 0x34,
      ]);

      expect(
        () => FinsFrame.parseMemoryAreaReadResponse(
          resp,
          wordCount: 2,
        ),
        throwsA(isA<FinsProtocolException>()),
      );
    });
  });
}
