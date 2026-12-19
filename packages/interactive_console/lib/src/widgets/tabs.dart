import 'package:meta/meta.dart';

import '../focus/focus_node.dart';
import '../focus/interactive.dart';
import '../framework/build_context.dart';
import '../framework/widget.dart';
import '../input/hotkey.dart';
import '../input/key_event.dart';
import '../input/logical_key.dart';
import '../theme/theme.dart';
import 'basic.dart';
import 'divider.dart';
import 'flex.dart';
import 'text.dart';

/// A single tab entry with a [label] and [child] content.
@immutable
class const Tab({
  /// The content displayed when this tab is selected.
  required final Widget child,

  /// The label shown in the tab bar.
  required final String label,
}) {}

/// Controls the active tab index of a [Tabs] widget.
class TabController({
  /// Initial active tab index.
  // ignore: use_declaring_parameters
  int initialIndex = 0,
}) {
  this : _index = initialIndex < 0 ? 0 : initialIndex;

  final _listeners = <VoidCallback>[];
  var _disposed = false;
  int _index;

  /// Currently selected tab index.
  int get index => _index;

  /// Registers a listener called when [index] changes.
  void addListener(VoidCallback listener) {
    if (!_disposed && !_listeners.contains(listener)) {
      _listeners.add(listener);
    }
  }

  /// Releases listeners.
  void dispose() {
    _disposed = true;
    _listeners.clear();
  }

  /// Removes a previously registered [listener].
  void removeListener(VoidCallback listener) {
    _listeners.remove(listener);
  }

  /// Selects [nextIndex].
  void select(int nextIndex) {
    if (nextIndex < 0 || nextIndex == _index) {
      return;
    }
    _index = nextIndex;
    for (final listener in List<VoidCallback>.of(_listeners)) {
      listener();
    }
  }
}

/// An interactive tabbed container where `←`/`→` switch tabs and only the
/// active tab's child is mounted.
class Tabs({
  super.autofocus,

  /// Optional controller for reading/updating the active tab index.
  final TabController? controller,

  bool? enabled,
  super.focusNode,
  super.focusOrder,

  /// Initial active tab index when [controller] is not provided.
  final int initialIndex = 0,

  super.key,

  /// Called when the selected tab index changes.
  final void Function(int index)? onChanged,

  /// The list of tabs to display.
  required final List<Tab> tabs,
}) extends InteractiveStatefulWidget {
  this : super(enabled: (enabled ?? true) && tabs.isNotEmpty);
  @override
  State createState() => _TabsState();
}

class _TabsState() extends State<Tabs> with InteractiveProvider<Tabs> {
  TabController? _ownedController;

  @override
  void initState() {
    if (widget.controller == null) {
      _ownedController = TabController(initialIndex: widget.initialIndex);
    }
    _controller.addListener(_onTabChanged);
    super.initState();
  }

  @override
  void didUpdateWidget(Tabs oldWidget) {
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller?.removeListener(_onTabChanged);
      if (widget.controller != null) {
        _ownedController?.dispose();
        _ownedController = null;
      } else {
        _ownedController = TabController(initialIndex: widget.initialIndex);
      }
      _controller.addListener(_onTabChanged);
    }
    super.didUpdateWidget(oldWidget);
  }

  @override
  void dispose() {
    _controller.removeListener(_onTabChanged);
    _ownedController?.dispose();
    _ownedController = null;
    super.dispose();
  }

  @override
  bool get canFocus => super.canFocus && widget.tabs.isNotEmpty;

  @override
  List<KeyBinding> get keyBindings => const [
    KeyBinding(
      description: 'Previous tab',
      hotkey: Hotkey(key: LogicalKey.arrowLeft),
    ),
    KeyBinding(
      description: 'Next tab',
      hotkey: Hotkey(key: LogicalKey.arrowRight),
    ),
  ];

  TabController get _controller => widget.controller ?? _ownedController!;

  int get _safeIndex => widget.tabs.isEmpty
      ? 0
      : _controller.index.clamp(0, widget.tabs.length - 1);

  @override
  KeyResult handleKey(KeyEvent event) {
    if (event.ctrl || event.alt || event.shift || widget.tabs.isEmpty) {
      return KeyResult.ignored;
    }
    final current = _safeIndex;
    switch (event.key) {
      case LogicalKey.arrowLeft:
        if (current <= 0) {
          return KeyResult.ignored;
        }
        _selectTab(current - 1);
        return KeyResult.handled;
      case LogicalKey.arrowRight:
        if (current >= widget.tabs.length - 1) {
          return KeyResult.ignored;
        }
        _selectTab(current + 1);
        return KeyResult.handled;
      case LogicalKey.home:
        _selectTab(0);
        return KeyResult.handled;
      case LogicalKey.end:
        _selectTab(widget.tabs.length - 1);
        return KeyResult.handled;
      case LogicalKey.enter:
      case LogicalKey.space:
        return KeyResult.handled;
      default:
        return KeyResult.ignored;
    }
  }

  void _onTabChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _selectTab(int next) {
    final clamped = next.clamp(0, widget.tabs.length - 1);
    if (clamped == _safeIndex) {
      return;
    }
    _controller.select(clamped);
    widget.onChanged?.call(clamped);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    if (widget.tabs.isEmpty) {
      return const SizedBox.shrink();
    }
    final activeIdx = _safeIndex;

    final tabLabels = <Widget>[];
    for (var i = 0; i < widget.tabs.length; i++) {
      final isActive = i == activeIdx;
      final style = isActive
          ? (hasFocus
                ? theme.focus
                : theme.accent.copyWith(bold: true, underline: true))
          : theme.muted;

      Widget pill = Text(' ${widget.tabs[i].label} ', style: style);
      if (style.background != null) {
        pill = ColoredBox(color: style.background!, child: pill);
      }
      tabLabels.add(pill);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(spacing: 1, children: tabLabels),
        Divider(style: theme.border),
        Expanded(child: widget.tabs[activeIdx].child),
      ],
    );
  }
}
