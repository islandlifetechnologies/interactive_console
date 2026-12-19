import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('TextBox', () {
    testWidgets('edits text, moves cursor, obscures, and submits', (
      tester,
    ) async {
      String? lastChanged;
      String? submitted;

      await tester.pumpWidget(
        Align(
          alignment: Alignment.topLeft,
          child: TextBox(
            maxWidth: 6,
            onChanged: (v) => lastChanged = v,
            onSubmitted: (v) => submitted = v,
            placeholder: 'Type',
          ),
        ),
        size: const Size(10, 1),
      );

      expect(tester.lines[0].substring(0, 4), 'Type');
      expect(tester.cellAt(x: 0, y: 0).style.inverse, isTrue);

      await tester.sendText('abcdefg');
      expect(lastChanged, 'abcdefg');
      // Horizontally scrolled to keep cursor visible within maxWidth=6.
      expect(tester.lines[0].substring(0, 6), 'cdefg ');
      expect(tester.cellAt(x: 5, y: 0).style.inverse, isTrue);

      await tester.sendKey(LogicalKey.arrowLeft);
      await tester.sendKey(LogicalKey.backspace);
      expect(lastChanged, 'abcdeg');

      await tester.sendKey(LogicalKey.enter);
      expect(submitted, 'abcdeg');
    });

    testWidgets('supports multi-line editing and Tab leaves TextBox', (
      tester,
    ) async {
      final controller = TextEditingController();

      await tester.pumpWidget(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextBox(controller: controller, maxHeight: 2, maxWidth: 10),
            Button.text('Next', onActivate: () {}),
          ],
        ),
        size: const Size(12, 3),
      );

      await tester.sendText('hi');
      await tester.sendKey(LogicalKey.enter);
      await tester.sendText('yo');
      expect(controller.text, 'hi\nyo');
      expect(tester.lines[0].trimRight(), 'hi');
      expect(tester.lines[1].trimRight(), 'yo');

      // Tab moves focus out of TextBox to Next button.
      await tester.tab();
      expect(tester.focused!.focusNode.debugLabel, 'Button');
    });

    testWidgets('obscures characters', (tester) async {
      await tester.pumpWidget(
        const TextBox(maxWidth: 8, obscure: true, value: 'secret'),
        size: const Size(10, 1),
      );

      expect(tester.lines[0].substring(0, 6), '••••••');
    });
  });
}
