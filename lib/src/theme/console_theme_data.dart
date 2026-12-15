import 'package:meta/meta.dart';

import '../rendering/color.dart';
import '../rendering/text_style.dart';
import '../terminal/io_terminal.dart';

/// Semantic color and text-style palette for `interactive_console` widgets.
@immutable
class const ConsoleThemeData({
  /// Highlight / keybinding accent style.
  required final TextStyle accent,

  /// Border and divider line style.
  required final TextStyle border,

  /// Default unfocused button style.
  required final TextStyle button,

  /// Title style used in `AlertDialog` and `Dialog` headers.
  required final TextStyle dialogTitle,

  /// Style for disabled interactive controls.
  required final TextStyle disabled,

  /// Error status style.
  required final TextStyle error,

  /// Style for the currently focused interactive control.
  required final TextStyle focus,

  /// Footer bar background and foreground style.
  required final TextStyle footer,

  /// Header bar background and foreground style.
  required final TextStyle header,

  /// Secondary / muted text style.
  required final TextStyle muted,

  /// Human-readable theme name (`'dark'` or `'light'`).
  required final String name,

  /// Selected row / cursor highlight style.
  required final TextStyle selection,

  /// Success / complete status style.
  required final TextStyle success,

  /// Primary body text style.
  required final TextStyle text,

  /// Warning / running status style.
  required final TextStyle warning,
}) {
  /// Selects [dark] or [light] automatically from `COLORFGBG`.
  factory ConsoleThemeData.auto([Map<String, String>? environment]) =>
      IoTerminal.detectDarkBackground(environment) ? dark : light;

  /// Dark terminal theme ported from `run_builder`.
  static const dark = ConsoleThemeData(
    accent: TextStyle(foreground: Color.ansi256(75)),
    border: TextStyle(foreground: Color.ansi256(240)),
    button: TextStyle(foreground: Color.ansi256(252)),
    dialogTitle: TextStyle(bold: true, foreground: Color.ansi256(255)),
    disabled: TextStyle(dim: true, foreground: Color.ansi256(240)),
    error: TextStyle(bold: true, foreground: Color.ansi256(196)),
    focus: TextStyle(
      background: Color.ansi256(24),
      bold: true,
      foreground: Color.ansi256(255),
    ),
    footer: TextStyle(
      background: Color.ansi256(235),
      foreground: Color.ansi256(250),
    ),
    header: TextStyle(
      background: Color.ansi256(236),
      bold: true,
      foreground: Color.ansi256(255),
    ),
    muted: TextStyle(foreground: Color.ansi256(244)),
    name: 'dark',
    selection: TextStyle(
      background: Color.ansi256(24),
      bold: true,
      foreground: Color.ansi256(255),
    ),
    success: TextStyle(bold: true, foreground: Color.ansi256(82)),
    text: TextStyle(foreground: Color.ansi256(252)),
    warning: TextStyle(bold: true, foreground: Color.ansi256(214)),
  );

  /// Light terminal theme ported from `run_builder`.
  static const light = ConsoleThemeData(
    accent: TextStyle(foreground: Color.ansi256(26)),
    border: TextStyle(foreground: Color.ansi256(249)),
    button: TextStyle(foreground: Color.ansi256(235)),
    dialogTitle: TextStyle(bold: true, foreground: Color.ansi256(232)),
    disabled: TextStyle(dim: true, foreground: Color.ansi256(248)),
    error: TextStyle(bold: true, foreground: Color.ansi256(160)),
    focus: TextStyle(
      background: Color.ansi256(153),
      bold: true,
      foreground: Color.ansi256(232),
    ),
    footer: TextStyle(
      background: Color.ansi256(254),
      foreground: Color.ansi256(236),
    ),
    header: TextStyle(
      background: Color.ansi256(254),
      bold: true,
      foreground: Color.ansi256(232),
    ),
    muted: TextStyle(foreground: Color.ansi256(243)),
    name: 'light',
    selection: TextStyle(
      background: Color.ansi256(153),
      bold: true,
      foreground: Color.ansi256(232),
    ),
    success: TextStyle(bold: true, foreground: Color.ansi256(28)),
    text: TextStyle(foreground: Color.ansi256(235)),
    warning: TextStyle(bold: true, foreground: Color.ansi256(166)),
  );

  @override
  int get hashCode => Object.hash(
    name,
    accent,
    border,
    button,
    dialogTitle,
    disabled,
    error,
    focus,
    footer,
    header,
    muted,
    selection,
    success,
    text,
    warning,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConsoleThemeData &&
          name == other.name &&
          accent == other.accent &&
          border == other.border &&
          button == other.button &&
          dialogTitle == other.dialogTitle &&
          disabled == other.disabled &&
          error == other.error &&
          focus == other.focus &&
          footer == other.footer &&
          header == other.header &&
          muted == other.muted &&
          selection == other.selection &&
          success == other.success &&
          text == other.text &&
          warning == other.warning;

  /// Returns a copy of this theme with the given styles replaced.
  ConsoleThemeData copyWith({
    TextStyle? accent,
    TextStyle? border,
    TextStyle? button,
    TextStyle? dialogTitle,
    TextStyle? disabled,
    TextStyle? error,
    TextStyle? focus,
    TextStyle? footer,
    TextStyle? header,
    TextStyle? muted,
    String? name,
    TextStyle? selection,
    TextStyle? success,
    TextStyle? text,
    TextStyle? warning,
  }) {
    return ConsoleThemeData(
      accent: accent ?? this.accent,
      border: border ?? this.border,
      button: button ?? this.button,
      dialogTitle: dialogTitle ?? this.dialogTitle,
      disabled: disabled ?? this.disabled,
      error: error ?? this.error,
      focus: focus ?? this.focus,
      footer: footer ?? this.footer,
      header: header ?? this.header,
      muted: muted ?? this.muted,
      name: name ?? this.name,
      selection: selection ?? this.selection,
      success: success ?? this.success,
      text: text ?? this.text,
      warning: warning ?? this.warning,
    );
  }

  @override
  String toString() => 'ConsoleThemeData($name)';
}
