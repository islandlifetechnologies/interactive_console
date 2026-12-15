import 'package:meta/meta.dart';

import '../rendering/color.dart';

/// Describes the rendering and input capabilities of a terminal.
@immutable
class const TerminalCapabilities({
  /// Maximum color depth supported by the terminal.
  final ColorDepth colorDepth = ColorDepth.trueColor,

  /// Whether standard input/output are attached to an interactive TTY.
  final bool hasTerminal = true,

  /// Whether `NO_COLOR` is active.
  final bool noColor = false,

  /// Whether Unicode box-drawing and emoji characters are supported.
  final bool supportsUnicode = true,
}) {
  /// Minimal monochrome ASCII fallback capabilities.
  static const basic = TerminalCapabilities(
    colorDepth: ColorDepth.none,
    hasTerminal: false,
    noColor: true,
    supportsUnicode: false,
  );

  /// Full truecolor + Unicode capabilities (used as default in tests).
  static const full = TerminalCapabilities();

  @override
  int get hashCode =>
      Object.hash(colorDepth, hasTerminal, noColor, supportsUnicode);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TerminalCapabilities &&
          colorDepth == other.colorDepth &&
          hasTerminal == other.hasTerminal &&
          noColor == other.noColor &&
          supportsUnicode == other.supportsUnicode;

  @override
  String toString() =>
      'TerminalCapabilities(colorDepth: $colorDepth, hasTerminal: $hasTerminal, '
      'noColor: $noColor, supportsUnicode: $supportsUnicode)';
}
