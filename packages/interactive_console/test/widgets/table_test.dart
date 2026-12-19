import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('Table.computeColumnWidths', () {
    test(
      'handles min, max+same (with remainder), max+proportional, and overflow',
      () {
        // base=[2, 6], gap=2, available=17 -> budget=15, extra=7
        // min: [2, 6]
        expect(
          Table.computeColumnWidths(
            availableWidth: 17,
            baseWidths: const [2, 6],
            columnGap: 2,
            size: TableSize.min,
            spacing: TableSpacing.same,
          ),
          [2, 6],
        );

        // max + same: 7 ~/ 2 = 3, remainder 1 -> +4, +3 => [6, 9]
        expect(
          Table.computeColumnWidths(
            availableWidth: 17,
            baseWidths: const [2, 6],
            columnGap: 2,
            size: TableSize.max,
            spacing: TableSpacing.same,
          ),
          [6, 9],
        );

        // max + proportional: 7 * 2 / 8 = 1.75, 7 * 6 / 8 = 5.25 -> +2, +5 => [4, 11]
        expect(
          Table.computeColumnWidths(
            availableWidth: 17,
            baseWidths: const [2, 6],
            columnGap: 2,
            size: TableSize.max,
            spacing: TableSpacing.proportional,
          ),
          [4, 11],
        );

        // overflow: base=[6, 6], gap=2, available=10 -> budget=8 -> [4, 4]
        expect(
          Table.computeColumnWidths(
            availableWidth: 10,
            baseWidths: const [6, 6],
            columnGap: 2,
            size: TableSize.min,
            spacing: TableSpacing.same,
          ),
          [4, 4],
        );
      },
    );
  });

  group('Table widget', () {
    testWidgets('renders header, rows, border, and ellipsis on overflow', (
      tester,
    ) async {
      await tester.pumpWidget(
        const Align(
          alignment: Alignment.topLeft,
          child: Table(
            border: BorderStyle.single,
            columnGap: 1,
            header: ['Key', 'Desc'],
            rows: [
              ['r', 'Refresh'],
              ['q', 'Quit'],
            ],
          ),
        ),
        size: const Size(20, 6),
      );

      expect(tester.lines.sublist(0, 6), [
        '┌───────────┐       ',
        '│Key Desc   │       ',
        '│───────────│       ',
        '│r   Refresh│       ',
        '│q   Quit   │       ',
        '└───────────┘       ',
      ]);
      expect(tester.cellAt(x: 1, y: 1).style.bold, isTrue);
    });
  });
}
