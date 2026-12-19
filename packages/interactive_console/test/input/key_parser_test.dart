import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:interactive_console/interactive_console.dart';
import 'package:test/test.dart';

void main() {
  group('KeyParser', () {
    test(
      'parses CSI, SS3, modifiers, ctrl letters, DEL/BS, and UTF-8',
      () async {
        final cases = <(List<int>, List<ConsoleInputEvent>)>[
          // CSI arrows
          ([0x1B, 0x5B, 0x41], [const KeyEvent(key: LogicalKey.arrowUp)]),
          ([0x1B, 0x5B, 0x42], [const KeyEvent(key: LogicalKey.arrowDown)]),
          ([0x1B, 0x5B, 0x43], [const KeyEvent(key: LogicalKey.arrowRight)]),
          ([0x1B, 0x5B, 0x44], [const KeyEvent(key: LogicalKey.arrowLeft)]),
          // SS3 arrows and F1..F4
          ([0x1B, 0x4F, 0x41], [const KeyEvent(key: LogicalKey.arrowUp)]),
          ([0x1B, 0x4F, 0x50], [const KeyEvent(key: LogicalKey.f1)]),
          ([0x1B, 0x4F, 0x53], [const KeyEvent(key: LogicalKey.f4)]),
          // Modifier params: Ctrl+Up (1;5A), Shift+Tab (Z)
          (
            utf8.encode('\x1b[1;5A'),
            [const KeyEvent(ctrl: true, key: LogicalKey.arrowUp)],
          ),
          (
            utf8.encode('\x1b[Z'),
            [const KeyEvent(key: LogicalKey.tab, shift: true)],
          ),
          // PageUp/Delete/F5
          (utf8.encode('\x1b[5~'), [const KeyEvent(key: LogicalKey.pageUp)]),
          (utf8.encode('\x1b[3~'), [const KeyEvent(key: LogicalKey.delete)]),
          (utf8.encode('\x1b[15~'), [const KeyEvent(key: LogicalKey.f5)]),
          // Ctrl+C, Ctrl+S, Tab, Enter, Space, Backspace (BS & DEL)
          (
            [3],
            [
              const KeyEvent(
                character: 'c',
                ctrl: true,
                key: LogicalKey.character,
              ),
            ],
          ),
          (
            [19],
            [
              const KeyEvent(
                character: 's',
                ctrl: true,
                key: LogicalKey.character,
              ),
            ],
          ),
          ([9], [const KeyEvent(key: LogicalKey.tab)]),
          ([13], [const KeyEvent(key: LogicalKey.enter)]),
          ([32], [const KeyEvent(character: ' ', key: LogicalKey.space)]),
          ([8], [const KeyEvent(key: LogicalKey.backspace)]),
          ([127], [const KeyEvent(key: LogicalKey.backspace)]),
          // Alt+a
          (
            [0x1B, 97],
            [
              const KeyEvent(
                alt: true,
                character: 'a',
                key: LogicalKey.character,
              ),
            ],
          ),
        ];

        for (final (bytes, expected) in cases) {
          final parser = KeyParser();
          final events = <ConsoleInputEvent>[];
          parser.events.listen(events.add);
          parser.addBytes(bytes);
          await pumpEventQueue();
          expect(events, expected, reason: 'bytes=$bytes');
          parser.dispose();
        }
      },
    );

    test('handles multi-byte UTF-8 split across chunks', () async {
      final parser = KeyParser();
      final events = <ConsoleInputEvent>[];
      parser.events.listen(events.add);

      final bytes = utf8.encode('🚀'); // 4 bytes
      parser.addBytes(bytes.sublist(0, 2));
      await pumpEventQueue();
      expect(events, isEmpty);
      parser.addBytes(bytes.sublist(2));
      await pumpEventQueue();
      expect(events, [
        const KeyEvent(character: '🚀', key: LogicalKey.character),
      ]);
      parser.dispose();
    });

    test('handles bracketed paste as a single PasteEvent', () async {
      final parser = KeyParser();
      final events = <ConsoleInputEvent>[];
      parser.events.listen(events.add);

      parser.addBytes(utf8.encode('\x1b[200~hello\nworld\x1b[201~'));
      await pumpEventQueue();
      expect(events, [const PasteEvent('hello\nworld')]);
      parser.dispose();
    });

    test('disambiguates lone ESC with timeout using fake_async', () {
      fakeAsync((async) {
        final parser = KeyParser(
          escapeTimeout: const Duration(milliseconds: 50),
        );
        final events = <ConsoleInputEvent>[];
        parser.events.listen(events.add);

        parser.addBytes([0x1B]);
        async.elapse(const Duration(milliseconds: 49));
        expect(events, isEmpty);

        async.elapse(const Duration(milliseconds: 1));
        expect(events, [const KeyEvent(key: LogicalKey.escape)]);

        // Sequence arriving before timeout cancels ESC and parses normally.
        events.clear();
        parser.addBytes([0x1B]);
        async.elapse(const Duration(milliseconds: 20));
        parser.addBytes([0x5B, 0x41]);
        async.elapse(const Duration(milliseconds: 50));
        expect(events, [const KeyEvent(key: LogicalKey.arrowUp)]);

        parser.dispose();
      });
    });
  });
}
