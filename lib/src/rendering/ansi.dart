import 'color.dart';
import 'text_style.dart';

/// Clears the current line.
const ansiClearLine = '\x1b[2K';

/// Clears the entire screen.
const ansiClearScreen = '\x1b[2J';

/// Clears from the cursor to the end of the screen.
const ansiClearToEnd = '\x1b[J';

/// Clears from the cursor to the end of the current line.
const ansiClearToEndOfLine = '\x1b[K';

/// Moves the cursor to `(1, 1)` (top-left).
const ansiCursorHome = '\x1b[H';

/// Disables bracketed paste mode.
const ansiDisableBracketedPaste = '\x1b[?2004l';

/// Enables bracketed paste mode.
const ansiEnableBracketedPaste = '\x1b[?2004h';

/// Enters the alternate screen buffer.
const ansiEnterAltScreen = '\x1b[?1049h';

/// Exits the alternate screen buffer.
const ansiExitAltScreen = '\x1b[?1049l';

/// Hides the terminal cursor.
const ansiHideCursor = '\x1b[?25l';

/// Resets all SGR attributes and colors.
const ansiReset = '\x1b[0m';

/// Shows the terminal cursor.
const ansiShowCursor = '\x1b[?25h';

final _ansiPattern = RegExp(r'\x1b\[[0-9;?]*[A-Za-z]');

/// Returns the ANSI sequence to move the cursor to 1-based [row] and [column].
String ansiMoveTo({required int column, required int row}) =>
    '\x1b[$row;${column}H';

/// Encodes [style] as an SGR escape sequence for [depth].
///
/// When [noColor] is `true` or [depth] is [ColorDepth.none], foreground and
/// background colors are omitted while non-color attributes (bold, italic,
/// underline, dim, inverse, strikethrough) are preserved.
///
/// Returns an empty string if no attributes are active.
String ansiSgr(
  TextStyle style, {
  ColorDepth depth = ColorDepth.trueColor,
  bool noColor = false,
}) {
  final codes = <int>[];
  if (style.bold == true) {
    codes.add(1);
  }
  if (style.dim == true) {
    codes.add(2);
  }
  if (style.italic == true) {
    codes.add(3);
  }
  if (style.underline == true) {
    codes.add(4);
  }
  if (style.inverse == true) {
    codes.add(7);
  }
  if (style.strikethrough == true) {
    codes.add(9);
  }

  final effectiveDepth = noColor ? ColorDepth.none : depth;
  final fg = style.foreground?.downgrade(effectiveDepth);
  if (fg != null && !fg.isDefault) {
    _appendColorCodes(codes, fg, isForeground: true);
  }
  final bg = style.background?.downgrade(effectiveDepth);
  if (bg != null && !bg.isDefault) {
    _appendColorCodes(codes, bg, isForeground: false);
  }

  if (codes.isEmpty) {
    return '';
  }
  return '\x1b[${codes.join(';')}m';
}

/// Returns whether `NO_COLOR` is active in [environment].
bool isNoColor(Map<String, String> environment) {
  final value = environment['NO_COLOR'];
  return value != null && value.isNotEmpty;
}

/// Strips ANSI CSI escape sequences from [input].
String stripAnsi(String input) => input.replaceAll(_ansiPattern, '');

void _appendColorCodes(
  List<int> codes,
  Color color, {
  required bool isForeground,
}) {
  switch (color.kind) {
    case ColorKind.terminalDefault:
      return;
    case ColorKind.ansi16:
      final base = isForeground
          ? (color.index < 8 ? 30 : 90)
          : (color.index < 8 ? 40 : 100);
      codes.add(base + (color.index % 8));
    case ColorKind.ansi256:
      codes.add(isForeground ? 38 : 48);
      codes.add(5);
      codes.add(color.index);
    case ColorKind.rgb:
      codes.add(isForeground ? 38 : 48);
      codes.add(2);
      codes.add(color.r);
      codes.add(color.g);
      codes.add(color.b);
  }
}
