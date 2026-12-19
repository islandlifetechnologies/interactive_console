import '../foundation/geometry.dart';
import 'capabilities.dart';

/// Abstraction over a terminal's input, output, sizing, and raw-mode lifecycle.
abstract interface class const Terminal() {
  /// Capabilities of this terminal.
  TerminalCapabilities get capabilities;

  /// Raw byte stream from terminal input.
  Stream<List<int>> get input;

  /// Whether the terminal is currently in raw/alt-screen mode.
  bool get isRawMode;

  /// Stream of terminal size changes.
  Stream<Size> get onResize;

  /// Current terminal dimensions in cells.
  Size get size;

  /// Releases terminal resources and restores terminal state if needed.
  void dispose();

  /// Enters raw mode, alternate screen, and hides the cursor.
  void enterRawMode();

  /// Restores normal terminal mode, cursor visibility, and main screen.
  ///
  /// Must be idempotent so repeated calls or crash recovery are safe.
  void restore();

  /// Writes [output] (plain text and ANSI escape sequences) to the terminal.
  void write(String output);
}
