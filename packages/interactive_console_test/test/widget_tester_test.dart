import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

class const _Greeting({super.key, required final String text})
    extends RenderWidget {
  @override
  Size layout(BoxConstraints constraints, RenderLayoutContext context) =>
      constraints.biggest;

  @override
  void paint(PaintContext context) {
    context.canvas.drawText(
      offset: Offset.zero,
      style: const TextStyle(bold: true, foreground: Color.green),
      text: text,
    );
  }

  @override
  String toString() => 'Greeting($text)';
}

void main() {
  testWidgets(
    'WidgetTester pumps widgets, inspects lines/cells, resizes, and finds',
    (tester) async {
      await tester.pumpWidget(const _Greeting(key: Key('g'), text: 'Hi!'));

      expect(tester.hasText('Hi!'), isTrue);
      expect(tester.lines[0].trimRight(), 'Hi!');
      expect(tester.cellAt(x: 0, y: 0).style.bold, isTrue);
      expect(tester.cellAt(x: 0, y: 0).style.foreground, Color.green);

      expect(tester.findElements(find.byKey(const Key('g'))).length, 1);
      expect(tester.findElements(find.byType<_Greeting>()).length, 1);
      expect(tester.findElements(find.text('Hi!')).length, 1);

      await tester.resize(const Size(30, 5));
      expect(tester.lines.length, 5);
      expect(tester.lines[0].length, 30);
    },
    size: const Size(20, 4),
  );
}
