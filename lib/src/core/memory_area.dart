/// Common Omron memory areas for FINS "Memory Area Read/Write".
enum FinsMemoryArea {
  /// ---------------- Bit ---------------
  dmBit(0x02),
  hrBit(0x32),
  wrBit(0x31),
  cioBit(0x30), // Nuovo
  arBit(0x33), // Nuovo

  /// ---------------- words ---------------
  /// DM words
  dmWord(0x82),

  /// CIO words (common; check your PLC config)
  cioWord(0xB0),

  /// WR words
  wrWord(0xB1),

  /// HR words
  hrWord(0xB2),

  // AR word
  arWord(0xB3); // Nuovo

  final int code;
  const FinsMemoryArea(this.code);

  bool get isBitArea =>
      this == dmBit ||
      this == hrBit ||
      this == wrBit ||
      this == cioBit ||
      this == arBit;
  bool get isWordArea => !isBitArea;
}
