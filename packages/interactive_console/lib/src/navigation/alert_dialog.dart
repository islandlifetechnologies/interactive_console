import '../foundation/geometry.dart';
import '../framework/build_context.dart';
import '../framework/widget.dart';
import '../rendering/border_style.dart';
import '../theme/theme.dart';
import '../widgets/basic.dart';
import '../widgets/divider.dart';
import '../widgets/flex.dart';
import '../widgets/text.dart';
import 'dialog.dart';

/// Displays an [AlertDialog] above the current screen.
Future<T?> showAlertDialog<T>(
  BuildContext context, {
  List<Widget> actions = const [],
  MainAxisAlignment actionsAlignment = MainAxisAlignment.end,
  bool barrierDismissible = true,
  BorderStyle borderStyle = BorderStyle.rounded,
  required Widget child,
  bool dimBackground = true,
  int? maxHeight,
  int? maxWidth,
  required Text title,
}) {
  return showDialog<T>(
    context,
    barrierDismissible: barrierDismissible,
    builder: (_) => AlertDialog(
      actions: actions,
      actionsAlignment: actionsAlignment,
      borderStyle: borderStyle,
      maxHeight: maxHeight,
      maxWidth: maxWidth,
      title: title,
      child: child,
    ),
    dimBackground: dimBackground,
  );
}

/// A structured dialog with a [title] (`Text`), [child] body, and [actions] row.
class const AlertDialog({
  /// Action widgets (typically [Button]s) placed in a horizontal row at the bottom.
  final List<Widget> actions = const [],

  /// Horizontal alignment of [actions] (defaults to [MainAxisAlignment.end]).
  final MainAxisAlignment actionsAlignment = MainAxisAlignment.end,

  /// Border line style around the dialog.
  final BorderStyle borderStyle = BorderStyle.rounded,

  super.key,

  /// Optional maximum height in rows.
  final int? maxHeight,

  /// Optional maximum width in columns.
  final int? maxWidth,

  /// Dialog header title rendered with the theme's `dialogTitle` style.
  required final Text title,

  /// Body content displayed between the title divider and [actions].
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = context.theme;

    return Dialog(
      borderStyle: borderStyle,
      maxHeight: maxHeight,
      maxWidth: maxWidth,
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          DefaultTextStyle(style: theme.dialogTitle, child: title),
          Divider(style: theme.border),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 1),
            child: child,
          ),
          if (actions.isNotEmpty)
            Row(
              mainAxisAlignment: actionsAlignment,
              spacing: 2,
              children: actions,
            ),
        ],
      ),
    );
  }
}
