import 'dart:async';
import 'dart:convert';

import 'key_event.dart';
import 'logical_key.dart';

enum _ParserState { ground, escape, csi, ss3, utf8, paste }

/// Parses raw terminal byte chunks into normalized [ConsoleInputEvent]s.
///
/// Handles CSI and SS3 escape sequences, modifier parameters (e.g. `1;5A`),
/// control characters, DEL/BS, multi-byte UTF-8 split across chunks, bracketed
/// paste (`\x1b[200~ ... \x1b[201~`), and lone-ESC timeout disambiguation.
class KeyParser({
  /// How long to wait after an isolated `0x1B` byte before emitting [LogicalKey.escape].
  final Duration escapeTimeout = const Duration(milliseconds: 50),
}) {
  static const _pasteEnd = <int>[
    0x1B,
    0x5B,
    0x32,
    0x30,
    0x31,
    0x7E,
  ]; // \x1b[201~

  final _controller = StreamController<ConsoleInputEvent>.broadcast();
  final _csiParams = <int>[];
  final _pasteBytes = <int>[];
  final _utf8Bytes = <int>[];

  var _disposed = false;
  Timer? _escTimer;
  var _state = _ParserState.ground;
  var _utf8Expected = 0;

  static (bool shift, bool alt, bool ctrl) _decodeModifiers(int modParam) {
    if (modParam <= 1) {
      return (false, false, false);
    }
    final bits = modParam - 1;
    return ((bits & 1) != 0, (bits & 2) != 0, (bits & 4) != 0);
  }

  static bool _endsWith(List<int> buffer, List<int> suffix) {
    if (buffer.length < suffix.length) {
      return false;
    }
    final offset = buffer.length - suffix.length;
    for (var i = 0; i < suffix.length; i++) {
      if (buffer[offset + i] != suffix[i]) {
        return false;
      }
    }
    return true;
  }

  static LogicalKey? _tildeKey(int code) {
    return switch (code) {
      1 || 7 => LogicalKey.home,
      2 => LogicalKey.insert,
      3 => LogicalKey.delete,
      4 || 8 => LogicalKey.end,
      5 => LogicalKey.pageUp,
      6 => LogicalKey.pageDown,
      11 => LogicalKey.f1,
      12 => LogicalKey.f2,
      13 => LogicalKey.f3,
      14 => LogicalKey.f4,
      15 => LogicalKey.f5,
      17 => LogicalKey.f6,
      18 => LogicalKey.f7,
      19 => LogicalKey.f8,
      20 => LogicalKey.f9,
      21 => LogicalKey.f10,
      23 => LogicalKey.f11,
      24 => LogicalKey.f12,
      _ => null,
    };
  }

  /// Stream of parsed [ConsoleInputEvent]s.
  Stream<ConsoleInputEvent> get events => _controller.stream;

  /// Feeds a chunk of raw [bytes] into the parser.
  void addBytes(List<int> bytes) {
    if (_disposed) {
      return;
    }
    for (final byte in bytes) {
      _processByte(byte);
    }
  }

  /// Binds this parser to a byte [stream] and returns the resulting event stream.
  Stream<ConsoleInputEvent> bind(Stream<List<int>> stream) {
    late StreamSubscription<List<int>> sub;
    final out = StreamController<ConsoleInputEvent>(
      onCancel: () => sub.cancel(),
      onListen: () {
        sub = stream.listen(
          addBytes,
          onDone: dispose,
          onError: _controller.addError,
        );
      },
    );
    events.listen(out.add, onDone: out.close, onError: out.addError);
    return out.stream;
  }

  /// Cancels pending timers and closes the [events] stream.
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _escTimer?.cancel();
    _escTimer = null;
    _controller.close();
  }

  void _emit(ConsoleInputEvent event) {
    if (!_disposed) {
      _controller.add(event);
    }
  }

  void _handleCsiFinal(int finalByte) {
    final paramStr = String.fromCharCodes(_csiParams);
    _csiParams.clear();
    _state = _ParserState.ground;

    // Bracketed paste start: \x1b[200~
    if (finalByte == 0x7E && paramStr == '200') {
      _pasteBytes.clear();
      _state = _ParserState.paste;
      return;
    }

    final parts = paramStr.isEmpty ? const <String>[] : paramStr.split(';');
    final firstParam = parts.isNotEmpty ? int.tryParse(parts[0]) : null;
    final modParam = parts.length >= 2 ? (int.tryParse(parts[1]) ?? 1) : 1;
    final (shift, alt, ctrl) = _decodeModifiers(modParam);

    LogicalKey? key;
    var extraShift = false;
    switch (finalByte) {
      case 0x41: // A
        key = LogicalKey.arrowUp;
      case 0x42: // B
        key = LogicalKey.arrowDown;
      case 0x43: // C
        key = LogicalKey.arrowRight;
      case 0x44: // D
        key = LogicalKey.arrowLeft;
      case 0x46: // F
        key = LogicalKey.end;
      case 0x48: // H
        key = LogicalKey.home;
      case 0x5A: // Z (Shift+Tab)
        key = LogicalKey.tab;
        extraShift = true;
      case 0x50: // P
        key = LogicalKey.f1;
      case 0x51: // Q
        key = LogicalKey.f2;
      case 0x52: // R
        key = LogicalKey.f3;
      case 0x53: // S
        key = LogicalKey.f4;
      case 0x7E: // ~
        if (firstParam != null) {
          key = _tildeKey(firstParam);
        }
    }

    if (key != null) {
      _emit(
        KeyEvent(alt: alt, ctrl: ctrl, key: key, shift: shift || extraShift),
      );
    }
  }

  void _handleGroundByte(int byte, {required bool alt}) {
    if (byte == 0x1B && !alt) {
      _state = _ParserState.escape;
      _escTimer?.cancel();
      _escTimer = Timer(escapeTimeout, () {
        if (_state == _ParserState.escape) {
          _state = _ParserState.ground;
          _emit(const KeyEvent(key: LogicalKey.escape));
        }
      });
      return;
    }

    if (byte == 0x09) {
      _emit(KeyEvent(alt: alt, key: LogicalKey.tab));
      return;
    }
    if (byte == 0x0A || byte == 0x0D) {
      _emit(KeyEvent(alt: alt, key: LogicalKey.enter));
      return;
    }
    if (byte == 0x08 || byte == 0x7F) {
      _emit(KeyEvent(alt: alt, key: LogicalKey.backspace));
      return;
    }
    if (byte >= 0x01 && byte <= 0x1A) {
      final ch = String.fromCharCode(96 + byte);
      _emit(
        KeyEvent(
          alt: alt,
          character: ch,
          ctrl: true,
          key: LogicalKey.character,
        ),
      );
      return;
    }
    if (byte == 0x20) {
      _emit(KeyEvent(alt: alt, character: ' ', key: LogicalKey.space));
      return;
    }
    if (byte >= 0x21 && byte <= 0x7E) {
      final ch = String.fromCharCode(byte);
      final isUpper = byte >= 65 && byte <= 90;
      _emit(
        KeyEvent(
          alt: alt,
          character: ch,
          key: LogicalKey.character,
          shift: isUpper,
        ),
      );
      return;
    }
    if (byte >= 0xC2 && byte <= 0xF4) {
      _utf8Bytes
        ..clear()
        ..add(byte);
      if ((byte & 0xE0) == 0xC0) {
        _utf8Expected = 2;
      } else if ((byte & 0xF0) == 0xE0) {
        _utf8Expected = 3;
      } else {
        _utf8Expected = 4;
      }
      _state = _ParserState.utf8;
    }
  }

  void _handleSs3Byte(int byte) {
    _state = _ParserState.ground;
    final key = switch (byte) {
      0x41 => LogicalKey.arrowUp,
      0x42 => LogicalKey.arrowDown,
      0x43 => LogicalKey.arrowRight,
      0x44 => LogicalKey.arrowLeft,
      0x46 => LogicalKey.end,
      0x48 => LogicalKey.home,
      0x50 => LogicalKey.f1,
      0x51 => LogicalKey.f2,
      0x52 => LogicalKey.f3,
      0x53 => LogicalKey.f4,
      _ => null,
    };
    if (key != null) {
      _emit(KeyEvent(key: key));
    }
  }

  void _processByte(int byte) {
    switch (_state) {
      case _ParserState.ground:
        _handleGroundByte(byte, alt: false);
      case _ParserState.escape:
        _escTimer?.cancel();
        _escTimer = null;
        if (byte == 0x5B) {
          // '[' -> CSI
          _csiParams.clear();
          _state = _ParserState.csi;
        } else if (byte == 0x4F) {
          // 'O' -> SS3
          _state = _ParserState.ss3;
        } else if (byte == 0x1B) {
          // Back-to-back ESC: emit first ESC, stay in escape for second.
          _emit(const KeyEvent(key: LogicalKey.escape));
          _handleGroundByte(byte, alt: false);
        } else {
          _state = _ParserState.ground;
          _handleGroundByte(byte, alt: true);
        }
      case _ParserState.csi:
        if (byte >= 0x20 && byte <= 0x3F) {
          _csiParams.add(byte);
        } else if (byte >= 0x40 && byte <= 0x7E) {
          _handleCsiFinal(byte);
        } else {
          _csiParams.clear();
          _state = _ParserState.ground;
        }
      case _ParserState.ss3:
        _handleSs3Byte(byte);
      case _ParserState.utf8:
        if ((byte & 0xC0) != 0x80) {
          // Invalid continuation byte: reset and reprocess in ground state.
          _utf8Bytes.clear();
          _utf8Expected = 0;
          _state = _ParserState.ground;
          _handleGroundByte(byte, alt: false);
          return;
        }
        _utf8Bytes.add(byte);
        if (_utf8Bytes.length >= _utf8Expected) {
          final ch = utf8.decode(_utf8Bytes, allowMalformed: true);
          _utf8Bytes.clear();
          _utf8Expected = 0;
          _state = _ParserState.ground;
          _emit(KeyEvent(character: ch, key: LogicalKey.character));
        }
      case _ParserState.paste:
        _pasteBytes.add(byte);
        if (_endsWith(_pasteBytes, _pasteEnd)) {
          final payloadLength = _pasteBytes.length - _pasteEnd.length;
          final text = utf8.decode(
            _pasteBytes.sublist(0, payloadLength),
            allowMalformed: true,
          );
          _pasteBytes.clear();
          _state = _ParserState.ground;
          _emit(PasteEvent(text));
        }
    }
  }
}
