import 'dart:typed_data';
import 'errors.dart';
import 'memory_area.dart';

class FinsAddresses {
  final int network;
  final int pcNode;
  final int plcNode;
  final int pcUnit;
  final int plcUnit;

  const FinsAddresses({
    required this.network,
    required this.pcNode,
    required this.plcNode,
    required this.pcUnit,
    required this.plcUnit,
  });
}

class FinsFrame {
  static Uint8List buildMemoryAreaRead({
    required FinsAddresses addr,
    required FinsMemoryArea area,
    required int startAddress,
    required int elementCount,
    int bitOffset = 0,
    int sid = 0,
  }) {
    if (startAddress < 0 || startAddress > 0xFFFF) {
      throw FinsProtocolException('startAddress fuori range');
    }
    if (elementCount <= 0 || elementCount > 0xFFFF) {
      throw FinsProtocolException('elementCount fuori range');
    }
    if (bitOffset < 0 || bitOffset > 15) {
      throw FinsProtocolException('bitOffset fuori range');
    }

    final buf = Uint8List(18);

    // Header FINS
    buf[0] = 0x80; // ICF
    buf[1] = 0x00; // RSV
    buf[2] = 0x02; // GCT
    buf[3] = 0x00; // DNA
    buf[4] = addr.plcNode & 0xFF; // DA1
    buf[5] = addr.plcUnit & 0xFF; // DA2
    buf[6] = addr.network & 0xFF; // SNA
    buf[7] = addr.pcNode & 0xFF; // SA1
    buf[8] = addr.pcUnit & 0xFF; // SA2
    buf[9] = sid & 0xFF; // SID

    // Command 0101 = Memory Area Read
    buf[10] = 0x01; // Memory Area Read
    buf[11] = 0x01;
    // Area generica
    buf[12] = area.code;
    // Start address
    buf[13] = (startAddress >> 8) & 0xFF;
    buf[14] = startAddress & 0xFF;
    buf[15] = bitOffset & 0xFF; // bit offset
    // element count
    buf[16] = (elementCount >> 8) & 0xFF;
    buf[17] = elementCount & 0xFF;

    return buf;
  }

  static Uint8List parseMemoryAreaReadResponse(
    Uint8List resp, {
    required int wordCount,
  }) {
    if (resp.length < 14) {
      throw FinsProtocolException('Risposta troppo corta');
    }

    final endCodeHi = resp[12];
    final endCodeLo = resp[13];
    if (endCodeHi != 0x00 || endCodeLo != 0x00) {
      throw FinsEndCodeException(
        (endCodeHi << 8) | endCodeLo,
        message:
            'Errore PLC FINS End Code: ${endCodeHi.toRadixString(16).padLeft(2, '0').toUpperCase()}${endCodeLo.toRadixString(16).padLeft(2, '0').toUpperCase()}',
      );
    }

    const dataOffset = 14;
    final expectedBytes = wordCount * 2;

    if (resp.length < dataOffset + expectedBytes) {
      throw FinsProtocolException('Dati risposta incompleti');
    }

    return Uint8List.fromList(
      resp.sublist(dataOffset, dataOffset + expectedBytes),
    );
  }

  static List<bool> parseMemoryAreaReadBitResponse(
    Uint8List resp, {
    required int bitCount,
  }) {
    if (resp.length < 14) {
      throw FinsProtocolException('Risposta troppo corta');
    }

    final endCodeHi = resp[12];
    final endCodeLo = resp[13];
    if (endCodeHi != 0x00 || endCodeLo != 0x00) {
      throw FinsEndCodeException(
        (endCodeHi << 8) | endCodeLo,
        message:
            'Errore PLC FINS End Code: ${endCodeHi.toRadixString(16).padLeft(2, '0').toUpperCase()}${endCodeLo.toRadixString(16).padLeft(2, '0').toUpperCase()}',
      );
    }

    const dataOffset = 14;
    if (resp.length < dataOffset + bitCount) {
      throw FinsProtocolException('Dati bit risposta incompleti');
    }

    return List<bool>.generate(
      bitCount,
      (i) => resp[dataOffset + i] != 0x00,
      growable: false,
    );
  }

  static Uint8List buildMemoryAreaWrite({
    required FinsAddresses addr,
    required FinsMemoryArea area,
    required int startAddress,
    required List<int> words,
    int sid = 0,
  }) {
    if (startAddress < 0 || startAddress > 0xFFFF) {
      throw FinsProtocolException('startAddress fuori range');
    }

    if (words.isEmpty) {
      throw FinsProtocolException('Nessuna word da scrivere');
    }

    final wordCount = words.length;

    final buf = Uint8List(18 + wordCount * 2);

    // Header
    buf[0] = 0x80;
    buf[1] = 0x00;
    buf[2] = 0x02;
    buf[3] = 0x00;

    buf[4] = addr.plcNode & 0xFF;
    buf[5] = addr.plcUnit & 0xFF;
    buf[6] = addr.network & 0xFF;
    buf[7] = addr.pcNode & 0xFF;
    buf[8] = addr.pcUnit & 0xFF;
    buf[9] = sid & 0xFF;

    // Command 0102 = write
    buf[10] = 0x01;
    buf[11] = 0x02;

    buf[12] = area.code;

    buf[13] = (startAddress >> 8) & 0xFF;
    buf[14] = startAddress & 0xFF;

    buf[15] = 0x00; // bit offset

    buf[16] = (wordCount >> 8) & 0xFF;
    buf[17] = wordCount & 0xFF;

    int offset = 18;

    for (final w in words) {
      buf[offset++] = (w >> 8) & 0xFF;
      buf[offset++] = w & 0xFF;
    }

    return buf;
  }

  static Uint8List buildMemoryAreaWriteBits({
    required FinsAddresses addr,
    required FinsMemoryArea area,
    required int startAddress,
    required int bitOffset,
    required List<bool> values,
    int sid = 0,
  }) {
    if (!area.isBitArea) {
      throw FinsProtocolException(
          'buildMemoryAreaWriteBits richiede una bit area');
    }
    if (bitOffset < 0 || bitOffset > 15) {
      throw FinsProtocolException('bitOffset fuori range');
    }
    if (values.isEmpty) {
      throw FinsProtocolException('Nessun bit da scrivere');
    }

    final count = values.length;
    final buf = Uint8List(18 + count);

    buf[0] = 0x80;
    buf[1] = 0x00;
    buf[2] = 0x02;
    buf[3] = 0x00;
    buf[4] = addr.plcNode & 0xFF;
    buf[5] = addr.plcUnit & 0xFF;
    buf[6] = addr.network & 0xFF;
    buf[7] = addr.pcNode & 0xFF;
    buf[8] = addr.pcUnit & 0xFF;
    buf[9] = sid & 0xFF;

    buf[10] = 0x01; // Memory Area Write
    buf[11] = 0x02;

    buf[12] = area.code;
    buf[13] = (startAddress >> 8) & 0xFF;
    buf[14] = startAddress & 0xFF;
    buf[15] = bitOffset & 0xFF;
    buf[16] = (count >> 8) & 0xFF;
    buf[17] = count & 0xFF;

    for (int i = 0; i < count; i++) {
      buf[18 + i] = values[i] ? 0x01 : 0x00;
    }

    return buf;
  }

  /// The answer of a write call do not contains any data... just the end-code
  static void parseMemoryAreaWriteResponse(Uint8List resp) {
    if (resp.length < 14) {
      throw FinsProtocolException('Risposta troppo corta');
    }

    final endCodeHi = resp[12];
    final endCodeLo = resp[13];

    if (endCodeHi != 0x00 || endCodeLo != 0x00) {
      throw FinsEndCodeException(
        (endCodeHi << 8) | endCodeLo,
        message:
            'Errore PLC FINS End Code: ${endCodeHi.toRadixString(16)}${endCodeLo.toRadixString(16)}',
      );
    }
  }
}
