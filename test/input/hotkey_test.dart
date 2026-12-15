import 'package:interactive_console/interactive_console.dart';
import 'package:test/test.dart';

void main() {
  group('Hotkey', () {
    test('equality ignores label and is case-sensitive for chars', () {
      const a = Hotkey.char('q', label: 'Soft Quit');
      const b = Hotkey.char('q');
      const upper = Hotkey.char('Q', label: 'Force Quit');

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(upper));

      final map = <Hotkey, String?>{Hotkey.escape: null, a: 'quit'};
      expect(map.containsKey(Hotkey.escape), isTrue);
      expect(map[Hotkey.escape], isNull);
      expect(map[b], 'quit');
    });

    test('parses specs and describes keys', () {
      expect(Hotkey.parse('ctrl+s').describe(), '[Ctrl+S]');
      expect(Hotkey.parse('shift+tab').describe(), '[Shift+Tab]');
      expect(Hotkey.parse('esc').describe(), '[Esc]');
      expect(Hotkey.parse('f1').describe(), '[F1]');
      expect(Hotkey.parse('r').describe(), '[r]');
      expect(Hotkey.parse('Q').describe(), '[Q]');
      expect(Hotkey.parse('+').describe(), '[+]');
      expect(() => Hotkey.parse(''), throwsFormatException);
      expect(() => Hotkey.parse('bogus+a'), throwsFormatException);
    });

    test('matches KeyEvents accurately', () {
      const r = Hotkey.char('r');
      expect(
        r.matches(const KeyEvent(character: 'r', key: LogicalKey.character)),
        isTrue,
      );
      expect(
        r.matches(
          const KeyEvent(
            character: 'R',
            key: LogicalKey.character,
            shift: true,
          ),
        ),
        isFalse,
      );

      const ctrlS = Hotkey.ctrl('s');
      expect(
        ctrlS.matches(
          const KeyEvent(character: 's', ctrl: true, key: LogicalKey.character),
        ),
        isTrue,
      );
      expect(
        ctrlS.matches(
          const KeyEvent(character: 's', key: LogicalKey.character),
        ),
        isFalse,
      );
    });
  });
}
