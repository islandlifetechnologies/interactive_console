import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import '../focus/focus_node.dart';
import '../focus/interactive.dart';
import '../foundation/geometry.dart';
import '../framework/build_context.dart';
import '../framework/widget.dart';
import '../input/hotkey.dart';
import '../input/key_event.dart';
import '../input/logical_key.dart';
import '../rendering/ansi.dart';
import '../rendering/color.dart';
import '../rendering/text_layout.dart';
import '../rendering/text_style.dart';
import '../theme/theme.dart';
import 'basic.dart';
import 'flex.dart';
import 'rich_text.dart';
import 'text.dart';

/// Parses basic ANSI SGR escape sequences in [line] into a [TextSpan] tree.
TextSpan parseAnsiToSpan(String line, {TextStyle baseStyle = TextStyle.empty}) {
  final sgrPattern = RegExp(r'\x1b\[([0-9;]*)m');
  final matches = sgrPattern.allMatches(line).toList();
  if (matches.isEmpty) {
    return TextSpan(style: baseStyle, text: stripAnsi(line));
  }

  final children = <TextSpan>[];
  var style = baseStyle;
  var lastIndex = 0;

  for (final m in matches) {
    if (m.start > lastIndex) {
      final chunk = stripAnsi(line.substring(lastIndex, m.start));
      if (chunk.isNotEmpty) {
        children.add(TextSpan(style: style, text: chunk));
      }
    }
    style = _applySgr(
      baseStyle: baseStyle,
      current: style,
      params: m.group(1) ?? '',
    );
    lastIndex = m.end;
  }

  if (lastIndex < line.length) {
    final tail = stripAnsi(line.substring(lastIndex));
    if (tail.isNotEmpty) {
      children.add(TextSpan(style: style, text: tail));
    }
  }

  return TextSpan(children: children);
}

TextStyle _applySgr({
  required TextStyle baseStyle,
  required TextStyle current,
  required String params,
}) {
  if (params.isEmpty || params == '0') {
    return baseStyle;
  }
  final codes = params.split(';').map((s) => int.tryParse(s) ?? 0).toList();
  var style = current;
  var i = 0;
  while (i < codes.length) {
    final c = codes[i];
    if (c == 0) {
      style = baseStyle;
    } else if (c == 1) {
      style = style.copyWith(bold: true);
    } else if (c == 2) {
      style = style.copyWith(dim: true);
    } else if (c == 3) {
      style = style.copyWith(italic: true);
    } else if (c == 4) {
      style = style.copyWith(underline: true);
    } else if (c >= 30 && c <= 37) {
      style = style.copyWith(foreground: Color.ansi16(c - 30));
    } else if (c >= 90 && c <= 97) {
      style = style.copyWith(foreground: Color.ansi16(c - 90 + 8));
    } else if (c >= 40 && c <= 47) {
      style = style.copyWith(background: Color.ansi16(c - 40));
    } else if (c >= 100 && c <= 107) {
      style = style.copyWith(background: Color.ansi16(c - 100 + 8));
    } else if ((c == 38 || c == 48) &&
        i + 2 < codes.length &&
        codes[i + 1] == 5) {
      final color = Color.ansi256(codes[i + 2]);
      style = c == 38
          ? style.copyWith(foreground: color)
          : style.copyWith(background: color);
      i += 2;
    }
    i++;
  }
  return style;
}

/// A ring-buffered, tail-following log viewer supporting static [lines] and
/// streaming [stream] input with optional ANSI SGR styling.
class const LogView({
  super.autofocus,
  super.enabled,
  super.focusNode,
  super.focusOrder,

  /// Whether to automatically follow new lines at the bottom.
  final bool follow = true,

  super.key,

  /// Static initial/current log lines.
  final List<String> lines = const [],

  /// Maximum number of lines retained in the ring buffer.
  final int maxLines = 1000,

  /// Whether to parse ANSI SGR color/style sequences in log lines.
  final bool parseAnsi = true,

  /// Whether to render a scrollbar when lines overflow the viewport.
  final bool showScrollbar = true,

  /// Optional stream of incoming log lines.
  final Stream<String>? stream,

  /// Whether to soft-wrap long lines instead of truncating with ellipsis.
  final bool wrap = false,
}) extends InteractiveStatefulWidget {
  this : assert(maxLines >= 1, 'maxLines must be at least 1');
  @override
  State createState() => _LogViewState();
}

class _LogViewState() extends State<LogView> with InteractiveProvider<LogView> {
  final _buffer = ListQueue<String>();
  var _following = true;
  var _scrollOffset = 0;
  StreamSubscription<String>? _sub;
  var _viewportHeight = 1;

  @override
  void initState() {
    _following = widget.follow;
    _seedFromLines();
    _subscribe();
    super.initState();
  }

  @override
  void didUpdateWidget(LogView oldWidget) {
    if (widget.lines != oldWidget.lines) {
      _buffer.clear();
      _seedFromLines();
    }
    if (widget.stream != oldWidget.stream) {
      _sub?.cancel();
      _sub = null;
      _subscribe();
    }
    super.didUpdateWidget(oldWidget);
  }

  @override
  void dispose() {
    _sub?.cancel();
    _sub = null;
    super.dispose();
  }

  @override
  bool get canFocus => super.canFocus && _buffer.length > _viewportHeight;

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
      description: 'Follow tail',
      hotkey: Hotkey(key: LogicalKey.end),
    ),
  ];

  int get _maxScroll => math.max(0, _buffer.length - _viewportHeight);

  @override
  KeyResult handleKey(KeyEvent event) {
    if (event.ctrl || event.alt || event.shift) {
      return KeyResult.ignored;
    }
    final page = math.max(1, _viewportHeight - 1);
    switch (event.key) {
      case LogicalKey.arrowUp:
        if (_scrollOffset <= 0) {
          return KeyResult.ignored;
        }
        setState(() {
          _following = false;
          _scrollOffset = math.max(0, _scrollOffset - 1);
        });
        return KeyResult.handled;
      case LogicalKey.arrowDown:
        if (_scrollOffset >= _maxScroll) {
          return KeyResult.ignored;
        }
        setState(() {
          _scrollOffset = math.min(_maxScroll, _scrollOffset + 1);
          if (_scrollOffset >= _maxScroll) {
            _following = true;
          }
        });
        return KeyResult.handled;
      case LogicalKey.pageUp:
        setState(() {
          _following = false;
          _scrollOffset = math.max(0, _scrollOffset - page);
        });
        return KeyResult.handled;
      case LogicalKey.pageDown:
        setState(() {
          _scrollOffset = math.min(_maxScroll, _scrollOffset + page);
          if (_scrollOffset >= _maxScroll) {
            _following = true;
          }
        });
        return KeyResult.handled;
      case LogicalKey.home:
        setState(() {
          _following = false;
          _scrollOffset = 0;
        });
        return KeyResult.handled;
      case LogicalKey.end:
        setState(() {
          _following = true;
          _scrollOffset = _maxScroll;
        });
        return KeyResult.handled;
      default:
        return KeyResult.ignored;
    }
  }

  void _appendLine(String line) {
    _buffer.addLast(line);
    while (_buffer.length > widget.maxLines) {
      _buffer.removeFirst();
      if (!_following && _scrollOffset > 0) {
        _scrollOffset--;
      }
    }
  }

  void _seedFromLines() {
    for (final line in widget.lines) {
      _appendLine(line);
    }
  }

  void _subscribe() {
    final stream = widget.stream;
    if (stream == null) {
      return;
    }
    _sub = stream.listen((chunk) {
      if (!mounted) {
        return;
      }
      setState(() {
        for (final line in chunk.split('\n')) {
          _appendLine(line);
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    if (context.constraints == const BoxConstraints()) {
      return const SizedBox.shrink();
    }
    final theme = context.theme;
    final availableH = context.constraints.hasBoundedHeight
        ? context.height
        : _buffer.length;
    _viewportHeight = math.max(
      1,
      math.min(availableH, math.max(1, _buffer.length)),
    );

    if (_following) {
      _scrollOffset = _maxScroll;
    } else {
      _scrollOffset = _scrollOffset.clamp(0, _maxScroll);
    }
    // ignore: invalid_use_of_internal_member
    syncFocusRect();

    final allLines = _buffer.toList(growable: false);
    final visibleCount = math.min(
      _viewportHeight,
      math.max(0, allLines.length - _scrollOffset),
    );
    final hasScrollbar =
        widget.showScrollbar && allLines.length > _viewportHeight;

    final rows = <Widget>[];
    for (var i = 0; i < visibleCount; i++) {
      final raw = allLines[_scrollOffset + i];
      if (widget.parseAnsi) {
        rows.add(
          RichText(
            maxHeight: widget.wrap ? null : 1,
            overflow: TextOverflow.ellipsis,
            softWrap: widget.wrap,
            text: parseAnsiToSpan(raw, baseStyle: theme.text),
          ),
        );
      } else {
        rows.add(
          Text(
            stripAnsi(raw),
            maxHeight: widget.wrap ? null : 1,
            overflow: TextOverflow.ellipsis,
            softWrap: widget.wrap,
            style: theme.text,
          ),
        );
      }
    }

    final logColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: rows,
    );

    if (!hasScrollbar) {
      return logColumn;
    }

    final unicode = context.capabilities.supportsUnicode;
    final thumbHeight = math.max(
      1,
      (_viewportHeight * _viewportHeight) ~/ allLines.length,
    );
    final maxScroll = math.max(1, allLines.length - _viewportHeight);
    final maxThumbTop = math.max(0, _viewportHeight - thumbHeight);
    final thumbTop = (_scrollOffset * maxThumbTop) ~/ maxScroll;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: logColumn),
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
