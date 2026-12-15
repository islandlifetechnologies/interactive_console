import 'dart:math' as math;

import '../focus/focus_node.dart';
import '../focus/interactive.dart';
import '../foundation/geometry.dart';
import '../foundation/key.dart';
import '../framework/build_context.dart';
import '../framework/widget.dart';
import '../input/hotkey.dart';
import '../input/key_event.dart';
import '../input/logical_key.dart';
import '../theme/theme.dart';
import 'basic.dart';
import 'flex.dart';
import 'text.dart';

/// Signature for building a list item at [index].
typedef IndexedWidgetBuilder = Widget Function(BuildContext context, int index);

/// A scrollable list of fixed [children] or lazily built items.
class const ListView.builder({
  super.autofocus,
  super.enabled,
  super.focusNode,
  super.focusOrder,

  /// Initial cursor index when [selectable] is `true`.
  final int initialCursor = 0,

  /// Total number of items in the list.
  required final int itemCount,

  super.key,

  /// Called when `Enter` or `Space` is pressed on the cursor item in
  /// [selectable] mode.
  final void Function(int index)? onActivateItem,

  /// Called whenever the cursor index changes in [selectable] mode.
  final void Function(int index)? onCursorChanged,

  /// Whether the list maintains a movable cursor row.
  final bool selectable = false,

  /// Whether to render a scrollbar when [itemCount] exceeds the viewport height.
  final bool showScrollbar = true,

  /// Builder called only for visible item indices.
  required final IndexedWidgetBuilder itemBuilder,
}) extends InteractiveStatefulWidget {
  /// Creates a [ListView] from an explicit list of [children].
  ListView({
    bool autofocus = false,
    bool enabled = true,
    FocusNode? focusNode,
    int? focusOrder,
    int initialCursor = 0,
    Key? key,
    void Function(int index)? onActivateItem,
    void Function(int index)? onCursorChanged,
    bool selectable = false,
    bool showScrollbar = true,
    required List<Widget> children,
  }) : this.builder(
         autofocus: autofocus,
         enabled: enabled,
         focusNode: focusNode,
         focusOrder: focusOrder,
         initialCursor: initialCursor,
         itemBuilder: (_, index) => children[index],
         itemCount: children.length,
         key: key,
         onActivateItem: onActivateItem,
         onCursorChanged: onCursorChanged,
         selectable: selectable,
         showScrollbar: showScrollbar,
       );

  @override
  State createState() => _ListViewState();
}

class _ListViewState()
    extends State<ListView>
    with InteractiveProvider<ListView> {
  var _cursor = 0;
  var _scrollOffset = 0;
  var _viewportHeight = 1;

  @override
  void initState() {
    _cursor = widget.itemCount == 0
        ? 0
        : widget.initialCursor.clamp(0, widget.itemCount - 1);
    super.initState();
  }

  @override
  void didUpdateWidget(ListView oldWidget) {
    if (widget.itemCount == 0) {
      _cursor = 0;
      _scrollOffset = 0;
    } else if (_cursor >= widget.itemCount) {
      _cursor = widget.itemCount - 1;
      _clampScroll();
    }
    super.didUpdateWidget(oldWidget);
  }

  @override
  bool get canFocus {
    if (!super.canFocus) {
      return false;
    }
    if (widget.selectable) {
      return widget.itemCount > 0;
    }
    return widget.itemCount > _viewportHeight;
  }

  @override
  List<KeyBinding> get keyBindings => widget.selectable
      ? const [
          KeyBinding(
            description: 'Move up',
            hotkey: Hotkey(key: LogicalKey.arrowUp),
          ),
          KeyBinding(
            description: 'Move down',
            hotkey: Hotkey(key: LogicalKey.arrowDown),
          ),
          KeyBinding(description: 'Select item', hotkey: Hotkey.enter),
        ]
      : const [
          KeyBinding(
            description: 'Scroll up',
            hotkey: Hotkey(key: LogicalKey.arrowUp),
          ),
          KeyBinding(
            description: 'Scroll down',
            hotkey: Hotkey(key: LogicalKey.arrowDown),
          ),
        ];

  @override
  KeyResult handleKey(KeyEvent event) {
    if (event.ctrl || event.alt || event.shift) {
      return KeyResult.ignored;
    }
    if (widget.itemCount == 0) {
      return KeyResult.ignored;
    }

    if (widget.selectable) {
      final isUp =
          event.key == LogicalKey.arrowUp ||
          (event.key == LogicalKey.character && event.character == 'k');
      final isDown =
          event.key == LogicalKey.arrowDown ||
          (event.key == LogicalKey.character && event.character == 'j');

      if (isUp) {
        if (_cursor <= 0) {
          return KeyResult.ignored;
        }
        _moveCursor(_cursor - 1);
        return KeyResult.handled;
      }
      if (isDown) {
        if (_cursor >= widget.itemCount - 1) {
          return KeyResult.ignored;
        }
        _moveCursor(_cursor + 1);
        return KeyResult.handled;
      }
      if (event.key == LogicalKey.pageUp) {
        _moveCursor(_cursor - math.max(1, _viewportHeight - 1));
        return KeyResult.handled;
      }
      if (event.key == LogicalKey.pageDown) {
        _moveCursor(_cursor + math.max(1, _viewportHeight - 1));
        return KeyResult.handled;
      }
      if (event.key == LogicalKey.home) {
        _moveCursor(0);
        return KeyResult.handled;
      }
      if (event.key == LogicalKey.end) {
        _moveCursor(widget.itemCount - 1);
        return KeyResult.handled;
      }
      if (event.key == LogicalKey.enter || event.key == LogicalKey.space) {
        onActivate();
        return KeyResult.handled;
      }
      return KeyResult.ignored;
    }

    // Non-selectable scroll mode.
    final maxScroll = math.max(0, widget.itemCount - _viewportHeight);
    switch (event.key) {
      case LogicalKey.arrowUp:
        if (_scrollOffset <= 0) {
          return KeyResult.ignored;
        }
        setState(() => _scrollOffset--);
        return KeyResult.handled;
      case LogicalKey.arrowDown:
        if (_scrollOffset >= maxScroll) {
          return KeyResult.ignored;
        }
        setState(() => _scrollOffset++);
        return KeyResult.handled;
      case LogicalKey.pageUp:
        setState(
          () => _scrollOffset = math.max(
            0,
            _scrollOffset - math.max(1, _viewportHeight - 1),
          ),
        );
        return KeyResult.handled;
      case LogicalKey.pageDown:
        setState(
          () => _scrollOffset = math.min(
            maxScroll,
            _scrollOffset + math.max(1, _viewportHeight - 1),
          ),
        );
        return KeyResult.handled;
      case LogicalKey.home:
        setState(() => _scrollOffset = 0);
        return KeyResult.handled;
      case LogicalKey.end:
        setState(() => _scrollOffset = maxScroll);
        return KeyResult.handled;
      default:
        return KeyResult.ignored;
    }
  }

  @override
  void onActivate() {
    if (widget.selectable && widget.itemCount > 0) {
      widget.onActivateItem?.call(_cursor);
    }
  }

  void _clampScroll() {
    if (_cursor < _scrollOffset) {
      _scrollOffset = _cursor;
    } else if (_cursor >= _scrollOffset + _viewportHeight) {
      _scrollOffset = _cursor - _viewportHeight + 1;
    }
    final maxScroll = math.max(0, widget.itemCount - _viewportHeight);
    _scrollOffset = _scrollOffset.clamp(0, maxScroll);
  }

  void _moveCursor(int target) {
    final next = target.clamp(0, widget.itemCount - 1);
    if (next == _cursor) {
      return;
    }
    setState(() {
      _cursor = next;
      _clampScroll();
    });
    widget.onCursorChanged?.call(_cursor);
  }

  @override
  Widget build(BuildContext context) {
    if (context.constraints == const BoxConstraints()) {
      return const SizedBox.shrink();
    }
    final theme = context.theme;
    final availableH = context.constraints.hasBoundedHeight
        ? context.height
        : widget.itemCount;
    _viewportHeight = math.max(1, math.min(availableH, widget.itemCount));
    if (widget.selectable) {
      _clampScroll();
    } else {
      final maxScroll = math.max(0, widget.itemCount - _viewportHeight);
      _scrollOffset = _scrollOffset.clamp(0, maxScroll);
    }
    // ignore: invalid_use_of_internal_member
    syncFocusRect();

    final visibleCount = math.min(
      _viewportHeight,
      math.max(0, widget.itemCount - _scrollOffset),
    );
    final hasScrollbar =
        widget.showScrollbar && widget.itemCount > _viewportHeight;

    final rows = <Widget>[];
    for (var i = 0; i < visibleCount; i++) {
      final idx = _scrollOffset + i;
      var item = widget.itemBuilder(context, idx);
      if (widget.selectable && idx == _cursor && hasFocus) {
        item = DefaultTextStyle(
          style: theme.selection,
          child: ColoredBox(color: theme.selection.background!, child: item),
        );
      }
      rows.add(SizedBox(height: 1, child: item));
    }

    final listColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: rows,
    );

    if (!hasScrollbar) {
      return listColumn;
    }

    final unicode = context.capabilities.supportsUnicode;
    final thumbHeight = math.max(
      1,
      (_viewportHeight * _viewportHeight) ~/ widget.itemCount,
    );
    final maxScroll = math.max(1, widget.itemCount - _viewportHeight);
    final maxThumbTop = math.max(0, _viewportHeight - thumbHeight);
    final thumbTop = (_scrollOffset * maxThumbTop) ~/ maxScroll;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: listColumn),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var y = 0; y < _viewportHeight; y++)
              Text(
                (y >= thumbTop && y < thumbTop + thumbHeight)
                    ? (unicode ? '▐' : '#')
                    : (unicode ? '│' : '|'),
                style: (y >= thumbTop && y < thumbTop + thumbHeight)
                    ? (hasFocus ? theme.accent : theme.muted)
                    : theme.border,
              ),
          ],
        ),
      ],
    );
  }
}
