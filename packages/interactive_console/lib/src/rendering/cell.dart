import 'package:meta/meta.dart';

import 'text_style.dart';

/// A single terminal cell in a [CellBuffer].
@immutable
class const Cell({
  /// The grapheme cluster displayed in this cell (empty string when [isContinuation]).
  final String grapheme = ' ',

  /// Whether this cell is the trailing placeholder of a 2-cell wide grapheme.
  final bool isContinuation = false,

  /// The style applied to this cell.
  final TextStyle style = TextStyle.empty,
}) {
  /// Creates a continuation placeholder cell for the second column of a wide grapheme.
  const Cell.continuation({TextStyle style = TextStyle.empty})
    : this(grapheme: '', isContinuation: true, style: style);

  /// A blank space cell with [TextStyle.empty].
  static const blank = Cell();

  @override
  int get hashCode => Object.hash(grapheme, isContinuation, style);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Cell &&
          grapheme == other.grapheme &&
          isContinuation == other.isContinuation &&
          style == other.style;

  @override
  String toString() => isContinuation
      ? 'Cell.continuation($style)'
      : 'Cell("$grapheme", $style)';
}
