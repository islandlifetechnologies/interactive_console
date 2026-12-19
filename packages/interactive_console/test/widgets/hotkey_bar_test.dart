import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('HotkeyBar & KeyHint', () {
    testWidgets('HotkeyBar reads Screen hotkeys and truncates to width', (
      tester,
    ) async {
      await tester.pumpWidget(
        Screen(
          hotkeys: {
            const Hotkey.char('r', label: 'Refresh'): () {},
            const Hotkey.char('q', label: 'Quit'): () {},
          },
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [HotkeyBar()],
          ),
        ),
        size: const Size(60, 2),
      );

      expect(tester.lines[0], contains('[r] Refresh'));
      expect(tester.lines[0], contains('[q] Quit'));
      expect(tester.lines[0], contains('[?] Help'));
    });

    testWidgets('KeyHint renders single hotkey and focused widget bindings', (
      tester,
    ) async {
      await tester.pumpWidget(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const KeyHint(hotkey: Hotkey.char('s', label: 'Save')),
            Button.text('OK', onActivate: () {}),
            const KeyHint.focused(),
          ],
        ),
        size: const Size(40, 3),
      );

      expect(tester.lines[0].trimRight(), '[s] Save');
      expect(tester.lines[2].trimRight(), '[Enter] Activate  [Space] Activate');
    });
  });
}
