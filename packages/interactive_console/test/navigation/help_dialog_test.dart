import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('HelpDialog & Screen help', () {
    testWidgets(
      'opens via F1/?, lists screen, focused, navigation, and global keys',
      (tester) async {
        final globalTester = WidgetTester(
          globalHotkeys: {const Hotkey.ctrl('q', label: 'Force Quit'): () {}},
          size: const Size(64, 24),
        );
        try {
          await globalTester.pumpWidget(
            Navigator(
              home: Screen(
                hotkeys: {const Hotkey.char('r', label: 'Refresh'): () {}},
                child: Button.text('Run', onActivate: () {}),
              ),
            ),
          );

          await globalTester.sendKey(LogicalKey.f1);
          expect(globalTester.hasText('Keyboard shortcuts'), isTrue);
          expect(globalTester.hasText('Refresh'), isTrue);
          expect(globalTester.hasText('Back'), isTrue); // implicit Esc
          expect(globalTester.hasText('Activate'), isTrue); // focused Button
          expect(globalTester.hasText('Force Quit'), isTrue); // global
          expect(globalTester.hasText('Navigation'), isTrue);

          // Close with Enter on autofocused Close button.
          await globalTester.sendKey(LogicalKey.enter);
          expect(globalTester.hasText('Keyboard shortcuts'), isFalse);

          // Re-open with '?' and close with '?'.
          await globalTester.sendKey(LogicalKey.character, character: '?');
          expect(globalTester.hasText('Keyboard shortcuts'), isTrue);
          await globalTester.sendKey(LogicalKey.character, character: '?');
          expect(globalTester.hasText('Keyboard shortcuts'), isFalse);
        } finally {
          globalTester.dispose();
        }
      },
    );

    testWidgets('overriding ? disables help on ? but not on F1', (
      tester,
    ) async {
      var customHits = 0;

      await tester.pumpWidget(
        Navigator(
          home: Screen(
            hotkeys: {const Hotkey.char('?'): () => customHits++},
            child: const Text('Main'),
          ),
        ),
        size: const Size(60, 18),
      );

      await tester.sendKey(LogicalKey.character, character: '?');
      expect(customHits, 1);
      expect(tester.hasText('Keyboard shortcuts'), isFalse);

      await tester.sendKey(LogicalKey.f1);
      expect(tester.hasText('Keyboard shortcuts'), isTrue);
    });
  });
}
