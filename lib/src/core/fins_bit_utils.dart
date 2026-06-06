class FinsBitUtils {
  /// read a bit form a world that i have allready
  static bool getBit(int word, int bit) {
    if (bit < 0 || bit > 15) {
      throw RangeError.range(bit, 0, 15, 'bit', 'bit out of range');
    }

    final masked = word & 0xFFFF;
    return ((masked >> bit) & 0x01) == 1;
  }

  // set a bit in a world that i have already
  static int setBit(int word, int bit, bool value) {
    if (bit < 0 || bit > 15) {
      throw RangeError.range(bit, 0, 15, 'bit', 'bit out of range');
    }

    int masked = word & 0xFFFF;

    if (value) {
      masked = masked | (1 << bit);
    } else {
      masked = masked & ~(1 << bit);
    }

    return masked & 0xFFFF;
  }
}
