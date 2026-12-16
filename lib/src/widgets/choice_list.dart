import 'dart:math' as math;

import 'package:meta/meta.dart';

import '../focus/focus_node.dart';
import '../focus/interactive.dart';
import '../foundation/geometry.dart';
import '../framework/build_context.dart';
import '../framework/widget.dart';
import '../input/hotkey.dart';
import '../input/key_event.dart';
import '../input/logical_key.dart';
import '../theme/theme.dart';
import 'basic.dart';
import 'flex.dart';
import 'text.dart';

/// A single selectable item in a [ChoiceList].
@immutable
class const Choice<T>({
  /// The widget displayed next to the selection indicator.
  required final Widget child,

  /// Optional radio-group identifier.
  ///
  /// Choices sharing the same non-null effective `groupName` behave as a radio
  /// group (mutually exclusive). Choices with a `null` group toggle
  /// independently.
  final String? groupName,

  /// The value represented by this choice.
  required final T value,
}) {}

/// Helper controller for [ChoiceList] operations such as toggling all
/// independent choices (e.g. `run_builder`'s `[a] Toggle All`).
class const ChoiceListController() {
  /// Toggles all independent choices (those with effective `groupName == null`).
  ///
  /// If every independent choice is already in [selected], fires [onChanged]
  /// with `false` for each; otherwise fires [onChanged] with `true` for each
  /// unselected independent choice.
  void toggleAll<T>({
    required List<Choice<T>> choices,
    String? defaultGroupName,
    required void Function(T value, bool selected) onChanged,
    required Set<T> selected,
  }) {
    final independent = [
      for (final c in choices)
        if ((c.groupName ?? defaultGroupName) == null) c,
    ];
    if (independent.isEmpty) {
      return;
    }
    final allSelected = independent.every((c) => selected.contains(c.value));
    if (allSelected) {
      for (final c in independent) {
        onChanged(c.value, false);
      }
    } else {
      for (final c in independent) {
        if (!selected.contains(c.value)) {
          onChanged(c.value, true);
        }
      }
    }
  }
}

/// An interactive list of [Choice]s supporting both independent checkboxes and
/// mutually exclusive radio groups via `groupName`.
class const ChoiceList<T>({
  super.autofocus,

  /// The choices to display.
  required final List<Choice<T>> choices,

  bool? enabled,
  super.focusNode,
  super.focusOrder,

  /// Optional default radio group name applied to choices that do not specify
  /// their own [Choice.groupName].
  final String? groupName,

  super.key,

  /// Called when a choice is selected or unselected.
  final void Function(T value, bool selected)? onChanged,

  /// Currently selected choice values.
  required final Set<T> selected,

  /// Whether to show a scrollbar when [choices] exceed the viewport height.
  final bool showScrollbar = true,

  /// Whether pressing `Enter` toggles the focused choice (in addition to `Space`).
  ///
  /// Set to `false` when `Enter` should bubble to a parent `Screen` hotkey
  /// (e.g., submitting the selection).
  final bool toggleOnEnter = true,
}) extends InteractiveStatefulWidget {
  this : super(enabled: (enabled ?? true) && onChanged != null);

  @override
  State createState() => _ChoiceListState<T>();
}

class _ChoiceListState<T>()
    extends State<ChoiceList<T>>
    with InteractiveProvider<ChoiceList<T>> {
  var _cursor = 0;
  var _scrollOffset = 0;
  var _viewportHeight = 1;

  @override
  void didUpdateWidget(ChoiceList<T> oldWidget) {
    if (widget.choices.isEmpty) {
      _cursor = 0;
      _scrollOffset = 0;
    } else if (_cursor >= widget.choices.length) {
      _cursor = widget.choices.length - 1;
      _clampScroll();
    }
    super.didUpdateWidget(oldWidget);
  }

  @override
  bool get canFocus => super.canFocus && widget.choices.isNotEmpty;

  @override
  List<KeyBinding> get keyBindings => const [
    KeyBinding(
      description: 'Move up',
      hotkey: Hotkey(key: LogicalKey.arrowUp),
    ),
    KeyBinding(
      description: 'Move down',
      hotkey: Hotkey(key: LogicalKey.arrowDown),
    ),
    KeyBinding(description: 'Toggle choice', hotkey: Hotkey.space),
    KeyBinding(description: 'Toggle choice', hotkey: Hotkey.enter),
  ];

  @override
  KeyResult handleKey(KeyEvent event) {
    if (event.ctrl || event.alt || event.shift) {
      return KeyResult.ignored;
    }
    if (widget.choices.isEmpty) {
      return KeyResult.ignored;
    }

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
      if (_cursor >= widget.choices.length - 1) {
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
      _moveCursor(widget.choices.length - 1);
      return KeyResult.handled;
    }
    if (event.key == LogicalKey.space ||
        (widget.toggleOnEnter && event.key == LogicalKey.enter)) {
      onActivate();
      return KeyResult.handled;
    }
    return KeyResult.ignored;
  }

  @override
  void onActivate() {
    if (!canFocus || widget.choices.isEmpty) {
      return;
    }
    _toggleChoice(widget.choices[_cursor]);
  }

  void _clampScroll() {
    if (_cursor < _scrollOffset) {
      _scrollOffset = _cursor;
    } else if (_cursor >= _scrollOffset + _viewportHeight) {
      _scrollOffset = _cursor - _viewportHeight + 1;
    }
    final maxScroll = math.max(0, widget.choices.length - _viewportHeight);
    _scrollOffset = _scrollOffset.clamp(0, maxScroll);
  }

  void _moveCursor(int target) {
    final next = target.clamp(0, widget.choices.length - 1);
    if (next == _cursor) {
      return;
    }
    setState(() {
      _cursor = next;
      _clampScroll();
    });
  }

  void _toggleChoice(Choice<T> choice) {
    final cb = widget.onChanged;
    if (cb == null) {
      return;
    }
    final group = choice.groupName ?? widget.groupName;
    if (group == null) {
      final isSelected = widget.selected.contains(choice.value);
      cb(choice.value, !isSelected);
      return;
    }

    if (widget.selected.contains(choice.value)) {
      return;
    }
    for (final other in widget.choices) {
      final otherGroup = other.groupName ?? widget.groupName;
      if (otherGroup == group &&
          other.value != choice.value &&
          widget.selected.contains(other.value)) {
        cb(other.value, false);
      }
    }
    cb(choice.value, true);
  }

  @override
  Widget build(BuildContext context) {
    if (context.constraints == const BoxConstraints()) {
      return const SizedBox.shrink();
    }
    final theme = context.theme;
    final availableH = context.constraints.hasBoundedHeight
        ? context.height
        : widget.choices.length;
    _viewportHeight = math.max(1, math.min(availableH, widget.choices.length));
    _clampScroll();
    // ignore: invalid_use_of_internal_member
    syncFocusRect();

    final visibleCount = math.min(
      _viewportHeight,
      math.max(0, widget.choices.length - _scrollOffset),
    );
    final hasScrollbar =
        widget.showScrollbar && widget.choices.length > _viewportHeight;
    final unicode = context.capabilities.supportsUnicode;

    final rows = <Widget>[];
    for (var i = 0; i < visibleCount; i++) {
      final idx = _scrollOffset + i;
      final choice = widget.choices[idx];
      final isRadio = (choice.groupName ?? widget.groupName) != null;
      final isSelected = widget.selected.contains(choice.value);
      final isCursor = idx == _cursor && hasFocus;

      final indicator = isRadio
          ? (isSelected ? (unicode ? '(•)' : '(*)') : '( )')
          : (isSelected ? '[x]' : '[ ]');

      final indicatorStyle = isCursor
          ? theme.selection
          : (isSelected
                ? (isRadio ? theme.accent : theme.success)
                : theme.muted);

      Widget row = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(indicator, style: indicatorStyle),
          const Text(' '),
          choice.child,
        ],
      );

      if (isCursor) {
        row = DefaultTextStyle(
          style: theme.selection,
          child: ColoredBox(color: theme.selection.background!, child: row),
        );
      }
      rows.add(SizedBox(height: 1, child: row));
    }

    final listColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: rows,
    );

    if (!hasScrollbar) {
      return listColumn;
    }

    final thumbHeight = math.max(
      1,
      (_viewportHeight * _viewportHeight) ~/ widget.choices.length,
    );
    final maxScroll = math.max(1, widget.choices.length - _viewportHeight);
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
