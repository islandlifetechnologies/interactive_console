import 'dart:async';
import 'dart:io';

import '../foundation/geometry.dart';
import '../rendering/ansi.dart';
import '../rendering/color.dart';
import 'capabilities.dart';
import 'terminal.dart';

/// Real `dart:io` [Terminal] implementation backed by [stdin] and [stdout].
class IoTerminal() implements Terminal {
  final _inputController = StreamController<List<int>>.broadcast();
  final _resizeController = StreamController<Size>.broadcast();

  var _disposed = false;
  var _isRawMode = false;
  Size _lastSize = _readSize();
  Timer? _pollTimer;
  StreamSubscription<ProcessSignal>? _sigwinchSub;
  StreamSubscription<List<int>>? _stdinSub;

  /// Detects [TerminalCapabilities] from [environment] and [hasTerminal].
  static TerminalCapabilities detectCapabilities({
    Map<String, String>? environment,
    required bool hasTerminal,
  }) {
    final env = environment ?? Platform.environment;
    final noColor = isNoColor(env);
    final term = (env['TERM'] ?? '').toLowerCase();
    final colorTerm = (env['COLORTERM'] ?? '').toLowerCase();

    final ColorDepth depth;
    if (noColor || !hasTerminal || term == 'dumb') {
      depth = ColorDepth.none;
    } else if (colorTerm.contains('truecolor') || colorTerm.contains('24bit')) {
      depth = ColorDepth.trueColor;
    } else if (term.contains('256color')) {
      depth = ColorDepth.ansi256;
    } else {
      depth = ColorDepth.ansi16;
    }

    final lang = (env['LC_ALL'] ?? env['LC_CTYPE'] ?? env['LANG'] ?? '')
        .toLowerCase();
    final hasUtf8 =
        lang.contains('utf-8') ||
        lang.contains('utf8') ||
        env.containsKey('WT_SESSION');
    final supportsUnicode = term != 'dumb' && (hasUtf8 || lang.isEmpty);

    return TerminalCapabilities(
      colorDepth: depth,
      hasTerminal: hasTerminal,
      noColor: noColor,
      supportsUnicode: supportsUnicode,
    );
  }

  /// Detects whether the terminal background appears dark using `COLORFGBG`.
  ///
  /// Returns `false` when the background color index is `7` (white) or `15`
  /// (bright white), and `true` otherwise.
  static bool detectDarkBackground([Map<String, String>? environment]) {
    final env = environment ?? Platform.environment;
    final colorFgBg = env['COLORFGBG'];
    if (colorFgBg != null && colorFgBg.isNotEmpty) {
      final parts = colorFgBg.split(';');
      final bg = int.tryParse(parts.last.trim());
      if (bg != null) {
        return bg != 7 && bg != 15;
      }
    }
    return true;
  }

  static Size _readSize() {
    if (stdout.hasTerminal) {
      return Size(stdout.terminalColumns, stdout.terminalLines);
    }
    return const Size(80, 24);
  }

  @override
  TerminalCapabilities get capabilities =>
      detectCapabilities(hasTerminal: stdout.hasTerminal);

  @override
  Stream<List<int>> get input => _inputController.stream;

  @override
  bool get isRawMode => _isRawMode;

  @override
  Stream<Size> get onResize => _resizeController.stream;

  @override
  Size get size => _readSize();

  @override
  void dispose() {
    if (_disposed) {
      return;
    }
    restore();
    _disposed = true;
    _stdinSub?.cancel();
    _stdinSub = null;
    _inputController.close();
    _resizeController.close();
  }

  @override
  void enterRawMode() {
    if (_isRawMode || _disposed) {
      return;
    }
    _isRawMode = true;
    if (stdin.hasTerminal) {
      stdin.echoMode = false;
      stdin.lineMode = false;
    }
    if (stdout.hasTerminal) {
      stdout.write(
        '$ansiEnterAltScreen$ansiHideCursor$ansiClearScreen'
        '$ansiCursorHome$ansiEnableBracketedPaste',
      );
    }
    _stdinSub ??= stdin.listen(_inputController.add);
    _startResizeWatcher();
  }

  @override
  void restore() {
    if (!_isRawMode) {
      return;
    }
    _isRawMode = false;
    _sigwinchSub?.cancel();
    _sigwinchSub = null;
    _pollTimer?.cancel();
    _pollTimer = null;

    if (stdin.hasTerminal) {
      try {
        stdin.lineMode = true;
        stdin.echoMode = true;
      } on StdinException {
        // Ignore if stdin is already closed.
      }
    }
    if (stdout.hasTerminal) {
      stdout.write(
        '$ansiDisableBracketedPaste$ansiShowCursor$ansiExitAltScreen$ansiReset',
      );
    }
  }

  @override
  void write(String output) {
    stdout.write(output);
  }

  void _checkResize() {
    final next = _readSize();
    if (next != _lastSize) {
      _lastSize = next;
      if (!_disposed) {
        _resizeController.add(next);
      }
    }
  }

  void _startResizeWatcher() {
    if (Platform.isWindows) {
      _pollTimer ??= Timer.periodic(
        const Duration(milliseconds: 250),
        (_) => _checkResize(),
      );
    } else {
      _sigwinchSub ??= ProcessSignal.sigwinch.watch().listen(
        (_) => _checkResize(),
      );
    }
  }
}
