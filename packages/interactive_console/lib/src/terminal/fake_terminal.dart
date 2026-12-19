import 'dart:async';
import 'dart:convert';

import 'package:characters/characters.dart';

import '../foundation/geometry.dart';
import '../rendering/canvas.dart';
import '../rendering/cell.dart';
import '../rendering/char_width.dart';
import '../rendering/color.dart';
import '../rendering/text_style.dart';
import 'capabilities.dart';
import 'terminal.dart';

/// An in-memory [Terminal] implementation for deterministic testing.
///
/// Interprets ANSI sequences written via [write] into a virtual [CellBuffer]
/// and allows scripting input bytes and resize events.
class FakeTerminal({
  @override final TerminalCapabilities capabilities = TerminalCapabilities.full,
  @override var Size size = const Size(80, 24),
}) implements Terminal {
  this : _screen = CellBuffer(height: size.height, width: size.width);

  final _inputController = StreamController<List<int>>.broadcast();
  final _rawOutput = StringBuffer();
  final _resizeController = StreamController<Size>.broadcast();

  var _activeStyle = TextStyle.empty;
  var _cursorVisible = true;
  var _cursorX = 0;
  var _cursorY = 0;
  var _disposed = false;
  var _inAltScreen = false;
  var _isRawMode = false;
  CellBuffer _screen;

  static TextStyle _parseSgr(String params, TextStyle current) {
    if (params.isEmpty || params == '0') {
      return TextStyle.empty;
    }
    final codes = params.split(';').map((s) => int.tryParse(s) ?? 0).toList();
    var style = current;
    var i = 0;
    while (i < codes.length) {
      final c = codes[i];
      if (c == 0) {
        style = TextStyle.empty;
      } else if (c == 1) {
        style = style.copyWith(bold: true);
      } else if (c == 2) {
        style = style.copyWith(dim: true);
      } else if (c == 3) {
        style = style.copyWith(italic: true);
      } else if (c == 4) {
        style = style.copyWith(underline: true);
      } else if (c == 7) {
        style = style.copyWith(inverse: true);
      } else if (c == 9) {
        style = style.copyWith(strikethrough: true);
      } else if (c >= 30 && c <= 37) {
        style = style.copyWith(foreground: Color.ansi16(c - 30));
      } else if (c >= 90 && c <= 97) {
        style = style.copyWith(foreground: Color.ansi16(c - 90 + 8));
      } else if (c >= 40 && c <= 47) {
        style = style.copyWith(background: Color.ansi16(c - 40));
      } else if (c >= 100 && c <= 107) {
        style = style.copyWith(background: Color.ansi16(c - 100 + 8));
      } else if ((c == 38 || c == 48) && i + 1 < codes.length) {
        if (codes[i + 1] == 5 && i + 2 < codes.length) {
          final color = Color.ansi256(codes[i + 2]);
          style = c == 38
              ? style.copyWith(foreground: color)
              : style.copyWith(background: color);
          i += 2;
        } else if (codes[i + 1] == 2 && i + 4 < codes.length) {
          final color = Color.rgb(
            blue: codes[i + 4],
            green: codes[i + 3],
            red: codes[i + 2],
          );
          style = c == 38
              ? style.copyWith(foreground: color)
              : style.copyWith(background: color);
          i += 4;
        }
      }
      i++;
    }
    return style;
  }

  /// Current virtual cursor position (0-based).
  Offset get cursorPosition => Offset(_cursorX, _cursorY);

  /// Whether the terminal cursor is currently visible.
  bool get cursorVisible => _cursorVisible;

  /// Whether the alternate screen buffer is currently active.
  bool get inAltScreen => _inAltScreen;

  @override
  Stream<List<int>> get input => _inputController.stream;

  /// Whether [dispose] has been called.
  bool get isDisposed => _disposed;

  @override
  bool get isRawMode => _isRawMode;

  /// Current plain-text lines on the virtual screen.
  List<String> get lines => _screen.toPlainLines();

  @override
  Stream<Size> get onResize => _resizeController.stream;

  /// All raw strings written via [write] so far.
  String get rawOutput => _rawOutput.toString();

  /// The underlying virtual [CellBuffer].
  CellBuffer get screen => _screen;

  /// Returns the [Cell] at `([x], [y])` on the virtual screen.
  Cell cellAt({required int x, required int y}) => _screen.cellAt(x: x, y: y);

  @override
  void dispose() {
    if (_disposed) {
      return;
    }
    restore();
    _disposed = true;
    _inputController.close();
    _resizeController.close();
  }

  @override
  void enterRawMode() {
    _isRawMode = true;
  }

  /// Simulates resizing the terminal to [newSize] and emits on [onResize].
  void resize(Size newSize) {
    size = newSize;
    _screen = CellBuffer(height: newSize.height, width: newSize.width);
    _cursorX = 0;
    _cursorY = 0;
    if (!_disposed) {
      _resizeController.add(newSize);
    }
  }

  @override
  void restore() {
    if (!_isRawMode) {
      return;
    }
    _isRawMode = false;
    _inAltScreen = false;
    _cursorVisible = true;
    _activeStyle = TextStyle.empty;
  }

  /// Scripts raw [bytes] into [input].
  void sendBytes(List<int> bytes) {
    if (!_disposed) {
      _inputController.add(bytes);
    }
  }

  /// Scripts a UTF-8 [text] string into [input].
  void sendString(String text) {
    sendBytes(utf8.encode(text));
  }

  @override
  void write(String output) {
    _rawOutput.write(output);
    _applyOutput(output);
  }

  void _applyCsi(String params, String cmd) {
    switch (cmd) {
      case 'H':
        if (params.isEmpty) {
          _cursorX = 0;
          _cursorY = 0;
        } else {
          final parts = params.split(';');
          final row = (int.tryParse(parts[0]) ?? 1) - 1;
          final col = parts.length > 1 ? (int.tryParse(parts[1]) ?? 1) - 1 : 0;
          _cursorY = row.clamp(0, (size.height - 1).clamp(0, size.height));
          _cursorX = col.clamp(0, (size.width - 1).clamp(0, size.width));
        }
      case 'J':
        if (params == '2') {
          _screen.clear();
        } else if (params.isEmpty || params == '0') {
          for (var x = _cursorX; x < size.width; x++) {
            _screen.setCell(cell: Cell.blank, x: x, y: _cursorY);
          }
          for (var y = _cursorY + 1; y < size.height; y++) {
            for (var x = 0; x < size.width; x++) {
              _screen.setCell(cell: Cell.blank, x: x, y: y);
            }
          }
        }
      case 'K':
        if (params == '2') {
          for (var x = 0; x < size.width; x++) {
            _screen.setCell(cell: Cell.blank, x: x, y: _cursorY);
          }
        } else if (params.isEmpty || params == '0') {
          for (var x = _cursorX; x < size.width; x++) {
            _screen.setCell(cell: Cell.blank, x: x, y: _cursorY);
          }
        }
      case 'h':
        if (params == '?1049') {
          _inAltScreen = true;
        } else if (params == '?25') {
          _cursorVisible = true;
        }
      case 'l':
        if (params == '?1049') {
          _inAltScreen = false;
        } else if (params == '?25') {
          _cursorVisible = false;
        }
      case 'm':
        _activeStyle = _parseSgr(params, _activeStyle);
    }
  }

  void _applyOutput(String output) {
    var i = 0;
    while (i < output.length) {
      final code = output.codeUnitAt(i);
      if (code == 0x1B && i + 1 < output.length && output[i + 1] == '[') {
        final end = output.indexOf(RegExp('[A-Za-z]'), i + 2);
        if (end != -1) {
          _applyCsi(output.substring(i + 2, end), output[end]);
          i = end + 1;
          continue;
        }
      }
      if (code == 0x0A) {
        _cursorX = 0;
        if (_cursorY + 1 < size.height) {
          _cursorY++;
        }
        i++;
        continue;
      }
      if (code == 0x0D) {
        _cursorX = 0;
        i++;
        continue;
      }

      final rest = output.substring(i);
      final g = rest.characters.first;
      final w = graphemeWidth(g);
      if (w == 2) {
        if (_cursorX + 1 < size.width && _cursorY < size.height) {
          _screen.setCell(
            cell: Cell(grapheme: g, style: _activeStyle),
            x: _cursorX,
            y: _cursorY,
          );
          _screen.setCell(
            cell: Cell.continuation(style: _activeStyle),
            x: _cursorX + 1,
            y: _cursorY,
          );
        }
        _cursorX += 2;
      } else if (w == 1) {
        if (_cursorX < size.width && _cursorY < size.height) {
          _screen.setCell(
            cell: Cell(grapheme: g, style: _activeStyle),
            x: _cursorX,
            y: _cursorY,
          );
        }
        _cursorX += 1;
      }
      i += g.length;
    }
  }
}
