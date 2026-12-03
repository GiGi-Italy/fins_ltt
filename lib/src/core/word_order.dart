/// Defines the order of two 16-bit words representing a 32-bit value.
enum WordOrder {
  /// High word first, followed by the low word.
  normal, // [hiWord, loWord]

  /// Low word first, followed by the high word.
  swapped, // [loWord, hiWord]
}
