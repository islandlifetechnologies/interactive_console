import '../focus/focus_node.dart';
import '../focus/focus_scope.dart';
import '../focus/traversal.dart';
import '../framework/build_context.dart';
import '../framework/inherited_widget.dart';
import '../framework/widget.dart';
import '../input/hotkey.dart';
import '../input/key_event.dart';
import '../input/logical_key.dart';
import 'help_dialog.dart';

/// Public interface of a mounted [Screen], accessible via [Screen.of].
abstract interface class const ScreenController() {
  /// Whether pressing `Esc` pops this screen when not overridden in `hotkeys`.
  bool get canPop;

  /// All hotkeys currently active on this screen (excluding `null`-disabled
  /// entries), suitable for `HotkeyBar` and `HelpDialog`.
  List<Hotkey> get effectiveHotkeys;

  /// The [FocusScopeNode] owned by this screen.
  FocusScopeNode get focusScope;

  /// Optional screen title.
  String? get title;

  /// Opens the screen's `HelpDialog` (wired in T7.8).
  void showHelp();
}

/// The root container for an interactive console page, owning a route
/// [FocusScopeNode] and a map of [hotkeys].
class const Screen({
  /// Whether `Esc` pops this screen from the `Navigator` when [hotkeys] does
  /// not explicitly contain [Hotkey.escape].
  final bool canPop = true,

  /// Hotkeys that open the screen's `HelpDialog` when [showHelp] is `true` and
  /// not overridden in [hotkeys].
  final List<Hotkey> helpHotkeys = const [
    Hotkey.char('?'),
    Hotkey(key: LogicalKey.f1),
  ],

  /// Mapping of [Hotkey] to callback.
  ///
  /// An explicit `null` value consumes the key and does nothing (useful to
  /// disable default `Esc` pop or `?` help).
  final Map<Hotkey, HotkeyCallback?> hotkeys = const {},

  super.key,

  /// Whether [helpHotkeys] open `HelpDialog` automatically.
  final bool showHelp = true,

  /// Optional title for this screen.
  final String? title,

  /// The content of this screen.
  required final Widget child,
}) extends StatefulWidget {
  /// Hook wired by `Navigator` (T6.2) to perform `maybePop`.
  static bool Function(BuildContext context)? onMaybePop;

  /// Hook wired by `HelpDialog` (T7.8) to open the help dialog.
  static void Function(BuildContext context, ScreenController screen)?
  onShowHelp;

  /// Returns the nearest [ScreenController], or `null` if none exists.
  static ScreenController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ScreenScope>()?.controller;

  /// Returns the nearest [ScreenController].
  static ScreenController of(BuildContext context) {
    final controller = maybeOf(context);
    if (controller == null) {
      throw StateError('No Screen found in context.');
    }
    return controller;
  }

  @override
  State createState() => _ScreenState();
}

class const _ScreenScope({
  required final ScreenController controller,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_ScreenScope oldWidget) =>
      controller != oldWidget.controller;
}

class _ScreenState() extends State<Screen> implements ScreenController {
  late final FocusScopeNode _scope;
  FocusManager? _focusManager;

  @override
  void initState() {
    super.initState();
    Screen.onShowHelp ??= showScreenHelpDialog;
    _scope = FocusScopeNode(
      debugLabel: widget.title ?? 'Screen',
      onFocusedNodeLost: handleFocusedNodeLost,
      onScreenHotkey: _handleHotkey,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final manager = FocusManagerScope.maybeOf(context);
    if (_focusManager != manager) {
      _focusManager?.removeScope(_scope);
      _focusManager = manager;
      manager?.pushScope(_scope);
    }
  }

  @override
  void dispose() {
    _focusManager?.removeScope(_scope);
    _focusManager = null;
    super.dispose();
  }

  @override
  bool get canPop => widget.canPop;

  @override
  List<Hotkey> get effectiveHotkeys {
    final list = <Hotkey>[];
    for (final entry in widget.hotkeys.entries) {
      if (entry.value != null) {
        list.add(entry.key);
      }
    }
    for (final shortcut in _scope.shortcuts.keys) {
      if (!widget.hotkeys.containsKey(shortcut)) {
        list.add(shortcut);
      }
    }
    if (widget.canPop && !widget.hotkeys.containsKey(Hotkey.escape)) {
      list.add(const Hotkey(key: LogicalKey.escape, label: 'Back'));
    }
    if (widget.showHelp) {
      for (final hk in widget.helpHotkeys) {
        if (!widget.hotkeys.containsKey(hk)) {
          list.add(
            Hotkey(
              alt: hk.alt,
              character: hk.character,
              ctrl: hk.ctrl,
              key: hk.key,
              label: hk.label ?? 'Help',
              shift: hk.shift,
            ),
          );
          break;
        }
      }
    }
    return list;
  }

  @override
  FocusScopeNode get focusScope => _scope;

  @override
  String? get title => widget.title;

  @override
  void showHelp() {
    Screen.onShowHelp?.call(context, this);
  }

  KeyResult _handleHotkey(KeyEvent event) {
    // 1. Explicit Screen.hotkeys map (including explicit null entries).
    for (final entry in widget.hotkeys.entries) {
      if (entry.key.matches(event)) {
        entry.value?.call();
        return KeyResult.handled;
      }
    }

    // 2. Registered Button / widget shortcuts in this screen's scope.
    for (final entry in _scope.shortcuts.entries) {
      if (entry.key.matches(event)) {
        entry.value();
        return KeyResult.handled;
      }
    }

    // 3. Implicit Esc -> pop when canPop is true and not in hotkeys.
    if (event.key == LogicalKey.escape &&
        !event.ctrl &&
        !event.alt &&
        !event.shift) {
      if (widget.canPop) {
        final popped = Screen.onMaybePop?.call(context) ?? false;
        return popped ? KeyResult.handled : KeyResult.ignored;
      }
      return KeyResult.ignored;
    }

    // 4. Help hotkeys when showHelp is true and not in hotkeys.
    if (widget.showHelp) {
      for (final hk in widget.helpHotkeys) {
        if (hk.matches(event)) {
          showHelp();
          return KeyResult.handled;
        }
      }
    }

    return KeyResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return FocusScope(
      node: _scope,
      child: _ScreenScope(controller: this, child: widget.child),
    );
  }
}
