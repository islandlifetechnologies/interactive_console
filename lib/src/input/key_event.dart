import 'package:meta/meta.dart';

import 'logical_key.dart';

/// Base type for parsed terminal input events.
@immutable
sealed class const ConsoleInputEvent() {}

/// A normalized keyboard event produced by [KeyParser].
@immutable
class const KeyEvent({
  /// Whether the Alt / Meta modifier was held.
  final bool alt = false,

  /// The Unicode character for [LogicalKey.character] or [LogicalKey.space].
  final String? character,

  /// Whether the Control modifier was held.
  final bool ctrl = false,

  /// The logical key identity.
  required final LogicalKey key,

  /// Whether the Shift modifier was held.
  final bool shift = false,
}) extends ConsoleInputEvent {
  @override
  int get hashCode => Object.hash(key, character, ctrl, alt, shift);

  /// Whether this is a plain printable character without Ctrl or Alt modifiers.
  bool get isPrintable =>
      !ctrl &&
      !alt &&
      (key == LogicalKey.space ||
          (key == LogicalKey.character &&
              character != null &&
              character!.isNotEmpty));

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is KeyEvent &&
          key == other.key &&
          character == other.character &&
          ctrl == other.ctrl &&
          alt == other.alt &&
          shift == other.shift;

  @override
  String toString() {
    final mods = <String>[if (ctrl) 'ctrl', if (alt) 'alt', if (shift) 'shift'];
    final modStr = mods.isEmpty ? '' : '${mods.join('+')}+';
    final keyStr = key == LogicalKey.character ? '"$character"' : key.name;
    return 'KeyEvent($modStr$keyStr)';
  }
}

/// A bracketed-paste event containing the pasted [text].
@immutable
class const PasteEvent(
  /// The pasted text payload.
  final String text,
) extends ConsoleInputEvent {
  @override
  int get hashCode => text.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is PasteEvent && text == other.text;

  @override
  String toString() => 'PasteEvent(${text.length} chars)';
}
