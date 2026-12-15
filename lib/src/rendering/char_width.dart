import 'package:characters/characters.dart';

import 'ansi.dart';

/// Returns the terminal display width of [text] in cells after stripping ANSI
/// escape sequences.
int displayWidth(String text) {
  final plain = stripAnsi(text);
  if (plain.isEmpty) {
    return 0;
  }
  var total = 0;
  for (final g in plain.characters) {
    total += graphemeWidth(g);
  }
  return total;
}

/// Returns the terminal display width (0, 1, or 2) of a single [grapheme] cluster.
int graphemeWidth(String grapheme) {
  if (grapheme.isEmpty) {
    return 0;
  }
  final runes = grapheme.runes.toList();
  // Variation selector-16 forces emoji presentation (2 cells).
  if (runes.contains(0xFE0F)) {
    return 2;
  }
  // Regional indicator pairs (flags) are 2 cells.
  if (runes.length >= 2 &&
      runes[0] >= 0x1F1E6 &&
      runes[0] <= 0x1F1FF &&
      runes[1] >= 0x1F1E6 &&
      runes[1] <= 0x1F1FF) {
    return 2;
  }
  // Take the width of the base (first non-zero-width) rune.
  for (final r in runes) {
    final w = runeWidth(r);
    if (w > 0) {
      return w;
    }
  }
  return 0;
}

/// Returns the terminal display width (0, 1, or 2) of a Unicode code point [rune].
int runeWidth(int rune) {
  // Control characters and DEL.
  if (rune == 0 ||
      (rune >= 0x0001 && rune < 0x0020) ||
      (rune >= 0x007F && rune < 0x00A0)) {
    return 0;
  }
  // Zero-width joiner, variation selectors, combining marks.
  if (rune == 0x200D ||
      (rune >= 0xFE00 && rune <= 0xFE0F) ||
      (rune >= 0x0300 && rune <= 0x036F) ||
      (rune >= 0x1AB0 && rune <= 0x1AFF) ||
      (rune >= 0x1DC0 && rune <= 0x1DFF) ||
      (rune >= 0x20D0 && rune <= 0x20FF) ||
      (rune >= 0xFE20 && rune <= 0xFE2F)) {
    return 0;
  }
  // East Asian Wide, Fullwidth, Hangul Jamo, CJK, and Emoji blocks.
  if (_isWideRune(rune)) {
    return 2;
  }
  return 1;
}

bool _isWideRune(int r) {
  return (r >= 0x1100 && r <= 0x115F) || // Hangul Jamo
      r == 0x2329 ||
      r == 0x232A ||
      (r >= 0x2E80 && r <= 0x303E) || // CJK Radicals / Symbols
      (r >= 0x3040 && r <= 0xA4CF) || // Hiragana, Katakana, CJK Unified
      (r >= 0xAC00 && r <= 0xD7A3) || // Hangul Syllables
      (r >= 0xF900 && r <= 0xFAFF) || // CJK Compatibility Ideographs
      (r >= 0xFE10 && r <= 0xFE19) || // Vertical forms
      (r >= 0xFE30 && r <= 0xFE6F) || // CJK Compatibility Forms
      (r >= 0xFF00 && r <= 0xFF60) || // Fullwidth Forms
      (r >= 0xFFE0 && r <= 0xFFE6) || // Fullwidth Signs
      (r >= 0x1F300 && r <= 0x1FAFF) || // Emoji & Symbols
      (r >= 0x20000 && r <= 0x2FFFD) || // CJK Ext B-F
      (r >= 0x30000 && r <= 0x3FFFD); // CJK Ext G+
}
