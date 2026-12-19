import 'package:fake_async/fake_async.dart';
import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('Toast', () {
    test('displays and auto-dismisses after duration', () {
      fakeAsync((async) {
        BuildContext? captured;
        final tester = WidgetTester(size: const Size(60, 12));
        try {
          tester.pumpWidget(
            Overlay(
              child: Builder(
                builder: (context) {
                  captured = context;
                  return const Align(
                    alignment: Alignment.center,
                    child: Text('Main body'),
                  );
                },
              ),
            ),
          );
          async.flushMicrotasks();
          tester.binding.drawFrame();

          expect(tester.hasText('Saved!'), isFalse);

          final handle = showToast(
            captured!,
            'Saved!',
            duration: const Duration(seconds: 2),
            level: StatusLevel.success,
          );
          async.flushMicrotasks();
          tester.binding.drawFrame();

          expect(handle.isActive, isTrue);
          expect(tester.hasText('Saved!'), isTrue);
          expect(tester.hasText('✓'), isTrue);
          // Bottom-aligned: should appear near bottom rows, not row 0.
          expect(tester.lines.first.contains('Saved!'), isFalse);

          async.elapse(const Duration(seconds: 2));
          async.flushMicrotasks();
          tester.binding.drawFrame();

          expect(handle.isActive, isFalse);
          expect(tester.hasText('Saved!'), isFalse);
        } finally {
          tester.dispose();
        }
      });
    });

    test('queues multiple toasts sequentially and supports early dismiss', () {
      fakeAsync((async) {
        BuildContext? captured;
        final tester = WidgetTester(size: const Size(60, 12));
        try {
          tester.pumpWidget(
            Overlay(
              child: Builder(
                builder: (context) {
                  captured = context;
                  return const Text('Body');
                },
              ),
            ),
          );
          async.flushMicrotasks();
          tester.binding.drawFrame();

          final first = showToast(
            captured!,
            'First toast',
            duration: const Duration(seconds: 3),
            position: ToastPosition.top,
          );
          final second = showToast(
            captured!,
            'Second toast',
            duration: const Duration(seconds: 2),
            level: StatusLevel.warning,
          );

          async.flushMicrotasks();
          tester.binding.drawFrame();
          expect(tester.hasText('First toast'), isTrue);
          expect(tester.hasText('Second toast'), isFalse);

          // Dismiss first early -> second appears immediately.
          first.dismiss();
          async.flushMicrotasks();
          tester.binding.drawFrame();

          expect(first.isActive, isFalse);
          expect(tester.hasText('First toast'), isFalse);
          expect(tester.hasText('Second toast'), isTrue);
          expect(tester.hasText('⚠'), isTrue);

          async.elapse(const Duration(seconds: 2));
          async.flushMicrotasks();
          tester.binding.drawFrame();

          expect(second.isActive, isFalse);
          expect(tester.hasText('Second toast'), isFalse);
        } finally {
          tester.dispose();
        }
      });
    });

    test('is non-focusable and leaves existing focus untouched', () {
      fakeAsync((async) {
        BuildContext? captured;
        final tester = WidgetTester(size: const Size(60, 12));
        try {
          tester.pumpWidget(
            Overlay(
              child: Builder(
                builder: (context) {
                  captured = context;
                  return Column(
                    children: [
                      Button(
                        autofocus: true,
                        onActivate: () {},
                        child: const Text('Action'),
                      ),
                    ],
                  );
                },
              ),
            ),
          );
          async.flushMicrotasks();
          tester.binding.drawFrame();

          expect(tester.interactiveWidgets, hasLength(1));
          expect((tester.focused! as State).widget, isA<Button>());

          showToast(captured!, 'Notice');
          async.flushMicrotasks();
          tester.binding.drawFrame();

          expect(tester.hasText('Notice'), isTrue);
          expect(tester.interactiveWidgets, hasLength(1));
          expect((tester.focused! as State).widget, isA<Button>());

          async.elapse(const Duration(seconds: 3));
          async.flushMicrotasks();
          tester.binding.drawFrame();

          expect(tester.hasText('Notice'), isFalse);
          expect((tester.focused! as State).widget, isA<Button>());
        } finally {
          tester.dispose();
        }
      });
    });
  });
}
