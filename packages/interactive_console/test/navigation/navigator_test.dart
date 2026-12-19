import 'dart:async';

import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('Navigator & Overlay', () {
    testWidgets('push, pop with typed result, and focus restore', (
      tester,
    ) async {
      late BuildContext homeCtx;
      int? result;

      await tester.pumpWidget(
        Navigator(
          home: Builder(
            builder: (context) {
              homeCtx = context;
              return Screen(
                canPop: false,
                child: Column(
                  children: [
                    Button.text('First', onActivate: () {}),
                    Button.text('Second', onActivate: () {}),
                  ],
                ),
              );
            },
          ),
        ),
        size: const Size(20, 4),
      );

      // Focus Second button on home screen.
      await tester.tab();
      expect((tester.focused! as State).widget.toString(), isNotEmpty);
      final secondBtnNode = tester.focused!.focusNode;

      // Push second screen.
      final future = Navigator.of(homeCtx).pushWidget<int>(
        (ctx) => Screen(
          child: Button.text(
            'Return 42',
            onActivate: () => Navigator.of(ctx).pop(42),
          ),
        ),
      );
      unawaited(future.then((v) => result = v));
      await tester.pump();
      expect(tester.hasText('Return 42'), isTrue);

      // Activate button to pop with 42.
      await tester.sendKey(LogicalKey.enter);
      await tester.pump();
      expect(result, 42);
      expect(tester.hasText('First'), isTrue);
      expect(secondBtnNode.hasFocus, isTrue);
    });

    testWidgets('ESC pops top screen and Overlay renders above routes', (
      tester,
    ) async {
      late BuildContext navCtx;

      await tester.pumpWidget(
        Navigator(
          home: Builder(
            builder: (context) {
              navCtx = context;
              return const Screen(child: Text('Home'));
            },
          ),
        ),
        size: const Size(20, 3),
      );

      unawaited(
        Navigator.of(navCtx)
            .pushWidget<void>((_) => const Screen(child: Text('Detail'))),
      );
      await tester.pump();
      expect(tester.hasText('Detail'), isTrue);

      await tester.sendKey(LogicalKey.escape);
      expect(tester.hasText('Home'), isTrue);

      // Overlay renders above the active route.
      final entry = OverlayEntry(
        builder: (_) =>
            const Align(alignment: Alignment.bottomRight, child: Text('TOAST')),
      );
      Overlay.of(navCtx).insert(entry);
      await tester.pump();
      expect(tester.hasText('TOAST'), isTrue);
      entry.remove();
      await tester.pump();
      expect(tester.hasText('TOAST'), isFalse);
    });
  });
}
