import '../framework/build_context.dart';
import '../theme/theme.dart';
import '../widgets/button.dart';
import '../widgets/text.dart';
import 'alert_dialog.dart';
import 'navigator.dart';

/// Displays a two-button confirmation [AlertDialog] and returns `true` if
/// confirmed or `false` if cancelled or dismissed with `Esc`.
Future<bool> showConfirmDialog(
  BuildContext context, {
  String cancelLabel = 'Cancel',
  String confirmLabel = 'OK',
  bool destructive = false,
  required String message,
  required String title,
}) async {
  final theme = Theme.of(context);
  final result = await showAlertDialog<bool>(
    context,
    actions: [
      Button.text(
        cancelLabel,
        onActivate: () => Navigator.of(context).pop(false),
      ),
      Button.text(
        confirmLabel,
        autofocus: !destructive,
        onActivate: () => Navigator.of(context).pop(true),
        style: destructive
            ? ButtonStyle(
                focused: theme.error.copyWith(
                  background: theme.focus.background,
                ),
                normal: theme.error,
              )
            : null,
      ),
    ],
    child: Text(message),
    title: Text(title),
  );
  return result ?? false;
}
