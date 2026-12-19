import 'dart:io';

import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

import '../example/gallery.dart';
import '../example/package_selector.dart';
import '../example/runner_dashboard.dart';

Future<void> _verifyTabCycle(WidgetTester tester) async {
  final all = tester.interactiveWidgets;
  expect(all, isNotEmpty);

  final start = tester.focused;
  expect(start, isNotNull);

  final forward = <InteractiveWidget>[];
  for (var i = 0; i < all.length; i++) {
    final current = tester.focused;
    expect(current, isNotNull);
    expect(current, isA<InteractiveWidget>());
    final rect = current!.focusRect;
    expect(rect.left, greaterThanOrEqualTo(0));
    expect(rect.top, greaterThanOrEqualTo(0));
    expect(rect.right, lessThanOrEqualTo(tester.terminal.size.width));
    forward.add(current);
    await tester.tab();
  }

  expect(forward.toSet(), equals(all.toSet()));
  expect(tester.focused, equals(start));

  // Reverse cycle via Shift+Tab must visit the exact reverse sequence.
  final backward = <InteractiveWidget>[];
  for (var i = 0; i < all.length; i++) {
    await tester.shiftTab();
    final current = tester.focused;
    expect(current, isNotNull);
    backward.add(current!);
  }
  expect(backward, equals(forward.reversed.toList()));
  expect(tester.focused, equals(start));
}

void main() {
  group('Keyboard accessibility audit', () {
    testWidgets(
      'PackageSelectorApp visits every InteractiveWidget and opens HelpDialog',
      (tester) async {
        await tester.pumpWidget(const PackageSelectorApp());
        await _verifyTabCycle(tester);

        await tester.sendKey(LogicalKey.f1);
        expect(tester.hasText('Keyboard shortcuts'), isTrue);
        expect(tester.hasText('Toggle All'), isTrue);
        await _verifyTabCycle(tester);

        await tester.sendKey(LogicalKey.escape);
        expect(tester.hasText('Keyboard shortcuts'), isFalse);
      },
    );

    testWidgets(
      'RunnerDashboardApp and ConfirmDialog visit every InteractiveWidget',
      (tester) async {
        await tester.pumpWidget(
          RunnerDashboardApp(
            elapsed: const Duration(seconds: 5),
            now: DateTime(2026, 1, 1, 10, 0),
          ),
        );
        await _verifyTabCycle(tester);

        // Open HelpDialog via F1.
        await tester.sendKey(LogicalKey.f1);
        expect(tester.hasText('Clean & Restart'), isTrue);
        await tester.sendKey(LogicalKey.escape);

        // Open ConfirmDialog via 'r' hotkey.
        await tester.sendKey(LogicalKey.character, character: 'r');
        await _verifyTabCycle(tester);
        await tester.sendKey(LogicalKey.escape);
      },
    );

    testWidgets('GalleryApp visits every InteractiveWidget across all tabs', (
      tester,
    ) async {
      await tester.pumpWidget(
        GalleryApp(now: DateTime(2026, 1, 1, 12, 0)),
        size: const Size(80, 30),
      );

      // Tab 1: Controls.
      await _verifyTabCycle(tester);

      // Switch to Tab 2: Data & Logs.
      await tester.sendKey(LogicalKey.arrowRight);
      await _verifyTabCycle(tester);

      // Switch to Tab 3: Status.
      await tester.sendKey(LogicalKey.arrowRight);
      await _verifyTabCycle(tester);

      // Open HelpDialog via F1.
      await tester.sendKey(LogicalKey.f1);
      expect(tester.hasText('Quit'), isTrue);
      await tester.sendKey(LogicalKey.escape);
    });

    test('every interactive State in lib/src mixes InteractiveProvider', () {
      const allowedNonProviderFiles = {
        'focus_node.dart',
        'focus_scope.dart',
        'binding.dart',
        'screen.dart',
        'dialog.dart',
      };
      final libDir = Directory('lib/src');
      expect(libDir.existsSync(), isTrue);

      final offenders = <String>[];
      for (final entity in libDir.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) {
          continue;
        }
        final fileName = entity.uri.pathSegments.last;
        if (allowedNonProviderFiles.contains(fileName)) {
          continue;
        }
        final content = entity.readAsStringSync();
        final hasState = RegExp(r'extends\s+State<').hasMatch(content);
        final handlesKeys = RegExp(r'\bKeyResult\b|\bonKey\b')
            .hasMatch(content);
        if (hasState &&
            handlesKeys &&
            !content.contains('InteractiveProvider')) {
          offenders.add(entity.path);
        }
      }

      expect(offenders, isEmpty);
    });
  });
}
