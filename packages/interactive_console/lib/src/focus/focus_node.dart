import '../foundation/geometry.dart';
import '../framework/widget.dart';
import '../input/key_event.dart';
import 'focus_scope.dart';

/// Result of handling a [KeyEvent].
enum KeyResult {
  /// The event was consumed and should not propagate further.
  handled,

  /// The event was not handled and should propagate to the next layer.
  ignored,
}

/// Callback for handling a [KeyEvent] on a [FocusNode] or scope layer.
typedef KeyEventHandler = KeyResult Function(KeyEvent event);

/// A handle representing a focusable object within a [FocusScopeNode].
class FocusNode({
  /// Optional label for debugging.
  final String? debugLabel,

  /// Optional key handler (used by tests or `InteractiveProvider`).
  var KeyEventHandler? onKey,
}) {
  final _listeners = <VoidCallback>[];

  var _canFocus = true;
  var _disposed = false;
  int? _focusOrder;
  Rect _focusRect = Rect.zero;
  var _hasFocus = false;
  Object? _interactive;
  FocusScopeNode? _scope;

  /// Whether this node is currently eligible to receive focus.
  bool get canFocus => !_disposed && _canFocus;

  /// Explicit traversal priority within the scope, if any.
  int? get focusOrder => _focusOrder;

  /// Painted rectangle from the last frame, used for reading-order traversal
  /// and directional arrow fallthrough.
  Rect get focusRect => _focusRect;

  /// Whether this node currently has focus in its [FocusScopeNode].
  bool get hasFocus => _hasFocus;

  /// The [InteractiveWidget] bound to this node, if any.
  Object? get interactive => _interactive;

  /// Whether [dispose] has been called.
  bool get isDisposed => _disposed;

  /// The [FocusScopeNode] this node is currently attached to, if any.
  FocusScopeNode? get scope => _scope;

  /// Registers a listener called when [hasFocus] changes.
  void addListener(VoidCallback listener) {
    if (!_disposed && !_listeners.contains(listener)) {
      _listeners.add(listener);
    }
  }

  /// Binds the owning [InteractiveWidget] to this node.
  void attachInteractive(Object? target) {
    _interactive = target;
  }

  /// Attaches this node to [scope] (internal to [FocusScopeNode]).
  void attachScope(FocusScopeNode? scope) {
    _scope = scope;
  }

  /// Detaches from any scope and clears listeners.
  void dispose() {
    if (_disposed) {
      return;
    }
    _scope?.unregister(this);
    _scope = null;
    _listeners.clear();
    _hasFocus = false;
    _disposed = true;
  }

  /// Removes a previously registered [listener].
  void removeListener(VoidCallback listener) {
    _listeners.remove(listener);
  }

  /// Requests focus for this node in its enclosing [FocusScopeNode].
  void requestFocus() {
    if (!canFocus) {
      return;
    }
    _scope?.setFocus(this);
  }

  /// Updates [hasFocus] and notifies listeners (internal to [FocusScopeNode]).
  void setHasFocus(bool value) {
    if (_hasFocus == value) {
      return;
    }
    _hasFocus = value;
    for (final listener in List<VoidCallback>.of(_listeners)) {
      listener();
    }
  }

  /// Removes focus from this node if it currently has it.
  void unfocus() {
    if (_hasFocus) {
      _scope?.setFocus(null);
    }
  }

  /// Updates eligibility and layout metadata (called by `InteractiveProvider`).
  void updateMetadata({
    required bool canFocus,
    int? focusOrder,
    Rect? focusRect,
  }) {
    _canFocus = canFocus;
    _focusOrder = focusOrder;
    if (focusRect != null) {
      _focusRect = focusRect;
    }
    if (!_canFocus && _hasFocus) {
      _scope?.handleFocusedNodeDisabled(this);
    }
  }
}
