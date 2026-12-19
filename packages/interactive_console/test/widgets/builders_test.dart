import 'dart:async';

import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('Notifiers & async builders', () {
    testWidgets('ValueNotifier & ValueListenableBuilder rebuild on change', (
      tester,
    ) async {
      final count = ValueNotifier<int>(0);

      await tester.pumpWidget(
        ValueListenableBuilder<int>(
          valueListenable: count,
          builder: (_, value, _) => Text('Count: $value'),
        ),
        size: const Size(15, 1),
      );

      expect(tester.lines[0].trimRight(), 'Count: 0');
      count.value = 3;
      await tester.pump();
      expect(tester.lines[0].trimRight(), 'Count: 3');
      count.dispose();
    });

    testWidgets('StreamBuilder updates on stream events and completion', (
      tester,
    ) async {
      final controller = StreamController<String>();

      await tester.pumpWidget(
        StreamBuilder<String>(
          initialData: 'idle',
          stream: controller.stream,
          builder: (_, snap) =>
              Text('${snap.connectionState.name}:${snap.data}'),
        ),
        size: const Size(20, 1),
      );

      expect(tester.lines[0].trimRight(), 'waiting:idle');

      controller.add('running');
      await tester.pump();
      expect(tester.lines[0].trimRight(), 'active:running');

      await controller.close();
      await tester.pump();
      expect(tester.lines[0].trimRight(), 'done:running');
    });

    testWidgets('FutureBuilder transitions from waiting to done', (
      tester,
    ) async {
      final completer = Completer<String>();

      await tester.pumpWidget(
        FutureBuilder<String>(
          future: completer.future,
          builder: (_, snap) =>
              Text(snap.hasData ? snap.data! : snap.connectionState.name),
        ),
        size: const Size(15, 1),
      );

      expect(tester.lines[0].trimRight(), 'waiting');
      completer.complete('ok');
      await tester.pump();
      expect(tester.lines[0].trimRight(), 'ok');
    });
  });
}
