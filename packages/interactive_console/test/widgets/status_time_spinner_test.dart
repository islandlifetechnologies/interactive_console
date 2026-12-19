import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('StatusText, time widgets, and Spinner', () {
    test('formats rounded tenths and clock times', () {
      expect(formatRoundedTenths(0), '0.0s');
      expect(formatRoundedTenths(1240), '1.2s');
      expect(formatRoundedTenths(1260), '1.3s');
      expect(formatClockTime(null), '--:--:--');
      expect(formatClockTime(DateTime(2026, 1, 1, 9, 5, 3)), '09:05:03');
    });

    testWidgets('StatusText and Badge apply theme colors', (tester) async {
      await tester.pumpWidget(
        const Row(
          spacing: 1,
          children: [
            StatusText('complete', level: StatusLevel.success),
            Badge('ERR', level: StatusLevel.error),
          ],
        ),
        size: const Size(20, 1),
      );

      expect(tester.lines[0].trimRight(), 'complete  ERR');
      expect(
        tester.cellAt(x: 0, y: 0).style.foreground,
        ConsoleThemeData.dark.success.foreground,
      );
      expect(
        tester.cellAt(x: 10, y: 0).style.foreground,
        ConsoleThemeData.dark.error.foreground,
      );
    });

    test(
      'Spinner and ElapsedText advance deterministically with fake_async',
      () {
        fakeAsync((async) {
          final term = FakeTerminal(size: const Size(20, 2));
          final fakeClock = async.getClock(DateTime(2026, 1, 1, 12));
          final start = fakeClock.now();
          final binding = ConsoleBinding(terminal: term);

          withClock(fakeClock, () {
            binding.attachRootWidget(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Spinner(
                    interval: Duration(milliseconds: 100),
                    label: 'Building',
                  ),
                  ElapsedText(
                    since: start,
                    updateInterval: const Duration(milliseconds: 100),
                  ),
                ],
              ),
            );

            expect(term.lines[0].trimRight(), '⠋ Building');
            expect(term.lines[1].trimRight(), '0.0s');

            async.elapse(const Duration(milliseconds: 116));
            expect(term.lines[0].trimRight(), '⠙ Building');
            expect(term.lines[1].trimRight(), '0.1s');
          });

          binding.dispose();
        });
      },
    );
  });
}
