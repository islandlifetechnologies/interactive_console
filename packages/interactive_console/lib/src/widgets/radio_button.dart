import '../focus/interactive.dart';
import '../framework/build_context.dart';
import '../framework/widget.dart';
import '../input/hotkey.dart';
import '../theme/theme.dart';
import 'basic.dart';
import 'flex.dart';
import 'text.dart';

/// A standalone interactive radio button rendering `(•)` or `( )`.
class const RadioButton<T>({
  super.autofocus,
  bool? enabled,
  super.focusNode,
  super.focusOrder,

  /// Currently selected value of the radio group.
  required final T? groupValue,

  super.key,

  /// Optional label widget displayed to the right of the radio indicator.
  final Widget? label,

  /// Called with [value] when the user selects this radio button.
  ///
  /// When `null`, the radio button is disabled.
  final void Function(T value)? onChanged,

  /// The value represented by this radio button.
  required final T value,
}) extends InteractiveStatefulWidget {
  this : super(enabled: (enabled ?? true) && onChanged != null);
  @override
  State createState() => _RadioButtonState<T>();
}

class _RadioButtonState<T>()
    extends State<RadioButton<T>>
    with InteractiveProvider<RadioButton<T>> {
  @override
  List<KeyBinding> get keyBindings => const [
    KeyBinding(description: 'Select', hotkey: Hotkey.space),
    KeyBinding(description: 'Select', hotkey: Hotkey.enter),
  ];

  @override
  void onActivate() {
    if (!canFocus) {
      return;
    }
    widget.onChanged?.call(widget.value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final selected = widget.value == widget.groupValue;
    final unicode = context.capabilities.supportsUnicode;
    final indicator = selected ? (unicode ? '(•)' : '(*)') : '( )';

    final indicatorStyle = !canFocus
        ? theme.disabled
        : (selected ? theme.accent : theme.muted);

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
