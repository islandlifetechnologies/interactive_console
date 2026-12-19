import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('Button', () {
    testWidgets(
      'renders [ label ], fires onActivate on Enter/Space, skips disabled',
      (tester) async {
        final log = <String>[];

        await tester.pumpWidget(
          Row(
            spacing: 1,
            children: [
              Button.text('OK', onActivate: () => log.add('ok')),
              Button.text('Disabled'),
              Button.text('Cancel', onActivate: () => log.add('cancel')),
            ],
          ),
          size: const Size(30, 1),
        );

        expect(tester.lines[0].trimRight(), '[ OK ] [ Disabled ] [ Cancel ]');
        // Focused style on first button.
        expect(
          tester.cellAt(x: 0, y: 0).style.background,
          ConsoleThemeData.dark.focus.background,
        );
        // Disabled button uses disabled style.
        expect(tester.cellAt(x: 7, y: 0).style.dim, isTrue);

        // Enter activates OK.
        await tester.sendKey(LogicalKey.enter);
        expect(log, ['ok']);

        // ArrowRight skips Disabled and moves to Cancel.
        await tester.sendKey(LogicalKey.arrowRight);
        await tester.sendKey(LogicalKey.space);
        expect(log, ['ok', 'cancel']);
      },
    );

    testWidgets('navigates between buttons in a Column with Up/Down', (
      tester,
    ) async {
      final log = <String>[];

      await tester.pumpWidget(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Button.text('First', onActivate: () => log.add('1')),
            Button.text('Second', onActivate: () => log.add('2')),
          ],
        ),
        size: const Size(15, 2),
      );

      await tester.sendKey(LogicalKey.arrowDown);
      await tester.sendKey(LogicalKey.enter);
      expect(log, ['2']);

      await tester.sendKey(LogicalKey.arrowUp);
      await tester.sendKey(LogicalKey.enter);
      expect(log, ['2', '1']);
    });
  });
}
