import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('Focus core & dispatch order', () {
    testWidgets(
      'dispatches in order: focused node -> traversal -> screen -> global',
      (tester) async {
        final log = <String>[];
        var consumeInNode = true;
        var consumeInTraversal = true;
        var consumeInScreen = true;

        final globalTester = WidgetTester(
          globalHotkeys: {const Hotkey.char('a'): () => log.add('global')},
          size: const Size(20, 2),
        );
        try {
          await globalTester.pumpWidget(
            Builder(
              builder: (context) {
                final scope = FocusScope.of(context);
                final manager = FocusManagerScope.of(context);
                manager.onTraversal = (_, _) {
                  log.add('traversal');
                  return consumeInTraversal
                      ? KeyResult.handled
                      : KeyResult.ignored;
                };
                scope.onScreenHotkey = (_) {
                  log.add('screen');
                  return consumeInScreen
                      ? KeyResult.handled
                      : KeyResult.ignored;
                };
                final node = FocusNode(
                  onKey: (_) {
                    log.add('node');
                    return consumeInNode
                        ? KeyResult.handled
                        : KeyResult.ignored;
                  },
                );
                scope.register(node);
                scope.setFocus(node);
                return const Text('Ready');
              },
            ),
          );

          await globalTester.sendKey(LogicalKey.character, character: 'a');
          expect(log, ['node']);

          log.clear();
          consumeInNode = false;
          await globalTester.sendKey(LogicalKey.character, character: 'a');
          expect(log, ['node', 'traversal']);

          log.clear();
          consumeInTraversal = false;
          await globalTester.sendKey(LogicalKey.character, character: 'a');
          expect(log, ['node', 'traversal', 'screen']);

          log.clear();
          consumeInScreen = false;
          await globalTester.sendKey(LogicalKey.character, character: 'a');
          expect(log, ['node', 'traversal', 'screen', 'global']);
        } finally {
          globalTester.dispose();
        }
      },
    );

    test('modal FocusScope traps keys from lower scopes', () {
      final manager = FocusManager();
      final log = <String>[];

      final base = FocusScopeNode(
        onScreenHotkey: (_) {
          log.add('base');
          return KeyResult.handled;
        },
      );
      final modal = FocusScopeNode(
        isModal: true,
        onScreenHotkey: (_) {
          log.add('modal');
          return KeyResult.ignored;
        },
      );

      manager.pushScope(base);
      manager.pushScope(modal);

      // Modal traps keys even when it returns ignored.
      final handled = manager.dispatchKey(
        const KeyEvent(character: 'x', key: LogicalKey.character),
      );
      expect(handled, isTrue);
      expect(log, ['modal']);

      // Ctrl+C still escapes modal scopes for app exit.
      final ctrlCHandled = manager.dispatchKey(
        const KeyEvent(character: 'c', ctrl: true, key: LogicalKey.character),
      );
      expect(ctrlCHandled, isFalse);
    });
  });
}
