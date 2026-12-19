import '../foundation/geometry.dart';
import '../framework/build_context.dart';
import '../framework/widget.dart';
import '../rendering/border_style.dart';
import '../rendering/color.dart';
import '../rendering/text_style.dart';
import 'basic.dart';
import 'border.dart';

/// A convenience widget that combines common painting, positioning, and sizing
/// widgets ([Padding], [ColoredBox], [ConstrainedBox], [Align]).
class const Container({
  /// Optional alignment for [child] within the container.
  final Alignment? alignment,

  /// Optional border around the container.
  final BorderStyle? border,

  /// Optional style for [border].
  final TextStyle? borderStyle,

  /// Optional background color.
  final Color? color,

  /// Additional constraints applied to the container.
  final BoxConstraints? constraints,

  /// Explicit height in rows.
  final int? height,

  super.key,

  /// Empty space outside the container's decoration.
  final EdgeInsets? margin,

  /// Empty space inside the container's decoration.
  final EdgeInsets? padding,

  /// Explicit width in columns.
  final int? width,

  /// The child widget inside the container.
  final Widget? child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    var current = child;

    if (padding != null) {
      current = Padding(padding: padding!, child: current);
    }

    if (alignment != null) {
      current = Align(alignment: alignment!, child: current);
    }

    if (border != null && border != BorderStyle.none) {
      current = Border(
        borderStyle: border!,
        style: borderStyle,
        child: current,
      );
    }

    if (color != null) {
      current = ColoredBox(color: color!, child: current);
    }

    final sizeConstraints = (width != null || height != null)
        ? BoxConstraints.tightFor(height: height, width: width)
        : null;
    final effectiveConstraints = constraints != null && sizeConstraints != null
        ? sizeConstraints.enforce(constraints!)
        : (constraints ?? sizeConstraints);

    if (effectiveConstraints != null) {
      current = ConstrainedBox(
        constraints: effectiveConstraints,
        child: current,
      );
    }

    if (margin != null) {
      current = Padding(padding: margin!, child: current);
    }

    return current ?? const SizedBox.shrink();
  }
}
