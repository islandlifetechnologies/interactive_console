import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('ScrollView & ScrollController', () {
    testWidgets('scrolls with keys and renders scrollbar when overflowing', (
      tester,
    ) async {
      final controller = ScrollController();

      await tester.pumpWidget(
        ScrollView(
          controller: controller,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [for (var i = 0; i < 6; i++) Text('Row $i')],
          ),
        ),
        size: const Size(10, 3),
      );

      expect(controller.canScroll, isTrue);
      expect(controller.maxOffset, 3);
      expect(tester.lines[0].substring(0, 5), 'Row 0');
      expect(tester.lines[2].substring(0, 5), 'Row 2');
      // Scrollbar on last column.
      expect(tester.cellAt(x: 9, y: 0).grapheme, '▐');

      await tester.sendKey(LogicalKey.arrowDown);
      expect(controller.offset, 1);
      expect(tester.lines[0].substring(0, 5), 'Row 1');

      await tester.sendKey(LogicalKey.end);
      expect(controller.offset, 3);
      expect(tester.lines[2].substring(0, 5), 'Row 5');

      await tester.sendKey(LogicalKey.home);
      expect(controller.offset, 0);
    });

    testWidgets('tabbing to an off-screen Button scrolls it into view', (
      tester,
    ) async {
      final controller = ScrollController();

      await tester.pumpWidget(
        ScrollView(
          controller: controller,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < 5; i++)
                Button.text('Btn $i', onActivate: () {}),
            ],
          ),
        ),
        size: const Size(14, 2),
      );

      // Initially ScrollView or Btn 0 is visible; tab through to Btn 4.
      for (var i = 0; i < 5; i++) {
        await tester.tab();
      }
      expect(tester.hasText('Btn 4'), isTrue);
      expect(controller.offset, greaterThan(0));
    });
  });
}
