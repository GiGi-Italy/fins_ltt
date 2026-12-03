import 'dart:typed_data';
import 'word_order.dart';

/// Utility functions for converting FINS words and bytes
/// to and from signed integers and IEEE 754 floating-point values.
class FinsCodecs {
  /// Converts a list of u16 words to bytes (big-endian per word).
  static Uint8List wordsToBytes(List<int> words) {
    final out = Uint8List(words.length * 2);
    for (var i = 0; i < words.length; i++) {
      final w = words[i] & 0xFFFF;
      out[i * 2] = (w >> 8) & 0xFF;
      out[i * 2 + 1] = w & 0xFF;
    }
    return out;
  }

  /// Parses u16 words from bytes (big-endian per word).
  static List<int> bytesToWords(Uint8List bytes, {int? count}) {
    final maxWords = bytes.length ~/ 2;
    final n = count == null ? maxWords : (count <= maxWords ? count : maxWords);
    final out = List<int>.filled(n, 0);
    for (var i = 0; i < n; i++) {
      out[i] = (bytes[i * 2] << 8) | bytes[i * 2 + 1];
    }
    return out;
  }

  /// Interprets each word as signed 16-bit integer.
  static List<int> wordsToInt16(List<int> words) =>
      words.map((w) => w >= 0x8000 ? w - 0x10000 : w).toList(growable: false);

  /// Interprets pairs of words as signed 32-bit integers.
  static List<int> wordsToInt32(
    List<int> words, {
    WordOrder order = WordOrder.normal,
  }) {
    final pairs = words.length ~/ 2;
    final out = List<int>.filled(pairs, 0);
    for (var i = 0; i < pairs; i++) {
      final w0 = words[i * 2] & 0xFFFF;
      final w1 = words[i * 2 + 1] & 0xFFFF;
      final hi = (order == WordOrder.normal) ? w0 : w1;
      final lo = (order == WordOrder.normal) ? w1 : w0;
      final v = (hi << 16) | lo;
      out[i] = (v & 0x80000000) != 0 ? v - 0x100000000 : v;
    }
    return out;
  }

  /// Interprets pairs of words as IEEE754 float32.
  static List<double> wordsToFloat32(
    List<int> words, {
    WordOrder order = WordOrder.normal,
  }) {
    final pairs = words.length ~/ 2;
    final out = List<double>.filled(pairs, 0);
    final bd = ByteData(4);
    for (var i = 0; i < pairs; i++) {
      final w0 = words[i * 2] & 0xFFFF;
      final w1 = words[i * 2 + 1] & 0xFFFF;
      final hi = (order == WordOrder.normal) ? w0 : w1;
      final lo = (order == WordOrder.normal) ? w1 : w0;
      bd.setUint16(0, hi, Endian.big);
      bd.setUint16(2, lo, Endian.big);
      out[i] = bd.getFloat32(0, Endian.big);
    }
    return out;
  }

  /// Converts signed 16-bit integers to PLC int16
  /// Example:
  /// dart: [-1, 10, 32767]  ->  PLC [65535, 10, 32767]
  static List<int> int16ToWords(List<int> values) {
    return values.map((v) {
      if (v < -32768 || v > 32767) {
        throw RangeError.range(v, -32768, 32767, 'value', 'int16 fuori range');
      }
      return v & 0xFFFF;
    }).toList(growable: false);
  }

  /// Converts signed 32-bit integers to PLC 2 words.
  /// Example WordOrder.normal:
  /// dart: [65538] ->  PLC [0x0001, 0x0002]
  static List<int> int32ToWords(List<int> values,
      {WordOrder order = WordOrder.normal}) {
    final out = <int>[];

    for (final v in values) {
      if (v < -2147483648 || v > 2147483647) {
        throw RangeError.range(
          v,
          -2147483648,
          2147483647,
          'value',
          'int32 fuori range',
        );
      }

      final raw = v & 0xFFFFFFFF;
      final hi = (raw >> 16) & 0xFFFF;
      final lo = raw & 0xFFFF;

      if (order == WordOrder.normal) {
        out.add(hi);
        out.add(lo);
      } else {
        out.add(lo);
        out.add(hi);
      }
    }

    return out;
  }

  /// Converts doubles to IEEE754 float32 stored as PLC 2 words.
  /// Example WordOrder.normal:
  /// dart: [12.5]->  PLC [0x4148, 0x0000]
  static List<int> float32ToWords(List<double> values,
      {WordOrder order = WordOrder.normal}) {
    final out = <int>[];
    final bd = ByteData(4);

    for (final v in values) {
      bd.setFloat32(0, v, Endian.big);

      final hi = bd.getUint16(0, Endian.big);
      final lo = bd.getUint16(2, Endian.big);

      if (order == WordOrder.normal) {
        out.add(hi);
        out.add(lo);
      } else {
        out.add(lo);
        out.add(hi);
      }
    }

    return out;
  }
}
