import '../focus/focus_scope.dart';
import '../focus/interactive.dart';
import '../foundation/geometry.dart';
import '../framework/binding.dart';
import '../framework/build_context.dart';
import '../framework/widget.dart';
import '../input/hotkey.dart';
import '../input/logical_key.dart';
import '../theme/theme.dart';
import '../widgets/button.dart';
import '../widgets/divider.dart';
import '../widgets/flex.dart';
import '../widgets/scroll_view.dart';
import '../widgets/table.dart';
import '../widgets/text.dart';
import 'dialog.dart';
import 'navigator.dart';
import 'screen.dart';

/// Opens [HelpDialog] for [screen] using the currently focused widget's
/// bindings and app-level global hotkeys.
void showScreenHelpDialog(BuildContext context, ScreenController screen) {
  final manager = FocusManagerScope.maybeOf(context);
  final focused = manager?.activeScope?.focusedNode?.interactive;
  final focusedBindings = focused is InteractiveWidget
      ? focused.keyBindings
      : const <KeyBinding>[];
  final globalHotkeys =
      ConsoleApp.maybeOf(context)?.globalHotkeys ?? const <Hotkey>[];

  showHelpDialog(
    context,
    focusedBindings: focusedBindings,
    globalHotkeys: globalHotkeys,
    hotkeys: screen.effectiveHotkeys,
  );
}

/// Displays a modal [HelpDialog] above the current screen.
Future<void> showHelpDialog(
  BuildContext context, {
  List<KeyBinding> focusedBindings = const [],
  List<Hotkey> globalHotkeys = const [],
  required List<Hotkey> hotkeys,
  bool includeNavigation = true,
  String title = 'Keyboard shortcuts',
}) {
  return showDialog<void>(
    context,
    builder: (_) => HelpDialog(
      focusedBindings: focusedBindings,
      globalHotkeys: globalHotkeys,
      hotkeys: hotkeys,
      includeNavigation: includeNavigation,
      title: title,
    ),
  );
}

/// A modal dialog listing keyboard shortcuts for the current [Screen],
/// focused control, navigation keys, and global hotkeys.
class const HelpDialog({
  /// Key bindings published by the currently focused [InteractiveWidget].
  final List<KeyBinding> focusedBindings = const [],

  /// Application-level global hotkeys.
  final List<Hotkey> globalHotkeys = const [],

  /// Hotkeys active on the enclosing [Screen].
  required final List<Hotkey> hotkeys,

  /// Whether to include the built-in keyboard navigation table.
  final bool includeNavigation = true,

  super.key,

  /// Dialog title (defaults to `'Keyboard shortcuts'`).
  final String title = 'Keyboard shortcuts',
}) extends StatefulWidget {
  @override
  State createState() => _HelpDialogState();
}

class _HelpDialogState() extends State<HelpDialog> {
  static const _closeHotkeys = [Hotkey.char('?'), Hotkey(key: LogicalKey.f1)];

  FocusScopeNode? _registeredScope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = FocusScope.maybeOf(context);
    if (_registeredScope != scope) {
      _unregister();
      _registeredScope = scope;
      if (scope != null) {
        for (final hk in _closeHotkeys) {
          scope.registerShortcut(hk, _close);
        }
      }
    }
  }

  @override
  void dispose() {
    _unregister();
    super.dispose();
  }

  void _close() {
    if (mounted) {
      Navigator.maybeOf(context)?.pop();
    }
  }

  Widget _section(
    BuildContext context, {
    required String heading,
    required List<List<String>> rows,
  }) {
    final theme = context.theme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(heading, style: theme.accent.copyWith(bold: true)),
        Table(columnGap: 2, rows: rows, size: TableSize.min),
      ],
    );
  }

  void _unregister() {
    final scope = _registeredScope;
    if (scope != null) {
      for (final hk in _closeHotkeys) {
        scope.unregisterShortcut(hk);
      }
      _registeredScope = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final sections = <Widget>[];

    if (widget.hotkeys.isNotEmpty) {
      sections.add(
        _section(
          context,
          heading: 'Screen',
          rows: [
            for (final hk in widget.hotkeys) [hk.describe(), hk.label ?? ''],
          ],
        ),
      );
    }

    if (widget.focusedBindings.isNotEmpty) {
      sections.add(
        _section(
          context,
          heading: 'Focused control',
          rows: [
            for (final b in widget.focusedBindings)
              [b.hotkey.describe(), b.description],
          ],
        ),
      );
    }

    if (widget.includeNavigation) {
      sections.add(
        _section(
          context,
          heading: 'Navigation',
          rows: const [
            ['[Tab] / [Shift+Tab]', 'Next / previous control'],
            ['[↑] [↓] [←] [→]', 'Move inside or between controls'],
            ['[Enter] / [Space]', 'Activate or toggle'],
            ['[Esc]', 'Back / close dialog'],
          ],
        ),
      );
    }

    if (widget.globalHotkeys.isNotEmpty) {
      sections.add(
        _section(
          context,
          heading: 'Global',
          rows: [
            for (final hk in widget.globalHotkeys)
              [hk.describe(), hk.label ?? ''],
          ],
        ),
      );
    }

    return Dialog(
      maxHeight: (context.height - 2).clamp(8, 28),
      maxWidth: (context.width - 4).clamp(24, 68),
      padding: const EdgeInsets.symmetric(horizontal: 1),
      title: widget.title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: ScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                spacing: 1,
                children: sections,
              ),
            ),
          ),
          Divider(style: theme.border),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Button.text('Close', autofocus: true, onActivate: _close),
            ],
          ),
        ],
      ),
    );
  }
}
