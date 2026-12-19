import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('Theme & ConsoleThemeData', () {
    test('auto detects dark and light from COLORFGBG', () {
      expect(ConsoleThemeData.auto(const {}).name, 'dark');
      expect(ConsoleThemeData.auto(const {'COLORFGBG': '0;15'}).name, 'light');
      expect(ConsoleThemeData.auto(const {'COLORFGBG': '15;0'}).name, 'dark');
    });

    testWidgets('Theme.of and context.theme propagate and update', (
      tester,
    ) async {
      await tester.pumpWidget(
        Theme(
          data: ConsoleThemeData.light,
          child: Builder(
            builder: (context) =>
                Text(context.theme.name, style: context.theme.accent),
          ),
        ),
        size: const Size(10, 1),
      );

      expect(tester.lines, ['light     ']);
      expect(
        tester.cellAt(x: 0, y: 0).style.foreground,
        ConsoleThemeData.light.accent.foreground,
      );
    });
  });
}
