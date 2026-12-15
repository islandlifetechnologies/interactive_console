import 'package:meta/meta.dart';

import 'color.dart';

/// An immutable style describing foreground/background colors and SGR attributes.
@immutable
class const TextStyle({
  /// The background color, or `null` to inherit.
  final Color? background,

  /// Whether text is bold, or `null` to inherit.
  final bool? bold,

  /// Whether text is dimmed, or `null` to inherit.
  final bool? dim,

  /// The foreground color, or `null` to inherit.
  final Color? foreground,

  /// Whether foreground and background are swapped, or `null` to inherit.
  final bool? inverse,

  /// Whether text is italic, or `null` to inherit.
  final bool? italic,

  /// Whether text has a strikethrough, or `null` to inherit.
  final bool? strikethrough,

  /// Whether text is underlined, or `null` to inherit.
  final bool? underline,
}) {
  /// A style with no attributes set.
  static const empty = TextStyle();

  @override
  int get hashCode => Object.hash(
    foreground,
    background,
    bold,
    italic,
    underline,
    dim,
    inverse,
    strikethrough,
  );

  /// Whether no colors or text attributes are set.
  bool get isEmpty =>
      foreground == null &&
      background == null &&
      bold == null &&
      italic == null &&
      underline == null &&
      dim == null &&
      inverse == null &&
      strikethrough == null;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TextStyle &&
          foreground == other.foreground &&
          background == other.background &&
          bold == other.bold &&
          italic == other.italic &&
          underline == other.underline &&
          dim == other.dim &&
          inverse == other.inverse &&
          strikethrough == other.strikethrough;

  /// Returns a copy of this style with the specified fields replaced.
  TextStyle copyWith({
    Color? background,
    bool? bold,
    bool? dim,
    Color? foreground,
    bool? inverse,
    bool? italic,
    bool? strikethrough,
    bool? underline,
  }) {
    return TextStyle(
      background: background ?? this.background,
      bold: bold ?? this.bold,
      dim: dim ?? this.dim,
      foreground: foreground ?? this.foreground,
      inverse: inverse ?? this.inverse,
      italic: italic ?? this.italic,
      strikethrough: strikethrough ?? this.strikethrough,
      underline: underline ?? this.underline,
    );
  }

  /// Returns a style combining `this` with [other], where [other] takes precedence.
  TextStyle merge(TextStyle? other) {
    if (other == null || other.isEmpty) {
      return this;
    }
    if (isEmpty) {
      return other;
    }
    return TextStyle(
      background: other.background ?? background,
      bold: other.bold ?? bold,
      dim: other.dim ?? dim,
      foreground: other.foreground ?? foreground,
      inverse: other.inverse ?? inverse,
      italic: other.italic ?? italic,
      strikethrough: other.strikethrough ?? strikethrough,
      underline: other.underline ?? underline,
    );
  }

  @override
  String toString() =>
      'TextStyle(fg: $foreground, bg: $background, bold: $bold, '
      'italic: $italic, underline: $underline, dim: $dim, '
      'inverse: $inverse, strikethrough: $strikethrough)';
}
