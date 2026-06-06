/// Common Omron memory areas for FINS "Memory Area Read/Write".
enum FinsMemoryArea {
  /// ---------------- Bit ---------------
  dmBit(0x02),
  hrBit(0x32),
  wrBit(0x31),

  /// ---------------- words ---------------
  /// DM words
  dmWord(0x82),

  /// CIO words (common; check your PLC config)
  cioWord(0xB0),

  /// WR words
  wrWord(0xB1),

  /// HR words
  hrWord(0xB2);

  final int code;
  const FinsMemoryArea(this.code);

  bool get isBitArea => this == dmBit || this == hrBit || this == wrBit;
  bool get isWordArea => !isBitArea;
}
