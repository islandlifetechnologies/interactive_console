import '../framework/build_context.dart';
import '../framework/inherited_widget.dart';
import '../framework/widget.dart';
import '../input/hotkey.dart';
import '../input/key_event.dart';
import 'focus_node.dart';

/// Signature for scope-level traversal handlers (Tab, Shift+Tab, arrows).
typedef TraversalHandler = KeyResult Function(
  FocusScopeNode scope,
  KeyEvent event,
);

/// Manages the stack of [FocusScopeNode]s and routes [KeyEvent]s for a
/// [ConsoleBinding].
class FocusManager() {
  /// Optional traversal handler wired in T5.3.
  TraversalHandler? onTraversal;

  final _scopes = <FocusScopeNode>[];

  /// The currently active (topmost) [FocusScopeNode], if any.
  FocusScopeNode? get activeScope => _scopes.isEmpty ? null : _scopes.last;

  /// Unmodifiable view of the scope stack (bottom to top).
  List<FocusScopeNode> get scopes => List<FocusScopeNode>.unmodifiable(_scopes);

  /// Dispatches [event] according to the §2.3.3 priority order:
  /// 1. Topmost modal scope (if any)
  /// 2. Focused [FocusNode] in the active scope
  /// 3. Scope traversal handler (Tab / Shift+Tab / arrow fallthrough)
  /// 4. Active scope's screen/dialog hotkeys
  ///
  /// Returns `true` if handled; `false` allows app-level hotkeys to run.
  bool dispatchKey(KeyEvent event) {
    final scope = activeScope;
    if (scope == null) {
      return false;
    }

    // 1. Focused widget in the active scope.
    final focused = scope.focusedNode;
    if (focused != null && focused.canFocus) {
      final result = focused.onKey?.call(event) ?? KeyResult.ignored;
      if (result == KeyResult.handled) {
        return true;
      }
    }

    // 2. Traversal keys (Tab, Shift+Tab, arrow fallthrough).
    final traversal = onTraversal;
    if (traversal != null && traversal(scope, event) == KeyResult.handled) {
      return true;
    }

    // 3. Screen / Dialog hotkeys on the active scope.
    final hotkeyResult = scope.onScreenHotkey?.call(event) ?? KeyResult.ignored;
    if (hotkeyResult == KeyResult.handled) {
      return true;
    }

    // Modal scopes (dialogs) trap all remaining keys except app-level Ctrl+C.
    if (scope.isModal) {
      final isCtrlC =
          event.ctrl && !event.alt && !event.shift && event.character == 'c';
      return !isCtrlC;
    }

    return false;
  }

  /// Pushes [scope] onto the top of the active stack.
  void pushScope(FocusScopeNode scope) {
    if (_scopes.contains(scope)) {
      _scopes.remove(scope);
    }
    _scopes.add(scope);
  }

  /// Removes [scope] from the stack.
  void removeScope(FocusScopeNode scope) {
    _scopes.remove(scope);
  }
}

/// Holds focus state and registered [FocusNode]s for a single route or dialog.
class FocusScopeNode({
  /// Optional debug label.
  final String? debugLabel,

  /// Whether this scope is modal (traps events from reaching scopes below).
  final bool isModal = false,

  /// Optional hook invoked when the focused node unmounts or becomes disabled.
  var void Function(FocusScopeNode scope)? onFocusedNodeLost,

  /// Optional screen/dialog hotkey handler for this scope.
  var KeyEventHandler? onScreenHotkey,
}) {
  final _listeners = <VoidCallback>[];
  final _nodes = <FocusNode>[];
  final _shortcuts = <Hotkey, void Function()>{};
  FocusNode? _focusedNode;

  /// The currently focused [FocusNode] in this scope, if any.
  FocusNode? get focusedNode => _focusedNode;

  /// Registered [FocusNode]s in this scope.
  List<FocusNode> get nodes => List<FocusNode>.unmodifiable(_nodes);

  /// Registered widget shortcuts (e.g. from `Button.shortcut`) in this scope.
  Map<Hotkey, void Function()> get shortcuts =>
      Map<Hotkey, void Function()>.unmodifiable(_shortcuts);

  /// Registers a listener called when [focusedNode] changes.
  void addListener(VoidCallback listener) {
    if (!_listeners.contains(listener)) {
      _listeners.add(listener);
    }
  }

  /// Called when the currently focused node becomes disabled/unfocusable.
  void handleFocusedNodeDisabled(FocusNode node) {
    if (_focusedNode == node) {
      setFocus(null);
      onFocusedNodeLost?.call(this);
    }
  }

  /// Registers [node] in this scope.
  void register(FocusNode node) {
    if (!_nodes.contains(node)) {
      _nodes.add(node);
      node.attachScope(this);
    }
  }

  /// Registers a widget [shortcut] callback in this scope.
  void registerShortcut(Hotkey hotkey, void Function() callback) {
    _shortcuts[hotkey] = callback;
  }

  /// Removes a previously registered [listener].
  void removeListener(VoidCallback listener) {
    _listeners.remove(listener);
  }

  /// Moves focus to [node] (or clears focus when `null`).
  void setFocus(FocusNode? node) {
    if (node != null && (!_nodes.contains(node) || !node.canFocus)) {
      return;
    }
    if (_focusedNode == node) {
      return;
    }
    final previous = _focusedNode;
    _focusedNode = node;
    previous?.setHasFocus(false);
    node?.setHasFocus(true);
    for (final listener in List<VoidCallback>.of(_listeners)) {
      listener();
    }
  }

  /// Unregisters [node] from this scope.
  void unregister(FocusNode node) {
    if (!_nodes.remove(node)) {
      return;
    }
    final wasFocused = _focusedNode == node;
    if (wasFocused) {
      _focusedNode = null;
      node.setHasFocus(false);
    }
    node.attachScope(null);
    if (wasFocused) {
      onFocusedNodeLost?.call(this);
    }
  }

  /// Unregisters a widget [shortcut] from this scope.
  void unregisterShortcut(Hotkey hotkey) {
    _shortcuts.remove(hotkey);
  }
}

/// Provides a [FocusScopeNode] to descendant widgets and registers it with the
/// enclosing [FocusManager].
class const FocusScope({
  super.key,

  /// The [FocusScopeNode] for this subtree.
  required final FocusScopeNode node,

  required super.child,
}) extends InheritedWidget {
  /// Returns the nearest [FocusScopeNode], or `null` if none exists.
  static FocusScopeNode? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FocusScope>()?.node;

  /// Returns the nearest [FocusScopeNode].
  static FocusScopeNode of(BuildContext context) {
    final node = maybeOf(context);
    if (node == null) {
      throw StateError('No FocusScope found in context.');
    }
    return node;
  }

  @override
  bool updateShouldNotify(FocusScope oldWidget) => node != oldWidget.node;
}

/// Provides [FocusManager] down the widget tree.
class const FocusManagerScope({
  super.key,

  /// The [FocusManager] instance for this app.
  required final FocusManager manager,

  required super.child,
}) extends InheritedWidget {
  /// Returns the nearest [FocusManager], or `null` if none exists.
  static FocusManager? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FocusManagerScope>()?.manager;

  /// Returns the nearest [FocusManager].
  static FocusManager of(BuildContext context) {
    final m = maybeOf(context);
    if (m == null) {
      throw StateError('No FocusManagerScope found in context.');
    }
    return m;
  }

  @override
  bool updateShouldNotify(FocusManagerScope oldWidget) =>
      manager != oldWidget.manager;
}
