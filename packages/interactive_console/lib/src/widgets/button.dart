import 'package:meta/meta.dart';

import '../focus/focus_node.dart';
import '../focus/focus_scope.dart';
import '../focus/interactive.dart';
import '../foundation/key.dart';
import '../framework/build_context.dart';
import '../framework/widget.dart';
import '../input/hotkey.dart';
import '../rendering/text_style.dart';
import '../theme/theme.dart';
import 'basic.dart';
import 'flex.dart';
import 'text.dart';

/// Visual styling for a [Button].
@immutable
class const ButtonStyle({
  /// Style when disabled.
  final TextStyle? disabled,

  /// Style when focused.
  final TextStyle? focused,

  /// Style when enabled and unfocused.
  final TextStyle? normal,

  /// Leading bracket string (default `'[ '`).
  final String prefix = '[ ',

  /// Trailing bracket string (default `' ]'`).
  final String suffix = ' ]',
}) {
  @override
  int get hashCode => Object.hash(normal, focused, disabled, prefix, suffix);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ButtonStyle &&
          normal == other.normal &&
          focused == other.focused &&
          disabled == other.disabled &&
          prefix == other.prefix &&
          suffix == other.suffix;
}

/// An interactive button activated with `Enter` or `Space`, or an optional
/// [shortcut] hotkey.
class const Button({
  super.autofocus,
  bool? enabled,
  super.focusNode,
  super.focusOrder,
  super.key,

  /// Callback invoked when the button is activated.
  ///
  /// When `null`, the button is disabled and skipped by keyboard traversal.
  final VoidCallback? onActivate,

  /// Optional hotkey registered with the enclosing `Screen` or `Dialog`.
  final Hotkey? shortcut,

  /// Optional visual style overrides.
  final ButtonStyle? style,

  /// The label or content displayed inside the button brackets.
  required final Widget child,
}) extends InteractiveStatefulWidget {
  this : super(enabled: (enabled ?? true) && onActivate != null);

  /// Creates a [Button] with a plain-text [label].
  Button.text(
    String label, {
    bool autofocus = false,
    bool? enabled,
    FocusNode? focusNode,
    int? focusOrder,
    Key? key,
    VoidCallback? onActivate,
    Hotkey? shortcut,
    ButtonStyle? style,
  }) : this(
         autofocus: autofocus,
         child: Text(label),
         enabled: enabled,
         focusNode: focusNode,
         focusOrder: focusOrder,
         key: key,
         onActivate: onActivate,
         shortcut: shortcut,
         style: style,
       );

  @override
  State createState() => _ButtonState();
}

class _ButtonState() extends State<Button> with InteractiveProvider<Button> {
  Hotkey? _registeredShortcut;
  FocusScopeNode? _shortcutScope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncShortcut();
  }

  @override
  void didUpdateWidget(Button oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncShortcut();
  }

  @override
  void dispose() {
    _unregisterShortcut();
    super.dispose();
  }

  @override
  List<KeyBinding> get keyBindings => const [
    KeyBinding(description: 'Activate', hotkey: Hotkey.enter),
    KeyBinding(description: 'Activate', hotkey: Hotkey.space),
  ];

  @override
  void onActivate() {
    if (canFocus) {
      widget.onActivate?.call();
    }
  }

  void _syncShortcut() {
    final scope = FocusScope.maybeOf(context);
    final shortcut = canFocus ? widget.shortcut : null;
    if (_shortcutScope == scope && _registeredShortcut == shortcut) {
      if (shortcut != null && scope != null) {
        scope.registerShortcut(shortcut, onActivate);
      }
      return;
    }
    _unregisterShortcut();
    if (scope != null && shortcut != null) {
      scope.registerShortcut(shortcut, onActivate);
      _shortcutScope = scope;
      _registeredShortcut = shortcut;
    }
  }

  void _unregisterShortcut() {
    if (_shortcutScope != null && _registeredShortcut != null) {
      _shortcutScope!.unregisterShortcut(_registeredShortcut!);
    }
    _shortcutScope = null;
    _registeredShortcut = null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final btnStyle = widget.style ?? const ButtonStyle();

    final TextStyle effectiveStyle;
    if (!canFocus) {
      effectiveStyle = theme.disabled.merge(btnStyle.disabled);
    } else if (hasFocus) {
      effectiveStyle = theme.focus.merge(btnStyle.focused);
    } else {
      effectiveStyle = theme.button.merge(btnStyle.normal);
    }

    Widget content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [Text(btnStyle.prefix), widget.child, Text(btnStyle.suffix)],
    );

    content = DefaultTextStyle(style: effectiveStyle, child: content);
    if (effectiveStyle.background != null) {
      content = ColoredBox(color: effectiveStyle.background!, child: content);
    }
    return content;
  }
}
