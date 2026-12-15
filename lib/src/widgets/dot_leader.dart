import 'dart:math' as math;

import '../foundation/geometry.dart';
import '../framework/build_context.dart';
import '../framework/render_widget.dart';
import '../framework/widget.dart';
import '../rendering/text_style.dart';
import '../theme/theme.dart';
import 'text.dart';

/// Formats a dot-leader gap of [gap] cells (ported from `run_builder`).
///
/// Gaps smaller than 3 cells fall back to spaces so leading/trailing padding
/// around the dots is preserved.
String formatDotGap(int gap, {String fill = '.'}) {
  if (gap <= 0) {
    return '';
  }
  if (gap < 3) {
    return ' ' * gap;
  }
  return ' ${fill * (gap - 2)} ';
}

/// Fills its available horizontal width with a [formatDotGap] leader.
class const DotLeader({
  /// Character repeated in the leader gap (default `'.'`).
  final String fill = '.',

  super.key,

  /// Style applied to the leader characters (defaults to theme border).
  final TextStyle? style,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final w = context.constraints.hasBoundedWidth ? context.width : 3;
    return Text(
      formatDotGap(w, fill: fill),
      maxHeight: 1,
      softWrap: false,
      style: style ?? context.theme.border,
    );
  }
}

/// A horizontal row with a [left] widget, a dot-leader gap, and a [right]
/// widget, truncating [left] first if space is tight.
class const LeaderRow({
  /// Character repeated in the leader gap (default `'.'`).
  final String fill = '.',

  super.key,

  /// Style applied to the leader characters (defaults to theme border).
  final TextStyle? leaderStyle,

  /// Widget placed at the leading edge (shrunk/truncated first on overflow).
  required final Widget left,

  /// Minimum gap in cells preserved between [left] and [right].
  final int minGap = 1,

  /// Widget placed at the trailing edge.
  required final Widget right,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return _RenderLeaderRow(
      fill: fill,
      leaderStyle: leaderStyle ?? theme.border,
      minGap: minGap,
      children: [left, right],
    );
  }
}

class const _RenderLeaderRow({
  required final String fill,
  required final TextStyle leaderStyle,
  required final int minGap,
  required super.children,
}) extends MultiChildRenderWidget {
  @override
  int computeIntrinsicHeight(int width, RenderLayoutContext context) => 1;

  @override
  Size layout(BoxConstraints constraints, RenderLayoutContext context) {
    final children = context.children;
    final left = children[0];
    final right = children[1];

    final maxW = constraints.hasBoundedWidth ? constraints.maxWidth : infinity;
    final rightSize = context.layoutChild(
      right,
      BoxConstraints(maxHeight: constraints.maxHeight, maxWidth: maxW),
    );
    final leftMaxW = maxW < infinity
        ? math.max(0, maxW - rightSize.width - minGap)
        : infinity;
    final leftSize = context.layoutChild(
      left,
      BoxConstraints(maxHeight: constraints.maxHeight, maxWidth: leftMaxW),
    );

    final totalW = maxW < infinity
        ? maxW
        : leftSize.width + minGap + rightSize.width;
    final totalH = math.max(1, math.max(leftSize.height, rightSize.height));
    return constraints.constrain(Size(totalW, totalH));
  }

  @override
  void paint(PaintContext context) {
    final size = context.element.size;
    final children = context.children;
    final left = children[0];
    final right = children[1];

    context.paintChild(left, Offset.zero);
    final gap = math.max(0, size.width - left.size.width - right.size.width);
    if (gap > 0) {
      context.canvas.drawText(
        offset: Offset(left.size.width, 0),
        style: leaderStyle,
        text: formatDotGap(gap, fill: fill),
      );
    }
    context.paintChild(
      right,
      Offset(math.max(0, size.width - right.size.width), 0),
    );
  }
}
