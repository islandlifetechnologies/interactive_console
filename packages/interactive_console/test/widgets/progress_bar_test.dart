import 'package:fake_async/fake_async.dart';
import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('ProgressBar', () {
    testWidgets('renders determinate bar with sub-cell block and percent', (
      tester,
    ) async {
      await tester.pumpWidget(
        const ProgressBar(label: 'Build', value: 0.5, width: 10),
        size: const Size(24, 1),
      );

      expect(tester.lines[0].trimRight(), 'Build █████░░░░░  50%');

      await tester.pumpWidget(
        const ProgressBar(showPercent: false, value: 0.25, width: 10),
        size: const Size(12, 1),
      );
      expect(tester.lines[0].trimRight(), '██▌░░░░░░░');
    });

    test('animates indeterminate bar with fake_async', () {
      fakeAsync((async) {
        final term = FakeTerminal(size: const Size(10, 1));
        final binding = ConsoleBinding(terminal: term);
        binding.attachRootWidget(const ProgressBar(width: 8));

        final frame0 = term.lines[0].trimRight();
        expect(frame0, '██░░░░░░');

        async.elapse(const Duration(milliseconds: 100));
        expect(term.lines[0].trimRight(), '░██░░░░░');

        binding.dispose();
      });
    });
  });
}
