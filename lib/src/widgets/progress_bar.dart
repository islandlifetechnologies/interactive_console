import 'dart:math' as math;

import '../framework/build_context.dart';
import '../framework/widget.dart';
import '../rendering/text_style.dart';
import '../theme/theme.dart';
import 'flex.dart';
import 'text.dart';
import 'time_text.dart';

/// Displays a horizontal progress bar in determinate (`value` in `0.0..1.0`) or
/// indeterminate (`value == null`) mode.
class const ProgressBar({
  /// Character for unfilled track cells (defaults to `░`, or `-` without Unicode).
  final String? emptyChar,

  /// Character for filled cells (defaults to `█`, or `#` without Unicode).
  final String? filledChar,

  super.key,

  /// Optional leading label text.
  final String? label,

  /// Whether to append a percentage label (e.g. ` 50%`) in determinate mode.
  final bool showPercent = true,

  /// Style applied to the filled portion (defaults to theme accent).
  final TextStyle? style,

  /// Progress fraction in `0.0..1.0`, or `null` for an animated indeterminate bar.
  final double? value,

  /// Explicit bar width in columns (defaults to available width minus label/percent).
  final int? width,
}) extends StatelessWidget {
  static const _partialBlocks = ['▏', '▎', '▍', '▌', '▋', '▊', '▉'];

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final unicode = context.capabilities.supportsUnicode;
    final fullChar = filledChar ?? (unicode ? '█' : '#');
    final blankChar = emptyChar ?? (unicode ? '░' : '-');
    final activeStyle = style ?? theme.accent;

    final clamped = value?.clamp(0.0, 1.0);
    final percentText = (clamped != null && showPercent)
        ? ' ${(clamped * 100).round().toString().padLeft(3)}%'
        : '';
    final labelPrefix = (label != null && label!.isNotEmpty) ? '$label ' : '';

    final totalW = context.constraints.hasBoundedWidth ? context.width : 24;
    final barW =
        width ?? math.max(4, totalW - labelPrefix.length - percentText.length);

    if (clamped != null) {
      final exact = clamped * barW;
      var fullCount = exact.floor();
      final frac = exact - fullCount;
      var partial = '';
      if (unicode && fullChar == '█' && fullCount < barW && frac >= 0.125) {
        final idx = (frac * 8).floor().clamp(1, 7) - 1;
        partial = _partialBlocks[idx];
      }
      if (fullCount > barW) {
        fullCount = barW;
      }
      final emptyCount = math.max(
        0,
        barW - fullCount - (partial.isEmpty ? 0 : 1),
      );
      final bar = '${fullChar * fullCount}$partial${blankChar * emptyCount}';

      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (labelPrefix.isNotEmpty) Text(labelPrefix, style: theme.text),
          Text(bar, style: activeStyle),
          if (percentText.isNotEmpty) Text(percentText, style: theme.muted),
        ],
      );
    }

    // Indeterminate bouncing segment.
    final segW = math.max(2, barW ~/ 4);
    final travel = math.max(1, barW - segW);
    return PeriodicBuilder(
      interval: const Duration(milliseconds: 100),
      builder: (_, tick) {
        final cycle = travel * 2;
        final posInCycle = tick % cycle;
        final offset = posInCycle <= travel ? posInCycle : cycle - posInCycle;
        final left = blankChar * offset;
        final seg = fullChar * math.min(segW, barW - offset);
        final right = blankChar * math.max(0, barW - offset - seg.length);
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (labelPrefix.isNotEmpty) Text(labelPrefix, style: theme.text),
            Text('$left$seg$right', style: activeStyle),
          ],
        );
      },
    );
  }
}
