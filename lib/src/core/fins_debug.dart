import 'codecs.dart';
import 'word_order.dart';

class FinsDebug {
  static String _hex16(int value) {
    return '0x${(value & 0xFFFF).toRadixString(16).padLeft(4, '0').toUpperCase()}';
  }

  static String _hex32(int value) {
    return '0x${(value & 0xFFFFFFFF).toRadixString(16).padLeft(8, '0').toUpperCase()}';
  }

  static String debugFloat32(
    double value, {
    WordOrder order = WordOrder.normal,
  }) {
    final words = FinsCodecs.float32ToWords([value], order: order);

    final joinedHex = order == WordOrder.normal
        ? '${_hex16(words[0]).substring(2)}${_hex16(words[1]).substring(2)}'
        : '${_hex16(words[1]).substring(2)}${_hex16(words[0]).substring(2)}';

    return '''
FLOAT32 DEBUG
value       : $value
word order  : $order
hex32       : 0x$joinedHex
word[0] hex : ${_hex16(words[0])}
word[1] hex : ${_hex16(words[1])}
word[0] dec : ${words[0]}
word[1] dec : ${words[1]}
''';
  }

  static String debugInt32(
    int value, {
    WordOrder order = WordOrder.normal,
  }) {
    final words = FinsCodecs.int32ToWords([value], order: order);

    final raw = value & 0xFFFFFFFF;

    return '''
INT32 DEBUG
value       : $value
word order  : $order
hex32       : ${_hex32(raw)}
word[0] hex : ${_hex16(words[0])}
word[1] hex : ${_hex16(words[1])}
word[0] dec : ${words[0]}
word[1] dec : ${words[1]}
''';
  }

  static String debugInt16(int value) {
    final words = FinsCodecs.int16ToWords([value]);

    return '''
INT16 DEBUG
value dec   : $value
word[0] hex : ${_hex16(words[0])}
''';
  }
}
