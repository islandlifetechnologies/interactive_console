import '../framework/build_context.dart';
import '../framework/widget.dart';
import '../input/key_event.dart';
import 'focus_node.dart';
import 'interactive.dart';

/// A generic [InteractiveStatefulWidget] that delegates key handling and
/// activation to callbacks while participating in focus traversal.
class const Focusable({
  super.autofocus,
  super.enabled,
  super.focusNode,
  super.focusOrder,
  super.key,

  /// Key bindings published to `HelpDialog` and `KeyHint`.
  final List<KeyBinding> keyBindings = const [],

  /// Called when Enter or Space activates this widget.
  final VoidCallback? onActivate,

  /// Called when focus changes.
  final void Function(bool focused)? onFocusChange,

  /// Optional custom key handler.
  final KeyEventHandler? onKey,

  /// The child widget wrapped by this focusable region.
  required final Widget child,
}) extends InteractiveStatefulWidget {
  @override
  State createState() => _FocusableState();
}

class _FocusableState()
    extends State<Focusable>
    with InteractiveProvider<Focusable> {
  @override
  List<KeyBinding> get keyBindings => widget.keyBindings;

  @override
  KeyResult handleKey(KeyEvent event) {
    final custom = widget.onKey;
    if (custom != null && custom(event) == KeyResult.handled) {
      return KeyResult.handled;
    }
    return super.handleKey(event);
  }

  @override
  void onActivate() {
    widget.onActivate?.call();
  }

  @override
  void onFocusChanged(bool focused) {
    widget.onFocusChange?.call(focused);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
