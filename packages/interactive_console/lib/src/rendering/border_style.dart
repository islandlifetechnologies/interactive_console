/// Visual line style for box borders and dividers.
enum BorderStyle {
  /// No border drawn.
  none,

  /// Single-line Unicode box drawing (`┌─┐│└┘`).
  single,

  /// Double-line Unicode box drawing (`╔═╗║╚╝`).
  double,

  /// Rounded-corner Unicode box drawing (`╭─╮│╰╯`).
  rounded,

  /// Heavy-line Unicode box drawing (`┏━┓┃┗┛`).
  heavy,

  /// Pure ASCII box drawing (`+-+|+-+`).
  ascii,
}

/// Box-drawing characters for a [BorderStyle].
class const BorderChars({
  /// Bottom-left corner character.
  required final String bottomLeft,

  /// Bottom-right corner character.
  required final String bottomRight,

  /// Horizontal line character.
  required final String horizontal,

  /// Top-left corner character.
  required final String topLeft,

  /// Top-right corner character.
  required final String topRight,

  /// Vertical line character.
  required final String vertical,
}) {
  /// Resolves the character set for [style], or `null` for [BorderStyle.none].
  static BorderChars? of(BorderStyle style) {
    return switch (style) {
      BorderStyle.none => null,
      BorderStyle.single => const BorderChars(
        bottomLeft: '└',
        bottomRight: '┘',
        horizontal: '─',
        topLeft: '┌',
        topRight: '┐',
        vertical: '│',
      ),
      BorderStyle.double => const BorderChars(
        bottomLeft: '╚',
        bottomRight: '╝',
        horizontal: '═',
        topLeft: '╔',
        topRight: '╗',
        vertical: '║',
      ),
      BorderStyle.rounded => const BorderChars(
        bottomLeft: '╰',
        bottomRight: '╯',
        horizontal: '─',
        topLeft: '╭',
        topRight: '╮',
        vertical: '│',
      ),
      BorderStyle.heavy => const BorderChars(
        bottomLeft: '┗',
        bottomRight: '┛',
        horizontal: '━',
        topLeft: '┏',
        topRight: '┓',
        vertical: '┃',
      ),
      BorderStyle.ascii => const BorderChars(
        bottomLeft: '+',
        bottomRight: '+',
        horizontal: '-',
        topLeft: '+',
        topRight: '+',
        vertical: '|',
      ),
    };
  }
}
