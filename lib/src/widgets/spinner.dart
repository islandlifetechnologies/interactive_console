import '../framework/build_context.dart';
import '../framework/widget.dart';
import '../rendering/text_style.dart';
import '../theme/theme.dart';
import 'flex.dart';
import 'text.dart';
import 'time_text.dart';

/// Frame animation styles for [Spinner].
enum SpinnerStyle {
  /// Braille spinner (`⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏`).
  braille,

  /// ASCII line spinner (`-\|/`).
  line,

  /// Pulsing dot spinner (`⠁⠂⠄⡀⢀⠠⠐⠈`).
  dots,
}

/// An animated progress spinner with optional [label].
class const Spinner({
  /// Frame duration.
  final Duration interval = const Duration(milliseconds: 100),

  super.key,

  /// Optional label shown to the right of the spinner glyph.
  final String? label,

  /// Animation frame set.
  final SpinnerStyle spinnerStyle = SpinnerStyle.braille,

  /// Style applied to the spinner glyph (defaults to theme accent).
  final TextStyle? style,
}) extends StatelessWidget {
  static const _brailleFrames = [
    '⠋',
    '⠙',
    '⠹',
    '⠸',
    '⠼',
    '⠴',
    '⠦',
    '⠧',
    '⠇',
    '⠏',
  ];
  static const _dotFrames = ['⠁', '⠂', '⠄', '⡀', '⢀', '⠠', '⠐', '⠈'];
  static const _lineFrames = ['-', r'\', '|', '/'];

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final useAscii = !context.capabilities.supportsUnicode;
    final frames = useAscii
        ? _lineFrames
        : switch (spinnerStyle) {
            SpinnerStyle.braille => _brailleFrames,
            SpinnerStyle.line => _lineFrames,
            SpinnerStyle.dots => _dotFrames,
          };

    return PeriodicBuilder(
      interval: interval,
      builder: (_, tick) {
        final glyph = frames[tick % frames.length];
        if (label == null || label!.isEmpty) {
          return Text(glyph, style: style ?? theme.accent);
        }
        return Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 1,
          children: [
            Text(glyph, style: style ?? theme.accent),
            Text(label!),
          ],
        );
      },
    );
  }
}
