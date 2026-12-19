import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

import '../example/gallery.dart';
import '../example/package_selector.dart';
import '../example/runner_dashboard.dart';

void main() {
  group('Examples', () {
    testWidgets('PackageSelectorApp renders and toggles selection', (
      tester,
    ) async {
      await tester.pumpWidget(const PackageSelectorApp());

      expect(tester.hasText('Select packages to build'), isTrue);
      expect(tester.hasText('2/4 selected'), isTrue);
      expect(tester.hasText('core_models'), isTrue);

      // Press 'a' -> selects all 4 packages.
      await tester.sendKey(LogicalKey.character, character: 'a');
      expect(tester.hasText('4/4 selected'), isTrue);

      // Press 'a' again -> deselects all.
      await tester.sendKey(LogicalKey.character, character: 'a');
      expect(tester.hasText('0/4 selected'), isTrue);

      // Press Enter while ChoiceList is focused -> confirms without toggling.
      await tester.sendKey(LogicalKey.enter);
      expect(tester.hasText('0/4 selected'), isTrue);
      expect(tester.hasText('Confirmed 0 package(s)'), isTrue);
    });

    testWidgets('RunnerDashboardApp renders dashboard and confirm dialog', (
      tester,
    ) async {
      await tester.pumpWidget(
        RunnerDashboardApp(
          elapsed: const Duration(seconds: 14),
          now: DateTime(2026, 1, 1, 9, 5, 30),
        ),
      );

      expect(tester.hasText('Build Runner Dashboard'), isTrue);
      expect(tester.hasText('09:05:30'), isTrue);
      expect(tester.hasText('core_models'), isTrue);
      expect(tester.hasText('api_client'), isTrue);
      expect(tester.hasText('65%'), isTrue);

      // Press 'r' -> opens ConfirmDialog.
      await tester.sendKey(LogicalKey.character, character: 'r');
      expect(tester.hasText('Clean & Restart'), isTrue);
      expect(
        tester.hasText('Clean build caches and restart all runners?'),
        isTrue,
      );

      // OK button has autofocus when non-destructive; activate it with Enter.
      await tester.sendKey(LogicalKey.enter);
      await tester.pump();
      expect(
        tester.hasText('Clean build caches and restart all runners?'),
        isFalse,
      );
      expect(tester.hasText('Restarted all runners'), isTrue);
      expect(tester.hasText('Clean & restart triggered'), isTrue);
    });

    testWidgets('GalleryApp renders all three tabs', (tester) async {
      await tester.pumpWidget(GalleryApp(now: DateTime(2026, 1, 1, 12, 0, 0)));

      expect(tester.hasText('interactive_console Gallery'), isTrue);
      expect(tester.hasText('Clicked: 0'), isTrue);
      expect(tester.hasText('Enable feature'), isTrue);

      // Switch to Data & Logs tab.
      await tester.sendKey(LogicalKey.arrowRight);
      expect(tester.hasText('Package'), isTrue);
      expect(tester.hasText('Gallery initialized'), isTrue);

      // Switch to Status tab.
      await tester.sendKey(LogicalKey.arrowRight);
      expect(tester.hasText('Build status'), isTrue);
      expect(tester.hasText('PASS'), isTrue);
      expect(tester.hasText('12:00:00'), isTrue);
      expect(tester.hasText('75%'), isTrue);
    });

    testWidgets('GalleryApp input dialog shows hint and hides it on typing', (
      tester,
    ) async {
      await tester.pumpWidget(GalleryApp(now: DateTime(2026, 1, 1, 12, 0, 0)));

      // Open the popup text input dialog via hotkey 'i'.
      await tester.sendKey(LogicalKey.character, character: 'i');
      expect(tester.hasText('Enter Value'), isTrue);
      expect(tester.hasText('Type something here...'), isTrue);

      // Typing text makes the hint disappear.
      await tester.sendText('Dart');
      expect(tester.hasText('Type something here...'), isFalse);
      expect(tester.hasText('Dart'), isTrue);

      // Submitting closes the dialog and displays the entered value.
      await tester.sendKey(LogicalKey.enter);
      await tester.pump();
      expect(tester.hasText('Enter Value'), isFalse);
      expect(tester.hasText('Entered: Dart'), isTrue);
    });
  });
}
