import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('DotLeader & LeaderRow', () {
    test('formatDotGap matches run_builder behavior', () {
      expect(formatDotGap(0), '');
      expect(formatDotGap(1), ' ');
      expect(formatDotGap(2), '  ');
      expect(formatDotGap(3), ' . ');
      expect(formatDotGap(6), ' .... ');
    });

    testWidgets('LeaderRow fills gap with dots and truncates left first', (
      tester,
    ) async {
      await tester.pumpWidget(
        const LeaderRow(left: Text('my_pkg'), right: Text('complete')),
        size: const Size(20, 1),
      );

      expect(tester.lines, ['my_pkg .... complete']);

      await tester.pumpWidget(
        const LeaderRow(
          left: Text('very_long_package_name'),
          right: Text('complete'),
        ),
        size: const Size(20, 1),
      );

      expect(tester.lines, ['very_long_… complete']);
    });
  });
}
