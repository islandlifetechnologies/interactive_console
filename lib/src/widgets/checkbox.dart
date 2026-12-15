import '../focus/interactive.dart';
import '../framework/build_context.dart';
import '../framework/widget.dart';
import '../input/hotkey.dart';
import '../theme/theme.dart';
import 'basic.dart';
import 'flex.dart';
import 'text.dart';

/// A standalone interactive checkbox rendering `[x]`, `[ ]`, or `[-]`.
class const Checkbox({
  super.autofocus,
  bool? enabled,
  super.focusNode,
  super.focusOrder,
  super.key,

  /// Optional label widget displayed to the right of the checkbox indicator.
  final Widget? label,

  /// Called when the user toggles the checkbox.
  ///
  /// When `null`, the checkbox is disabled.
  final void Function(bool? value)? onChanged,

  /// Whether `null` is a valid third state (`false -> true -> null -> false`).
  final bool tristate = false,

  /// Current checked state (`true`, `false`, or `null` when [tristate]).
  required final bool? value,
}) extends InteractiveStatefulWidget {
  this
    : assert(tristate || value != null, 'value cannot be null unless tristate'),
      super(enabled: (enabled ?? true) && onChanged != null);
  @override
  State createState() => _CheckboxState();
}

class _CheckboxState()
    extends State<Checkbox>
    with InteractiveProvider<Checkbox> {
  @override
  List<KeyBinding> get keyBindings => const [
    KeyBinding(description: 'Toggle', hotkey: Hotkey.space),
    KeyBinding(description: 'Toggle', hotkey: Hotkey.enter),
  ];

  @override
  void onActivate() {
    final cb = widget.onChanged;
    if (!canFocus || cb == null) {
      return;
    }
    if (!widget.tristate) {
      cb(!(widget.value ?? false));
      return;
    }
    final next = switch (widget.value) {
      false => true,
      true => null,
      null => false,
    };
    cb(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final indicator = switch (widget.value) {
      true => '[x]',
      false => '[ ]',
      null => '[-]',
    };

    final indicatorStyle = !canFocus
        ? theme.disabled
        : (widget.value == true
              ? theme.success
              : (widget.value == null ? theme.accent : theme.muted));

    Widget row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(indicator, style: hasFocus ? theme.focus : indicatorStyle),
        if (widget.label != null) ...[const Text(' '), widget.label!],
      ],
    );

    if (hasFocus) {
      row = DefaultTextStyle(
        style: theme.focus,
        child: ColoredBox(color: theme.focus.background!, child: row),
      );
    } else if (!canFocus) {
      row = DefaultTextStyle(style: theme.disabled, child: row);
    }
    return row;
  }
}
