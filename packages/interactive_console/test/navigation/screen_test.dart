import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('Screen & hotkeys', () {
    tearDown(() {
      Screen.onMaybePop = null;
      Screen.onShowHelp = null;
    });

    testWidgets('ESC pops when canPop is true and not overridden', (
      tester,
    ) async {
      var pops = 0;
      Screen.onMaybePop = (_) {
        pops++;
        return true;
      };

      await tester.pumpWidget(const Screen(title: 'Home', child: Text('Body')));

      await tester.sendKey(LogicalKey.escape);
      expect(pops, 1);
    });

    testWidgets('canPop: false prevents ESC from popping', (tester) async {
      var pops = 0;
      Screen.onMaybePop = (_) {
        pops++;
        return true;
      };

      await tester.pumpWidget(const Screen(canPop: false, child: Text('Body')));

      await tester.sendKey(LogicalKey.escape);
      expect(pops, 0);
    });

    testWidgets('explicit ESC -> null consumes ESC without popping', (
      tester,
    ) async {
      var pops = 0;
      Screen.onMaybePop = (_) {
        pops++;
        return true;
      };

      await tester.pumpWidget(
        Screen(hotkeys: {Hotkey.escape: null}, child: const Text('Body')),
      );

      await tester.sendKey(LogicalKey.escape);
      expect(pops, 0);
    });

    testWidgets('explicit ESC -> callback runs instead of popping', (
      tester,
    ) async {
      var pops = 0;
      var custom = 0;
      Screen.onMaybePop = (_) {
        pops++;
        return true;
      };

      await tester.pumpWidget(
        Screen(
          hotkeys: {Hotkey.escape: () => custom++},
          child: const Text('Body'),
        ),
      );

      await tester.sendKey(LogicalKey.escape);
      expect(pops, 0);
      expect(custom, 1);
    });

    testWidgets('registers Button shortcuts and ? help override', (
      tester,
    ) async {
      var saves = 0;
      var helps = 0;
      var questionCustom = 0;
      Screen.onShowHelp = (_, _) => helps++;

      await tester.pumpWidget(
        Screen(
          hotkeys: {const Hotkey.char('?'): () => questionCustom++},
          child: Button.text(
            'Save',
            onActivate: () => saves++,
            shortcut: const Hotkey.ctrl('s', label: 'Save'),
          ),
        ),
      );

      await tester.sendKey(LogicalKey.character, character: 's', ctrl: true);
      expect(saves, 1);

      // '?' was overridden, so custom callback runs instead of help.
      await tester.sendKey(LogicalKey.character, character: '?');
      expect(questionCustom, 1);
      expect(helps, 0);

      // F1 was not overridden, so it still opens help.
      await tester.sendKey(LogicalKey.f1);
      expect(helps, 1);
    });
  });
}
