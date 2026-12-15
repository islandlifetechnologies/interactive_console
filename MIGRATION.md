# Migrating from `run_builder` Console UI to `interactive_console`

This guide maps `run_builder`'s imperative console helpers (`ConsoleUi` / `ConsoleTheme` in `run_builder`) to declarative `interactive_console` widgets.

## Component Mapping

| `run_builder` concept | `interactive_console` equivalent |
| :--- | :--- |
| `ConsoleTheme.detect()` / dark & light palettes | `ConsoleThemeData.auto()` (`ConsoleThemeData.dark`, `ConsoleThemeData.light`) via `Theme` (`context.theme`) |
| Raw `stdin`/`stdout` key loop & ANSI screen clears | `runConsoleApp(...)` + `ConsoleBinding` + `IoTerminal` |
| `promptPackageSelection` | `Screen` + `Scaffold` + `ChoiceList<T>` + `ChoiceListController.toggleAll` (see [example/package_selector.dart](example/package_selector.dart)) |
| `formatRunnerScreen` | `Screen` + `Scaffold` + `LeaderRow` + `StatusText` + `ElapsedText` + `ClockText` + `LogView` (see [example/runner_dashboard.dart](example/runner_dashboard.dart)) |
| Inline confirmation prompt (`[y/N]`) | `showConfirmDialog(context, title: ..., message: ...)` (`ConfirmDialog`) |
| Footer `[a] Toggle All  [r] Restart  [q] Quit` | `HotkeyBar()` + `Screen.hotkeys` |
| Inline dot-padded status rows | `LeaderRow(left: ..., right: ...)` / `DotLeader` |
| `Duration` tenths formatting (`1.2s`) | `ElapsedText(elapsed: ...)` / `ElapsedText(since: ...)` |
| `HH:MM:SS` wall-clock header | `ClockText()` (or `ClockText(live: false, time: ...)` in tests) |
| Custom test `FakeTerminal` / string assertions | `WidgetTester` (`package:interactive_console/testing.dart`) |

## Step-by-Step Migration

1. **Add dependency** in `run_builder/pubspec.yaml`:
   ```yaml
   dependencies:
     interactive_console:
       path: ../interactive_console
   ```
2. **Replace the top-level runner loop** with `runConsoleApp(Navigator(exitOnEmptyStack: true, home: ...))`.
   `ConsoleThemeData.auto()` is applied automatically by `ConsoleBinding` using `COLORFGBG`.
3. **Replace `promptPackageSelection`** with a `Screen` containing `ChoiceList<Package>` and `ChoiceListController.toggleAll(...)` bound to `Hotkey.char('a', label: 'Toggle All')`.
4. **Replace `formatRunnerScreen`** with a `StatefulWidget` listening to `BuildRunnerManager` streams (or `StreamBuilder` / `ChangeNotifier`) inside a `Scaffold` with:
   - `header`: title + `ClockText()`
   - `child`: `LeaderRow` per package (`StatusText` + `ElapsedText`), `ProgressBar`, `Button`s, and `LogView`
   - `footer`: `HotkeyBar()` + `KeyHint.focused()`
5. **Replace inline confirmation prompts** with `await showConfirmDialog(context, title: 'Clean & Restart', message: '...')` so focus is trapped and `Esc` cancels cleanly.
6. **Migrate tests** from manual ANSI string parsing to `testWidgets` with `tester.hasText(...)`, `tester.sendKey(...)`, `tester.tab()`, and `tester.shiftTab()`.
