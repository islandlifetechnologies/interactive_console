import 'dart:async';

import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('Dialog & DialogRoute', () {
    testWidgets(
      'traps Tab, blocks screen hotkeys, dims background, and restores focus',
      (tester) async {
        late BuildContext screenCtx;
        var screenHotkeyHits = 0;
        String? dialogResult;

        await tester.pumpWidget(
          Navigator(
            home: Builder(
              builder: (context) {
                screenCtx = context;
                return Screen(
                  canPop: false,
                  hotkeys: {const Hotkey.char('r'): () => screenHotkeyHits++},
                  child: Column(
                    children: [
                      const Text('Background'),
                      Button.text('Open', onActivate: () {}),
                    ],
                  ),
                );
              },
            ),
          ),
          size: const Size(30, 9),
        );

        final openBtnNode = tester.focused!.focusNode;

        unawaited(
          showDialog<String>(
            screenCtx,
            builder: (ctx) => Dialog(
              title: 'Confirm',
              child: Row(
                spacing: 1,
                children: [
                  Button.text(
                    'Yes',
                    onActivate: () => Navigator.of(ctx).pop('yes'),
                  ),
                  Button.text(
                    'No',
                    onActivate: () => Navigator.of(ctx).pop('no'),
                  ),
                ],
              ),
            ),
          ).then((v) => dialogResult = v),
        );
        await tester.pump();

        // Dialog is visible and background is dimmed.
        expect(tester.hasText('Confirm'), isTrue);
        expect(tester.hasText('Yes'), isTrue);
        expect(tester.cellAt(x: 0, y: 0).style.dim, isTrue);

        // Screen hotkey 'r' is blocked while dialog is open.
        await tester.sendKey(LogicalKey.character, character: 'r');
        expect(screenHotkeyHits, 0);

        // Tab cycles only between Yes and No inside the dialog.
        expect(tester.interactiveWidgets.length, 2);
        await tester.tab(); // -> No
        await tester.tab(); // wraps -> Yes
        await tester.sendKey(LogicalKey.enter);
        await tester.pump();

        expect(dialogResult, 'yes');
        expect(tester.hasText('Confirm'), isFalse);
        expect(openBtnNode.hasFocus, isTrue);
      },
    );

    testWidgets('ESC closes dialog when barrierDismissible is true', (
      tester,
    ) async {
      late BuildContext screenCtx;

      await tester.pumpWidget(
        Navigator(
          home: Builder(
            builder: (context) {
              screenCtx = context;
              return const Screen(child: Text('Home'));
            },
          ),
        ),
        size: const Size(30, 9),
      );

      unawaited(
        showDialog<void>(
          screenCtx,
          builder: (_) => const Dialog(child: Text('Info')),
        ),
      );
      await tester.pump();
      expect(tester.hasText('Info'), isTrue);

      await tester.sendKey(LogicalKey.escape);
      expect(tester.hasText('Info'), isFalse);
      expect(tester.hasText('Home'), isTrue);
    });
  });
}
