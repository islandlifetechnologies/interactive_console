import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('Performance', () {
    testWidgets('1000-row ListView.builder renders a frame in under 5 ms', (
      tester,
    ) async {
      await tester.pumpWidget(
        ListView.builder(
          autofocus: true,
          itemCount: 1000,
          itemBuilder: (_, index) => Text('Row $index: status OK'),
        ),
      );
      expect(tester.hasText('Row 0: status OK'), isTrue);

      // Warm up JIT.
      for (var i = 0; i < 5; i++) {
        await tester.sendKey(LogicalKey.pageDown);
      }

      const iterations = 20;
      final sw = Stopwatch()..start();
      for (var i = 0; i < iterations; i++) {
        await tester.sendKey(
          i.isEven ? LogicalKey.pageDown : LogicalKey.pageUp,
        );
      }
      sw.stop();

      final avgMs = sw.elapsedMicroseconds / (iterations * 1000.0);
      expect(avgMs, lessThan(5.0));
    });
  });
}
