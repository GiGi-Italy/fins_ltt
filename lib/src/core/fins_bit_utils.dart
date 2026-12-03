/// Utility functions for reading and modifying individual bits
/// within a 16-bit word.
class FinsBitUtils {
  /// Returns the value of a bit in a 16-bit word.
  /// The bit index must be between 0 and 15.
  static bool getBit(int word, int bit) {
    if (bit < 0 || bit > 15) {
      throw RangeError.range(bit, 0, 15, 'bit', 'bit out of range');
    }

    final masked = word & 0xFFFF;
    return ((masked >> bit) & 0x01) == 1;
  }

  /// Returns a new 16-bit word with the specified bit set or cleared.
  /// The bit index must be between 0 and 15.
  /// All other bits remain unchanged.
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
