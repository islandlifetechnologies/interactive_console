import 'dart:async';

import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('AlertDialog & ConfirmDialog', () {
    testWidgets(
      'renders title, divider, child, and navigates actions with arrows and Tab',
      (tester) async {
        late BuildContext screenCtx;
        String? result;

        await tester.pumpWidget(
          Navigator(
            home: Builder(
              builder: (context) {
                screenCtx = context;
                return const Screen(child: Text('Home'));
              },
            ),
          ),
          size: const Size(36, 11),
        );

        unawaited(
          showAlertDialog<String>(
            screenCtx,
            actions: [
              Button.text(
                'Cancel',
                onActivate: () => Navigator.of(screenCtx).pop('cancel'),
              ),
              Button.text(
                'Apply',
                onActivate: () => Navigator.of(screenCtx).pop('apply'),
              ),
            ],
            child: Row(
              children: [
                const Text('Mode: '),
                Focusable(key: const Key('mode'), child: const Text('fast')),
              ],
            ),
            title: const Text('Update'),
          ).then((v) => result = v),
        );
        await tester.pump();

        expect(tester.hasText('Update'), isTrue);
        expect(tester.hasText('Mode: '), isTrue);
        expect(tester.hasText('[ Cancel ]'), isTrue);
        expect(tester.hasText('[ Apply ]'), isTrue);

        // Initial focus is on child's interactive widget ('mode'), then Tab -> Cancel -> Apply.
        expect((tester.focused! as State).widget.key, const Key('mode'));
        await tester.tab(); // -> Cancel
        await tester.sendKey(LogicalKey.arrowRight); // -> Apply
        await tester.sendKey(LogicalKey.enter);
        await tester.pump();

        expect(result, 'apply');
      },
    );

    testWidgets('showConfirmDialog returns true on OK and false on ESC', (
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
        size: const Size(36, 11),
      );

      bool? confirmed;
      unawaited(
        showConfirmDialog(
          screenCtx,
          message: 'Clean all?',
          title: 'Confirm',
        ).then((v) => confirmed = v),
      );
      await tester.pump();

      // Non-destructive autofocuses OK.
      await tester.sendKey(LogicalKey.enter);
      await tester.pump();
      expect(confirmed, isTrue);

      // ESC returns false.
      bool? dismissed;
      unawaited(
        showConfirmDialog(
          screenCtx,
          destructive: true,
          message: 'Delete?',
          title: 'Danger',
        ).then((v) => dismissed = v),
      );
      await tester.pump();
      await tester.sendKey(LogicalKey.escape);
      await tester.pump();
      expect(dismissed, isFalse);
    });
  });
}
