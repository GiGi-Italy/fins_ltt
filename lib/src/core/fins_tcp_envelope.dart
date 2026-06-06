import 'dart:typed_data';
import 'errors.dart';

class FinsTcpEnvelope {
  static const int headerSize = 16;

  /// Builds a FINS/TCP envelope:
  /// magic "FINS" + length(4) + command(4) + error(4) + payload
  static Uint8List build({required int command, required Uint8List payload}) {
    final out = BytesBuilder();
    out.add('FINS'.codeUnits);

    final bd = ByteData(12);
    bd.setUint32(0, payload.length, Endian.big);
    bd.setUint32(4, command, Endian.big);
    bd.setUint32(8, 0, Endian.big);
    out.add(bd.buffer.asUint8List());
    out.add(payload);
    return out.toBytes();
  }

  /// Parses header. Returns (length, command, error).
  static ({int length, int command, int error}) parseHeader(Uint8List hdr) {
    if (hdr.length != headerSize) {
      throw FinsProtocolException('Envelope header size must be $headerSize');
    }
    final magic = String.fromCharCodes(hdr.sublist(0, 4));
    if (magic != 'FINS') {
      throw FinsProtocolException('Bad envelope magic: $magic');
    }

    final bd = ByteData.sublistView(hdr, 4, 16);
    final length = bd.getUint32(0, Endian.big);
    final command = bd.getUint32(4, Endian.big);
    final error = bd.getUint32(8, Endian.big);
    return (length: length, command: command, error: error);
  }
}
