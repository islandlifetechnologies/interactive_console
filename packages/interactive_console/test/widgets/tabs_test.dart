import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('Tabs', () {
    testWidgets(
      'switches tabs with arrows, mounts only active child, and Tab reaches content',
      (tester) async {
        var selectedIdx = 0;

        await tester.pumpWidget(
          Tabs(
            onChanged: (i) => selectedIdx = i,
            tabs: [
              Tab(
                child: Button.text('Btn1', onActivate: () {}),
                label: 'One',
              ),
              Tab(
                child: Button.text('Btn2', onActivate: () {}),
                label: 'Two',
              ),
            ],
          ),
          size: const Size(20, 4),
        );

        expect(tester.hasText('One'), isTrue);
        expect(tester.hasText('Btn1'), isTrue);
        expect(tester.hasText('Btn2'), isFalse);

        // ArrowRight switches to tab Two.
        await tester.sendKey(LogicalKey.arrowRight);
        expect(selectedIdx, 1);
        expect(tester.hasText('Btn2'), isTrue);
        expect(tester.hasText('Btn1'), isFalse);

        // Tab moves focus from Tabs bar into Btn2.
        await tester.tab();
        expect(tester.focused!.focusNode.debugLabel, 'Button');
      },
    );
  });
}
