import 'package:meta/meta.dart';

import 'key_event.dart';
import 'logical_key.dart';

/// Callback invoked when a [Hotkey] is triggered.
typedef HotkeyCallback = void Function();

/// A key combination used for screen, dialog, and app-level shortcuts.
///
/// Equality and [hashCode] intentionally ignore [label] so a labeled hotkey
/// (e.g. `Hotkey.char('r', label: 'Refresh')`) matches an unlabeled lookup key
/// (e.g. `Hotkey.char('r')`) in a `Map<Hotkey, HotkeyCallback?>`.
@immutable
class const Hotkey({
  /// Whether Alt is required.
  final bool alt = false,

  /// The character for [LogicalKey.character]. Case-sensitive when [ctrl] is false.
  final String? character,

  /// Whether Ctrl is required.
  final bool ctrl = false,

  /// The logical key to match.
  required final LogicalKey key,

  /// Optional human-readable description shown in `HotkeyBar` and `HelpDialog`.
  final String? label,

  /// Whether Shift is required.
  final bool shift = false,
}) {
  /// Creates a character hotkey (case-sensitive, e.g. `q` vs `Q`).
  const Hotkey.char(
    String character, {
    bool alt = false,
    bool ctrl = false,
    String? label,
    bool shift = false,
  }) : this(
         alt: alt,
         character: character,
         ctrl: ctrl,
         key: LogicalKey.character,
         label: label,
         shift: shift,
       );

  /// Creates a `Ctrl+<character>` hotkey (e.g. `Hotkey.ctrl('s')`).
  const Hotkey.ctrl(
    String character, {
    bool alt = false,
    String? label,
    bool shift = false,
  }) : this(
         alt: alt,
         character: character,
         ctrl: true,
         key: LogicalKey.character,
         label: label,
         shift: shift,
       );

  /// Parses a human-readable hotkey specification such as `'ctrl+s'`,
  /// `'shift+tab'`, `'esc'`, `'f1'`, `'r'`, or `'Q'`.
  factory Hotkey.parse(String spec, {String? label}) {
    final trimmed = spec.trim();
    if (trimmed.isEmpty) {
      throw FormatException('Empty hotkey specification');
    }
    if (trimmed == '+') {
      return Hotkey.char('+', label: label);
    }

    final parts = trimmed.split('+');
    var ctrl = false;
    var alt = false;
    var shift = false;
    String? keyPart;

    for (var i = 0; i < parts.length; i++) {
      final part = parts[i];
      if (i < parts.length - 1) {
        switch (part.toLowerCase()) {
          case 'ctrl' || 'control':
            ctrl = true;
          case 'alt' || 'meta':
            alt = true;
          case 'shift':
            shift = true;
          default:
            throw FormatException('Unknown modifier "$part" in "$spec"');
        }
      } else {
        keyPart = part;
      }
    }

    if (keyPart == null || keyPart.isEmpty) {
      throw FormatException('Missing key in "$spec"');
    }

    final lower = keyPart.toLowerCase();
    final namedKey = _namedKeys[lower];
    if (namedKey != null) {
      return Hotkey(
        alt: alt,
        ctrl: ctrl,
        key: namedKey,
        label: label,
        shift: shift,
      );
    }

    if (keyPart.runes.length == 1) {
      final ch = ctrl ? lower : keyPart;
      return Hotkey(
        alt: alt,
        character: ch,
        ctrl: ctrl,
        key: LogicalKey.character,
        label: label,
        shift: shift,
      );
    }

    throw FormatException('Unknown key "$keyPart" in "$spec"');
  }

  /// Enter hotkey.
  static const enter = Hotkey(key: LogicalKey.enter);

  /// Escape hotkey.
  static const escape = Hotkey(key: LogicalKey.escape);

  /// Spacebar hotkey.
  static const space = Hotkey(key: LogicalKey.space);

  /// Tab hotkey.
  static const tab = Hotkey(key: LogicalKey.tab);

  static const _namedKeys = <String, LogicalKey>{
    'up': LogicalKey.arrowUp,
    'arrowup': LogicalKey.arrowUp,
    'down': LogicalKey.arrowDown,
    'arrowdown': LogicalKey.arrowDown,
    'left': LogicalKey.arrowLeft,
    'arrowleft': LogicalKey.arrowLeft,
    'right': LogicalKey.arrowRight,
    'arrowright': LogicalKey.arrowRight,
    'enter': LogicalKey.enter,
    'return': LogicalKey.enter,
    'esc': LogicalKey.escape,
    'escape': LogicalKey.escape,
    'tab': LogicalKey.tab,
    'backspace': LogicalKey.backspace,
    'bs': LogicalKey.backspace,
    'del': LogicalKey.delete,
    'delete': LogicalKey.delete,
    'home': LogicalKey.home,
    'end': LogicalKey.end,
    'pageup': LogicalKey.pageUp,
    'pgup': LogicalKey.pageUp,
    'pagedown': LogicalKey.pageDown,
    'pgdn': LogicalKey.pageDown,
    'insert': LogicalKey.insert,
    'ins': LogicalKey.insert,
    'space': LogicalKey.space,
    'f1': LogicalKey.f1,
    'f2': LogicalKey.f2,
    'f3': LogicalKey.f3,
    'f4': LogicalKey.f4,
    'f5': LogicalKey.f5,
    'f6': LogicalKey.f6,
    'f7': LogicalKey.f7,
    'f8': LogicalKey.f8,
    'f9': LogicalKey.f9,
    'f10': LogicalKey.f10,
    'f11': LogicalKey.f11,
    'f12': LogicalKey.f12,
  };

  @override
  int get hashCode => Object.hash(key, character, ctrl, alt, shift);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Hotkey &&
          key == other.key &&
          character == other.character &&
          ctrl == other.ctrl &&
          alt == other.alt &&
          shift == other.shift;

  /// Returns a bracketed display string such as `[r]`, `[Ctrl+S]`, or `[Esc]`.
  String describe() {
    final parts = <String>[
      if (ctrl) 'Ctrl',
      if (alt) 'Alt',
      if (shift) 'Shift',
    ];
    final keyLabel = switch (key) {
      LogicalKey.arrowUp => '↑',
      LogicalKey.arrowDown => '↓',
      LogicalKey.arrowLeft => '←',
      LogicalKey.arrowRight => '→',
      LogicalKey.enter => 'Enter',
      LogicalKey.escape => 'Esc',
      LogicalKey.tab => 'Tab',
      LogicalKey.backspace => 'Backspace',
      LogicalKey.delete => 'Del',
      LogicalKey.home => 'Home',
      LogicalKey.end => 'End',
      LogicalKey.pageUp => 'PgUp',
      LogicalKey.pageDown => 'PgDn',
      LogicalKey.insert => 'Ins',
      LogicalKey.space => 'Space',
      LogicalKey.character =>
        ctrl ? (character ?? '').toUpperCase() : (character ?? ''),
      _ => key.name.toUpperCase(),
    };
    parts.add(keyLabel);
    return '[${parts.join('+')}]';
  }

  /// Whether this hotkey matches [event].
  bool matches(KeyEvent event) {
    if (key != event.key || ctrl != event.ctrl || alt != event.alt) {
      return false;
    }
    if (key == LogicalKey.character) {
      // Shift is already encoded in the character case unless ctrl/alt is used.
      if (ctrl || alt) {
        return shift == event.shift &&
            character?.toLowerCase() == event.character?.toLowerCase();
      }
      return character == event.character;
    }
    return shift == event.shift;
  }

  @override
  String toString() => label == null
      ? 'Hotkey(${describe()})'
      : 'Hotkey(${describe()}, "$label")';
}
