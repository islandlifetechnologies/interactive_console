import 'dart:math' as math;

import '../focus/focus_node.dart';
import '../focus/interactive.dart';
import '../foundation/geometry.dart';
import '../framework/build_context.dart';
import '../framework/element.dart';
import '../framework/render_widget.dart';
import '../framework/widget.dart';
import '../input/hotkey.dart';
import '../input/key_event.dart';
import '../input/logical_key.dart';
import '../rendering/text_style.dart';
import '../theme/theme.dart';

/// Controls the scroll offset of a [ScrollView].
class ScrollController({
  /// Initial vertical scroll offset in rows.
  final int initialOffset = 0,
}) {
  this : _offset = initialOffset < 0 ? 0 : initialOffset;

  final _listeners = <VoidCallback>[];
  var _contentHeight = 0;
  var _disposed = false;
  int _offset;
  var _viewportHeight = 0;

  /// Whether the content overflows the viewport.
  bool get canScroll => maxOffset > 0;

  /// Total height of the scrollable content in rows.
  int get contentHeight => _contentHeight;

  /// Maximum valid scroll offset (`max(0, contentHeight - viewportHeight)`).
  int get maxOffset => math.max(0, _contentHeight - _viewportHeight);

  /// Current scroll offset in rows from the top.
  int get offset => _offset;

  /// Height of the visible viewport in rows.
  int get viewportHeight => _viewportHeight;

  /// Registers a listener invoked when [offset] changes.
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

  /// Adjusts [offset] minimally so the range `[itemTop, itemTop + itemHeight)`
  /// is visible within the viewport.
  void ensureVisible({int itemHeight = 1, required int itemTop}) {
    if (_viewportHeight <= 0) {
      return;
    }
    if (itemTop < _offset) {
      jumpTo(itemTop);
    } else if (itemTop + itemHeight > _offset + _viewportHeight) {
      jumpTo(itemTop + itemHeight - _viewportHeight);
    }
  }

  /// Sets [offset] clamped to `[0, maxOffset]`.
  void jumpTo(int target) {
    final clamped = target.clamp(0, maxOffset);
    if (clamped == _offset) {
      return;
    }
    _offset = clamped;
    for (final listener in List<VoidCallback>.of(_listeners)) {
      listener();
    }
  }

  /// Removes a previously registered [listener].
  void removeListener(VoidCallback listener) {
    _listeners.remove(listener);
  }

  /// Scrolls by [delta] rows (positive = down, negative = up).
  void scrollBy(int delta) => jumpTo(_offset + delta);

  void _updateMetrics({
    required int contentHeight,
    required int viewportHeight,
  }) {
    _contentHeight = contentHeight;
    _viewportHeight = viewportHeight;
    if (_offset > maxOffset) {
      _offset = maxOffset;
    }
  }
}

/// Vertically scrolls a single [child] that may be taller than the viewport.
class const ScrollView({
  super.autofocus,

  /// Optional controller for reading/updating the scroll offset.
  final ScrollController? controller,

  super.enabled,
  super.focusNode,
  super.focusOrder,
  super.key,

  /// Whether to render a 1-column scrollbar on the right edge when overflowing.
  final bool showScrollbar = true,

  /// The scrollable content.
  required final Widget child,
}) extends InteractiveStatefulWidget {
  @override
  State createState() => _ScrollViewState();
}

class _ScrollViewState()
    extends State<ScrollView>
    with InteractiveProvider<ScrollView> {
  static var _ensureVisibleHookInstalled = false;

  ScrollController? _ownedController;

  @override
  void initState() {
    if (!_ensureVisibleHookInstalled) {
      _ensureVisibleHookInstalled = true;
      InteractiveProvider.onEnsureVisible = _ensureScrollViewVisible;
    }
    if (widget.controller == null) {
      _ownedController = ScrollController()..addListener(_onScrollChanged);
    } else {
      widget.controller!.addListener(_onScrollChanged);
    }
    super.initState();
  }

  @override
  void didUpdateWidget(ScrollView oldWidget) {
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller?.removeListener(_onScrollChanged);
      if (widget.controller != null) {
        _ownedController?.dispose();
        _ownedController = null;
        widget.controller!.addListener(_onScrollChanged);
      } else {
        _ownedController = ScrollController()..addListener(_onScrollChanged);
      }
    }
    super.didUpdateWidget(oldWidget);
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onScrollChanged);
    _ownedController?.dispose();
    _ownedController = null;
    super.dispose();
  }

  @override
  bool get canFocus => super.canFocus && _controller.canScroll;

  @override
  List<KeyBinding> get keyBindings => const [
    KeyBinding(
      description: 'Scroll up',
      hotkey: Hotkey(key: LogicalKey.arrowUp),
    ),
    KeyBinding(
      description: 'Scroll down',
      hotkey: Hotkey(key: LogicalKey.arrowDown),
    ),
    KeyBinding(
      description: 'Page up',
      hotkey: Hotkey(key: LogicalKey.pageUp),
    ),
    KeyBinding(
      description: 'Page down',
      hotkey: Hotkey(key: LogicalKey.pageDown),
    ),
    KeyBinding(
      description: 'Top',
      hotkey: Hotkey(key: LogicalKey.home),
    ),
    KeyBinding(
      description: 'Bottom',
      hotkey: Hotkey(key: LogicalKey.end),
    ),
  ];

  ScrollController get _controller => widget.controller ?? _ownedController!;

  @override
  KeyResult handleKey(KeyEvent event) {
    if (event.ctrl || event.alt || event.shift) {
      return KeyResult.ignored;
    }
    final c = _controller;
    final page = math.max(1, c.viewportHeight - 1);
    switch (event.key) {
      case LogicalKey.arrowUp:
        if (c.offset <= 0) {
          return KeyResult.ignored;
        }
        c.scrollBy(-1);
        return KeyResult.handled;
      case LogicalKey.arrowDown:
        if (c.offset >= c.maxOffset) {
          return KeyResult.ignored;
        }
        c.scrollBy(1);
        return KeyResult.handled;
      case LogicalKey.pageUp:
        c.scrollBy(-page);
        return KeyResult.handled;
      case LogicalKey.pageDown:
        c.scrollBy(page);
        return KeyResult.handled;
      case LogicalKey.home:
        c.jumpTo(0);
        return KeyResult.handled;
      case LogicalKey.end:
        c.jumpTo(c.maxOffset);
        return KeyResult.handled;
      default:
        return KeyResult.ignored;
    }
  }

  void _onMetricsUpdated() {
    // ignore: invalid_use_of_internal_member
    syncFocusRect();
  }

  void _onScrollChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return _ScrollViewport(
      controller: _controller,
      onMetricsUpdated: _onMetricsUpdated,
      scrollbarStyle: theme.border,
      showScrollbar: widget.showScrollbar,
      thumbStyle: hasFocus ? theme.accent : theme.muted,
      child: widget.child,
    );
  }
}

void _ensureScrollViewVisible(Element target, Rect rect) {
  final scrollState = target.findAncestorStateOfType<_ScrollViewState>();
  if (scrollState == null || !scrollState.mounted) {
    return;
  }
  final scrollElem = scrollState.context as Element;
  final relativeTop =
      rect.top - scrollElem.line + scrollState._controller.offset;
  scrollState._controller.ensureVisible(
    itemHeight: math.max(1, rect.height),
    itemTop: relativeTop,
  );
}

class const _ScrollViewport({
  required final ScrollController controller,
  required final VoidCallback onMetricsUpdated,
  required final TextStyle scrollbarStyle,
  required final bool showScrollbar,
  required final TextStyle thumbStyle,
  required Widget super.child,
}) extends SingleChildRenderWidget {
  @override
  Size layout(BoxConstraints constraints, RenderLayoutContext context) {
    final child = context.child;
    if (child == null) {
      controller._updateMetrics(contentHeight: 0, viewportHeight: 0);
      return constraints.smallest;
    }

    final maxW = constraints.hasBoundedWidth ? constraints.maxWidth : infinity;
    final maxH = constraints.hasBoundedHeight
        ? constraints.maxHeight
        : infinity;

    // First lay out assuming full width to see if scrollbar is needed.
    var childConstraints = BoxConstraints(
      maxHeight: infinity,
      maxWidth: maxW,
      minHeight: 0,
      minWidth: constraints.minWidth,
    );
    var childSize = context.layoutChild(child, childConstraints);
    final viewportH = maxH < infinity
        ? constraints.constrainHeight(math.min(childSize.height, maxH))
        : childSize.height;

    final needsScrollbar =
        showScrollbar && childSize.height > viewportH && maxW > 1;
    if (needsScrollbar && maxW < infinity) {
      childConstraints = BoxConstraints(
        maxHeight: infinity,
        maxWidth: maxW - 1,
        minHeight: 0,
        minWidth: math.max(0, constraints.minWidth - 1),
      );
      childSize = context.layoutChild(child, childConstraints);
    }

    controller._updateMetrics(
      contentHeight: childSize.height,
      viewportHeight: viewportH,
    );
    onMetricsUpdated();

    final resolvedW = needsScrollbar && maxW < infinity
        ? maxW
        : constraints.constrainWidth(childSize.width);
    return constraints.constrain(Size(resolvedW, viewportH));
  }

  @override
  void paint(PaintContext context) {
    final size = context.element.size;
    final child = context.child;
    if (child == null || size.isEmpty) {
      return;
    }

    final hasBar = showScrollbar && controller.canScroll && size.width > 1;
    final contentW = hasBar ? size.width - 1 : size.width;
    final clipBounds = Rect.fromLTWH(
      height: size.height,
      left: 0,
      top: 0,
      width: contentW,
    );

    context.paintChild(
      child,
      Offset(0, -controller.offset),
      bounds: clipBounds,
    );

    if (hasBar) {
      _paintScrollbar(context, size);
    }
  }

  void _paintScrollbar(PaintContext context, Size size) {
    final barX = size.width - 1;
    final total = controller.contentHeight;
    final visible = size.height;
    final thumbHeight = math.max(1, (visible * visible) ~/ total);
    final maxThumbTop = math.max(0, visible - thumbHeight);
    final thumbTop = controller.maxOffset > 0
        ? (controller.offset * maxThumbTop) ~/ controller.maxOffset
        : 0;

    final unicode = context.element.capabilities.supportsUnicode;
    final trackChar = unicode ? '│' : '|';
    final thumbChar = unicode ? '▐' : '#';

    for (var y = 0; y < visible; y++) {
      final isThumb = y >= thumbTop && y < thumbTop + thumbHeight;
      context.canvas.drawText(
        offset: Offset(barX, y),
        style: isThumb ? thumbStyle : scrollbarStyle,
        text: isThumb ? thumbChar : trackChar,
      );
    }
  }
}
