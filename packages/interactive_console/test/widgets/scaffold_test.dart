import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('Scaffold', () {
    testWidgets(
      'reproduces run_builder layout: 100-wide header/footer, 60-capped body',
      (tester) async {
        await tester.pumpWidget(
          Scaffold(
            footer: const Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Divider(),
                ColoredBox(
                  color: Color.ansi256(235),
                  child: Row(
                    children: [
                      Text(' Web UI: http://localhost:12345'),
                      Spacer(),
                      Text('Last change: --:--:-- '),
                    ],
                  ),
                ),
              ],
            ),
            header: const Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ColoredBox(
                  color: Color.ansi256(236),
                  child: Text(
                    ' run_builder (/tmp/ws)',
                    style: TextStyle(bold: true),
                  ),
                ),
                Text(' Hotkeys: [r] Refresh  [q] Soft Quit'),
                Divider(),
              ],
            ),
            child: Align(
              alignment: Alignment.topLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 60),
                child: ColoredBox(
                  color: Color.black,
                  child: Row(
                    children: [
                      const Text(' my_pkg '),
                      Expanded(
                        child: Text(
                          '.' * 40,
                          maxWidth: 40,
                          overflow: TextOverflow.clip,
                        ),
                      ),
                      const Text(' complete '),
                    ],
                  ),
                ),
              ),
            ),
          ),
          size: const Size(100, 10),
        );

        final lines = tester.lines;
        expect(lines.length, 10);

        // Header bar and divider span full 100 columns.
        expect(lines[0].length, 100);
        expect(lines[0], startsWith(' run_builder (/tmp/ws)'));
        expect(
          tester.cellAt(x: 99, y: 0).style.background,
          const Color.ansi256(236),
        );
        expect(lines[2], '─' * 100);

        // Body row is capped at 60 columns while columns 60..99 remain blank.
        expect(lines[3].substring(0, 60), startsWith(' my_pkg '));
        expect(lines[3].substring(0, 60), endsWith(' complete '));
        expect(lines[3].substring(60).trim(), isEmpty);

        // Footer divider and bar pinned to the bottom two rows at full 100 width.
        expect(lines[8], '─' * 100);
        expect(lines[9].length, 100);
        expect(lines[9], startsWith(' Web UI: http://localhost:12345'));
        expect(lines[9], endsWith('Last change: --:--:-- '));
      },
    );
  });
}
