import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('Visibility', () {
    testWidgets(
      'hides child, respects maintainSize, and skips hidden interactive widgets',
      (tester) async {
        final showMiddle = ValueNotifier<bool>(false);

        await tester.pumpWidget(
          ValueListenableBuilder<bool>(
            valueListenable: showMiddle,
            builder: (_, visible, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Button.text('First', onActivate: () {}),
                Visibility(
                  visible: visible,
                  child: Button.text('Hidden', onActivate: () {}),
                ),
                Visibility(
                  maintainSize: true,
                  visible: visible,
                  child: Button.text('SpacerBtn', onActivate: () {}),
                ),
                Button.text('Last', onActivate: () {}),
              ],
            ),
          ),
          size: const Size(20, 5),
        );

        // Collapsed row 1 (no maintainSize), blank row 1 for SpacerBtn, Last at row 2.
        expect(tester.lines[0].trimRight(), '[ First ]');
        expect(tester.lines[1].trimRight(), '');
        expect(tester.lines[2].trimRight(), '[ Last ]');

        // Only First and Last are reachable.
        expect(tester.interactiveWidgets.length, 2);
        await tester.tab();
        expect(tester.hasText('Last'), isTrue);

        // Reveal both hidden buttons -> all 4 become reachable.
        showMiddle.value = true;
        await tester.pump();
        expect(tester.interactiveWidgets.length, 4);
        expect(tester.hasText('Hidden'), isTrue);
        expect(tester.hasText('SpacerBtn'), isTrue);

        showMiddle.dispose();
      },
    );
  });
}
