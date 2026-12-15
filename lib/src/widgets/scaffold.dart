import '../framework/build_context.dart';
import '../framework/widget.dart';
import 'flex.dart';

/// Page layout structure with an optional [header], an expanding [child] body,
/// and an optional [footer] pinned to the bottom rows.
class const Scaffold({
  /// Optional widget pinned to the bottom of the screen.
  final Widget? footer,

  /// Optional widget placed at the top of the screen.
  final Widget? header,

  super.key,

  /// Primary body content filling the remaining vertical space.
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?header,
        Expanded(child: child),
        ?footer,
      ],
    );
  }
}
