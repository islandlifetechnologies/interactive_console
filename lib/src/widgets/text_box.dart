import 'dart:math' as math;

import 'package:characters/characters.dart';

import '../focus/focus_node.dart';
import '../focus/interactive.dart';
import '../foundation/geometry.dart';
import '../framework/build_context.dart';
import '../framework/render_widget.dart';
import '../framework/widget.dart';
import '../input/hotkey.dart';
import '../input/key_event.dart';
import '../input/logical_key.dart';
import '../rendering/char_width.dart';
import '../rendering/text_style.dart';
import '../theme/theme.dart';

/// Controls the text and cursor position of a [TextBox].
class TextEditingController({
  /// Initial text value.
  // ignore: use_declaring_parameters
  String text = '',
}) {
  this : _text = text, _cursor = text.length;

  final _listeners = <VoidCallback>[];
  int _cursor;
  var _disposed = false;
  String _text;

  /// Current cursor offset in UTF-16 code units (`0..text.length`).
  int get cursor => _cursor;

  /// Current text value.
  String get text => _text;

  /// Sets [text] and clamps [cursor].
  set text(String value) {
    if (_text == value) {
      return;
    }
    _text = value;
    _cursor = _cursor.clamp(0, _text.length);
    _notify();
  }

  /// Registers a listener invoked when [text] or [cursor] changes.
  void addListener(VoidCallback listener) {
    if (!_disposed && !_listeners.contains(listener)) {
      _listeners.add(listener);
    }
  }

  /// Deletes the grapheme cluster immediately before [cursor].
  void backspace() {
    if (_cursor <= 0 || _text.isEmpty) {
      return;
    }
    final before = _text.substring(0, _cursor);
    final after = _text.substring(_cursor);
    final chars = before.characters;
    final lastLen = chars.last.length;
    _text = '${before.substring(0, before.length - lastLen)}$after';
    _cursor -= lastLen;
    _notify();
  }

  /// Clears all text and resets [cursor] to `0`.
  void clear() {
    if (_text.isEmpty && _cursor == 0) {
      return;
    }
    _text = '';
    _cursor = 0;
    _notify();
  }

  /// Deletes the grapheme cluster immediately after [cursor].
  void delete() {
    if (_cursor >= _text.length) {
      return;
    }
    final before = _text.substring(0, _cursor);
    final after = _text.substring(_cursor);
    final firstLen = after.characters.first.length;
    _text = '$before${after.substring(firstLen)}';
    _notify();
  }

  /// Releases listeners.
  void dispose() {
    _disposed = true;
    _listeners.clear();
  }

  /// Inserts [value] at [cursor] and advances [cursor].
  void insert(String value) {
    if (value.isEmpty) {
      return;
    }
    final before = _text.substring(0, _cursor);
    final after = _text.substring(_cursor);
    _text = '$before$value$after';
    _cursor += value.length;
    _notify();
  }

  /// Moves [cursor] down one line in multi-line text. Returns `false` if already
  /// on the last line.
  bool moveDown() {
    final nextNewline = _text.indexOf('\n', _cursor);
    if (nextNewline == -1) {
      return false;
    }
    final lineStart = _text.lastIndexOf('\n', math.max(0, _cursor - 1)) + 1;
    final col = _cursor - lineStart;
    final targetStart = nextNewline + 1;
    final targetEnd = _text.indexOf('\n', targetStart);
    final lineLen = (targetEnd == -1 ? _text.length : targetEnd) - targetStart;
    _cursor = targetStart + math.min(col, lineLen);
    _notify();
    return true;
  }

  /// Moves [cursor] to the end of the current line.
  void moveEnd() {
    final nextNewline = _text.indexOf('\n', _cursor);
    _cursor = nextNewline == -1 ? _text.length : nextNewline;
    _notify();
  }

  /// Moves [cursor] to the start of the current line.
  void moveHome() {
    final prevNewline = _text.lastIndexOf('\n', math.max(0, _cursor - 1));
    _cursor = prevNewline == -1 ? 0 : prevNewline + 1;
    _notify();
  }

  /// Moves [cursor] one grapheme cluster to the left.
  void moveLeft() {
    if (_cursor <= 0) {
      return;
    }
    final before = _text.substring(0, _cursor);
    _cursor -= before.characters.last.length;
    _notify();
  }

  /// Moves [cursor] one grapheme cluster to the right.
  void moveRight() {
    if (_cursor >= _text.length) {
      return;
    }
    final after = _text.substring(_cursor);
    _cursor += after.characters.first.length;
    _notify();
  }

  /// Moves [cursor] up one line in multi-line text. Returns `false` if already
  /// on the first line.
  bool moveUp() {
    final prevNewline = _text.lastIndexOf('\n', math.max(0, _cursor - 1));
    if (prevNewline == -1) {
      return false;
    }
    final lineStart = prevNewline + 1;
    final col = _cursor - lineStart;
    final prevLineStart =
        _text.lastIndexOf('\n', math.max(0, prevNewline - 1)) + 1;
    final prevLen = prevNewline - prevLineStart;
    _cursor = prevLineStart + math.min(col, prevLen);
    _notify();
    return true;
  }

  /// Removes a previously registered [listener].
  void removeListener(VoidCallback listener) {
    _listeners.remove(listener);
  }

  void _notify() {
    for (final listener in List<VoidCallback>.of(_listeners)) {
      listener();
    }
  }
}

/// An interactive single-line or multi-line text input widget.
class const TextBox({
  super.autofocus,

  /// Optional controller for managing text and cursor state.
  final TextEditingController? controller,

  super.enabled,
  super.focusNode,
  super.focusOrder,
  super.key,

  /// Maximum height in rows (`1` = single-line mode).
  final int maxHeight = 1,

  /// Optional maximum width in columns.
  final int? maxWidth,

  /// Whether to mask input characters (e.g. for passwords).
  final bool obscure = false,

  /// Called whenever the text changes.
  final void Function(String value)? onChanged,

  /// Called when `Enter` is pressed in single-line mode (`maxHeight == 1`).
  final void Function(String value)? onSubmitted,

  /// Hint text shown when the field is empty.
  final String? placeholder,

  /// Controlled text value (used when [controller] is not provided, or to sync).
  final String? value,
}) extends InteractiveStatefulWidget {
  this : assert(maxHeight >= 1, 'maxHeight must be at least 1');
  @override
  State createState() => _TextBoxState();
}

class _TextBoxState() extends State<TextBox> with InteractiveProvider<TextBox> {
  TextEditingController? _ownedController;
  var _scrollX = 0;
  var _scrollY = 0;

  @override
  void initState() {
    if (widget.controller == null) {
      _ownedController = TextEditingController(text: widget.value ?? '');
    } else if (widget.value != null &&
        widget.controller!.text != widget.value) {
      widget.controller!.text = widget.value!;
    }
    _controller.addListener(_onControllerChanged);
    super.initState();
  }

  @override
  void didUpdateWidget(TextBox oldWidget) {
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller?.removeListener(_onControllerChanged);
      if (widget.controller != null) {
        _ownedController?.dispose();
        _ownedController = null;
      } else {
        _ownedController = TextEditingController(text: widget.value ?? '');
      }
      _controller.addListener(_onControllerChanged);
    }
    if (widget.value != null && widget.value != _controller.text) {
      _controller.text = widget.value!;
    }
    super.didUpdateWidget(oldWidget);
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _ownedController?.dispose();
    _ownedController = null;
    super.dispose();
  }

  @override
  List<KeyBinding> get keyBindings => [
    const KeyBinding(
      description: 'Move cursor',
      hotkey: Hotkey(key: LogicalKey.arrowLeft),
    ),
    const KeyBinding(
      description: 'Delete char',
      hotkey: Hotkey(key: LogicalKey.backspace),
    ),
    if (widget.maxHeight == 1)
      const KeyBinding(description: 'Submit', hotkey: Hotkey.enter),
  ];

  TextEditingController get _controller =>
      widget.controller ?? _ownedController!;

  @override
  KeyResult handleKey(KeyEvent event) {
    // Never consume Tab, Escape, or function keys.
    if (event.key == LogicalKey.tab ||
        event.key == LogicalKey.escape ||
        (event.key.index >= LogicalKey.f1.index &&
            event.key.index <= LogicalKey.f12.index)) {
      return KeyResult.ignored;
    }

    if (event.isPrintable && event.character != null) {
      final prev = _controller.text;
      _controller.insert(event.character!);
      if (_controller.text != prev) {
        widget.onChanged?.call(_controller.text);
      }
      return KeyResult.handled;
    }

    if (event.ctrl || event.alt) {
      return KeyResult.ignored;
    }

    switch (event.key) {
      case LogicalKey.backspace:
        final prev = _controller.text;
        _controller.backspace();
        if (_controller.text != prev) {
          widget.onChanged?.call(_controller.text);
        }
        return KeyResult.handled;
      case LogicalKey.delete:
        final prev = _controller.text;
        _controller.delete();
        if (_controller.text != prev) {
          widget.onChanged?.call(_controller.text);
        }
        return KeyResult.handled;
      case LogicalKey.arrowLeft:
        _controller.moveLeft();
        return KeyResult.handled;
      case LogicalKey.arrowRight:
        _controller.moveRight();
        return KeyResult.handled;
      case LogicalKey.home:
        _controller.moveHome();
        return KeyResult.handled;
      case LogicalKey.end:
        _controller.moveEnd();
        return KeyResult.handled;
      case LogicalKey.arrowUp:
        if (widget.maxHeight > 1 && _controller.moveUp()) {
          return KeyResult.handled;
        }
        return KeyResult.ignored;
      case LogicalKey.arrowDown:
        if (widget.maxHeight > 1 && _controller.moveDown()) {
          return KeyResult.handled;
        }
        return KeyResult.ignored;
      case LogicalKey.enter:
        if (widget.maxHeight == 1) {
          widget.onSubmitted?.call(_controller.text);
        } else {
          _controller.insert('\n');
          widget.onChanged?.call(_controller.text);
        }
        return KeyResult.handled;
      default:
        return KeyResult.ignored;
    }
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final boxStyle = !canFocus
        ? theme.disabled
        : (hasFocus ? theme.focus : theme.text);

    return _RenderTextBox(
      controller: _controller,
      hasFocus: hasFocus,
      maxHeight: widget.maxHeight,
      maxWidth: widget.maxWidth,
      obscure: widget.obscure,
      onScrollUpdated: (sx, sy) {
        _scrollX = sx;
        _scrollY = sy;
      },
      placeholder: widget.placeholder,
      placeholderStyle: theme.muted,
      scrollX: _scrollX,
      scrollY: _scrollY,
      style: boxStyle,
    );
  }
}

class const _RenderTextBox({
  required final TextEditingController controller,
  required final bool hasFocus,
  required final int maxHeight,
  final int? maxWidth,
  required final bool obscure,
  required final void Function(int sx, int sy) onScrollUpdated,
  final String? placeholder,
  required final TextStyle placeholderStyle,
  required final int scrollX,
  required final int scrollY,
  required final TextStyle style,
}) extends RenderWidget {
  static String _sliceHorizontal(
    String line, {
    required int maxCols,
    required int startCol,
  }) {
    final buf = StringBuffer();
    var col = 0;
    for (final g in line.characters) {
      final w = graphemeWidth(g);
      if (col + w <= startCol) {
        col += w;
        continue;
      }
      if (col >= startCol + maxCols) {
        break;
      }
      if (col - startCol + w <= maxCols) {
        buf.write(g);
      }
      col += w;
    }
    return buf.toString();
  }

  @override
  Size layout(BoxConstraints constraints, RenderLayoutContext context) {
    final w = maxWidth != null
        ? constraints.constrainWidth(maxWidth!)
        : (constraints.hasBoundedWidth ? constraints.maxWidth : 20);
    final h = constraints.constrainHeight(maxHeight);
    return Size(w, h);
  }

  @override
  void paint(PaintContext context) {
    final size = context.element.size;
    if (size.isEmpty) {
      return;
    }

    if (style.background != null) {
      context.canvas.fill(
        rect: Rect.fromLTWH(
          height: size.height,
          left: 0,
          top: 0,
          width: size.width,
        ),
        style: style,
      );
    }

    final rawText = controller.text;
    final cursorOffset = controller.cursor.clamp(0, rawText.length);
    final unicode = context.element.capabilities.supportsUnicode;
    final maskChar = unicode ? '•' : '*';

    if (rawText.isEmpty && placeholder != null && placeholder!.isNotEmpty) {
      context.canvas.drawText(
        offset: Offset.zero,
        style: placeholderStyle,
        text: placeholder!,
      );
    }

    // Compute cursor (row, col) in display columns.
    final beforeCursor = rawText.substring(0, cursorOffset);
    final beforeLines = beforeCursor.split('\n');
    final cursorRow = maxHeight == 1 ? 0 : beforeLines.length - 1;
    final cursorColText = beforeLines.last;
    final cursorDisplayCol = obscure
        ? cursorColText.characters.length
        : displayWidth(cursorColText);

    var nextScrollY = scrollY;
    if (cursorRow < nextScrollY) {
      nextScrollY = cursorRow;
    } else if (cursorRow >= nextScrollY + size.height) {
      nextScrollY = cursorRow - size.height + 1;
    }

    var nextScrollX = scrollX;
    if (cursorDisplayCol < nextScrollX) {
      nextScrollX = cursorDisplayCol;
    } else if (cursorDisplayCol >= nextScrollX + size.width) {
      nextScrollX = cursorDisplayCol - size.width + 1;
    }
    onScrollUpdated(nextScrollX, nextScrollY);

    final lines = maxHeight == 1
        ? [rawText.replaceAll('\n', ' ')]
        : rawText.split('\n');

    for (var y = 0; y < size.height; y++) {
      final lineIdx = nextScrollY + y;
      if (lineIdx >= lines.length) {
        break;
      }
      final line = lines[lineIdx];
      final visible = _sliceHorizontal(
        obscure ? (maskChar * line.characters.length) : line,
        maxCols: size.width,
        startCol: nextScrollX,
      );
      if (visible.isNotEmpty) {
        context.canvas.drawText(
          offset: Offset(0, y),
          style: style,
          text: visible,
        );
      }
    }

    if (hasFocus) {
      final cx = cursorDisplayCol - nextScrollX;
      final cy = cursorRow - nextScrollY;
      if (cx >= 0 && cx < size.width && cy >= 0 && cy < size.height) {
        final gx = context.canvas.origin.dx + cx;
        final gy = context.canvas.origin.dy + cy;
        final existing = context.canvas.buffer.cellAt(x: gx, y: gy);
        context.canvas.drawText(
          offset: Offset(cx, cy),
          style: style.copyWith(inverse: true),
          text: existing.isContinuation || existing.grapheme.isEmpty
              ? ' '
              : existing.grapheme,
        );
      }
    }
  }
}
