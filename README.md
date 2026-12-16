# interactive_console

A reusable, composable terminal UI framework for Dart modeled on Flutter/jaspr.

`interactive_console` provides a declarative widget tree (`Widget.build(BuildContext) -> Widget`), diff-based ANSI rendering over a 2D cell buffer, a `Navigator` + `Screen` + modal `Dialog` stack, automatic `HelpDialog` (`?` / `F1`), `Theme` (`dark` / `light` / `auto`), full keyboard navigation across every interactive widget, and an in-memory `WidgetTester` harness.

## Quick Start

```dart
import 'package:interactive_console/interactive_console.dart';

Future<void> main() => runConsoleApp(const CounterApp());

class const CounterApp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Navigator(
      exitOnEmptyStack: true,
      home: const _CounterScreen(),
    );
  }
}

class const _CounterScreen() extends StatefulWidget {
  @override
  State<_CounterScreen> createState() => _CounterScreenState();
}

class _CounterScreenState() extends State<_CounterScreen> {
  var _count = 0;

  @override
  Widget build(BuildContext context) {
    return Screen(
      canPop: false,
      hotkeys: {
        Hotkey.char('q', label: 'Quit'): () => Navigator.of(context).pop(),
      },
      title: 'Counter',
      child: Scaffold(
        footer: const HotkeyBar(),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Count: $_count'),
              const SizedBox(height: 1),
              Button(
                autofocus: true,
                onActivate: () => setState(() => _count++),
                child: const Text('Increment'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

Run the included examples:

```sh
dart run example/package_selector.dart
dart run example/runner_dashboard.dart
dart run example/gallery.dart
```

## Core Concepts

- **Widgets & Elements**: `StatelessWidget`, `StatefulWidget`, `InheritedWidget`, and `RenderWidget` (`SingleChildRenderWidget` / `MultiChildRenderWidget`), backed by a reconciled `Element` tree and dirty-element `BuildOwner`.
- **`BuildContext`**: Exposes `width`, `height`, `constraints`, `line`, `column`, `terminalSize`, `capabilities`, `theme` (`context.theme`), `widget`, `mounted`, and inherited lookups (`dependOnInheritedWidgetOfExactType`).
- **Rendering**: Two-buffer cell diffing (`Canvas` + `FrameRenderer`) with Unicode grapheme width (`wcwidth`), truecolor/ANSI-256/ANSI-16 degradation (`TerminalCapabilities`), and synchronized output (`DEC ?2026`).

## Keyboard Navigation

Every user-interactive widget extends `InteractiveStatefulWidget` and mixes in `InteractiveProvider` (implementing `InteractiveWidget`), guaranteeing it is registered in the active `FocusScope` and reachable by keyboard.

### 5-Layer Key Dispatch Pipeline

1. **App / Global Hotkeys**: `ConsoleBinding.globalHotkeys` (including `Ctrl+C` exit unless disabled).
2. **Focused `InteractiveWidget`**: The currently focused widget's `State.onKey(KeyEvent)`. Returning `KeyResult.handled` stops propagation; `KeyResult.ignored` bubbles up.
3. **Focus Traversal**: `Tab` moves to the next enabled `InteractiveWidget` in tree order (`Shift+Tab` moves backward), wrapping within the active `FocusScope` (such as a `Screen` or modal `Dialog`). When not consumed by the focused widget, `Right`/`Down` move forward and `Left`/`Up` move backward.
4. **Screen / Dialog Hotkeys**: Active `Screen.hotkeys` (or `DialogRoute` `Esc` dismissal), plus `?` / `F1` to open `HelpDialog` automatically when `Screen.showHelp` is `true`.
5. **Screen `canPop` Default**: `Esc` pops the current `Screen` from `Navigator` when `Screen.canPop` is `true` and `Hotkey.escape` is not overridden.

## Widget Catalog

🎮 marks widgets that implement `InteractiveWidget` via `InteractiveProvider`.

### Layout & Structure
- `Scaffold` — `header`, expanding `child`, and pinned `footer`.
- `Row` / `Column` / `Expanded` / `Flexible` / `Spacer` — Flex layout.
- `Container` / `Padding` / `Align` / `Center` / `SizedBox` / `ConstrainedBox` / `ColoredBox`.
- `Stack` / `Positioned` — Layered positioning.
- `Border` — Box-drawing borders (`single`, `double`, `rounded`, `heavy`, `ascii`) with optional `title`.
- `Divider` — Horizontal or vertical rule.
- `Visibility` — Show/hide a subtree with optional `maintainFocus` and `maintainState`.

### Text, Data & Status
- `Text` / `RichText` / `TextSpan` / `DefaultTextStyle` — Styled, wrapping/ellipsizing text.
- `Table` — Tabular layout with `TableSize.min`/`max` and `TableSpacing.same`/`proportional`.
- `DotLeader` / `LeaderRow` — Left/right labels joined by a dot leader (`······`).
- `StatusText` / `Badge` — Semantic styling via `StatusLevel` (`neutral`, `info`, `success`, `warning`, `error`).
- `ProgressBar` — Determinate progress bar with percentage and optional label.
- `Spinner` — Animated braille/line/dots progress indicator.
- `ElapsedText` / `ClockText` / `PeriodicBuilder` — Live or deterministic time displays.
- `HotkeyBar` / `KeyHint` — Footer shortcut bar and focused-widget key hint.
- `LogView` — Ring-buffered, tail-following ANSI log viewer (static `lines` or `stream`).
- `Toast` / `showToast` — Non-focusable, queued overlay notifications.

### Interactive Controls
- 🎮 `Button` (`Button.text`) — Selectable button firing `onActivate` on `Enter`/`Space`.
- 🎮 `Checkbox` — Two-state or tristate `[x]` / `[ ]` / `[-]` toggle.
- 🎮 `RadioButton<T>` — Mutually exclusive `(•)` / `( )` option.
- 🎮 `ChoiceList<T>` (`ChoiceListController`) — Scrollable list supporting radio groups (`groupName`) and independent multi-select choices.
- 🎮 `TextBox` (`TextEditingController`) — Single-line or multi-line text input with cursor and selection editing.
- 🎮 `ScrollView` (`ScrollController`) — Keyboard-scrollable viewport (`PageUp`/`PageDown`, `Home`/`End`, arrows) with optional scrollbar.
- `ListView` (`ListView.builder`) — Lazy virtualized scrollable list.
- 🎮 `Tabs` (`TabController`) — Tabbed container switching with `Left`/`Right` or `1`–`9`.

### Navigation & Dialogs
- `Navigator` — Route stack (`push`, `pop`, `pushReplacement`, `popUntil`) with `Overlay`.
- `Screen` — Page root owning a `FocusScopeNode`, `hotkeys`, `canPop`, and automatic `?`/`F1` `HelpDialog`.
- `Dialog` / `showDialog` — Modal dialog route that traps `Tab` focus and dims the background.
- `AlertDialog` / `showAlertDialog` — Structured dialog with `title` (`Text`), `child`, and `actions`.
- `ConfirmDialog` / `showConfirmDialog` — Two-button `OK`/`Cancel` confirmation dialog.
- `HelpDialog` / `showHelpDialog` — Lists `Screen` hotkeys, focused widget `KeyBinding`s, navigation keys, and global hotkeys.

### State & Async Builders
- `ChangeNotifier` / `ValueNotifier<T>`
- `ValueListenableBuilder<T>` / `StreamBuilder<T>` / `FutureBuilder<T>`

## Writing a Custom `InteractiveWidget`

```dart
class const CounterChip({
  super.autofocus,
  super.enabled,
  super.focusNode,
  super.focusOrder,
  super.key,
  required this.value,
  required this.onIncrement,
}) extends InteractiveStatefulWidget {
  final int value;
  final VoidCallback onIncrement;

  @override
  State<CounterChip> createState() => _CounterChipState();
}

class _CounterChipState extends State<CounterChip>
    with InteractiveProvider<CounterChip> {
  @override
  List<KeyBinding> get keyBindings => const [
    KeyBinding(hotkey: Hotkey(key: LogicalKey.enter), description: 'Increment'),
  ];

  @override
  KeyResult onKey(KeyEvent event) {
    if (event.key == LogicalKey.enter || event.character == ' ') {
      widget.onIncrement();
      return KeyResult.handled;
    }
    return KeyResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final style = hasFocus ? context.theme.focus : context.theme.button;
    return Text('[+ ${widget.value}]', style: style);
  }
}
```

## Testing

Use `package:interactive_console/testing.dart`:

```dart
testWidgets('increments counter on Enter', (tester) async {
  await tester.pumpWidget(const CounterApp());
  expect(tester.hasText('Count: 0'), isTrue);

  await tester.sendKey(LogicalKey.enter);
  expect(tester.hasText('Count: 1'), isTrue);
});
```

Useful `WidgetTester` helpers:
- `tester.tab()` / `tester.shiftTab()` — Move focus forward/backward.
- `tester.interactiveWidgets` — All enabled `InteractiveWidget`s in traversal order.
- `tester.focused` — Currently focused `InteractiveWidget`.
- `tester.hasText(...)`, `tester.lines`, `tester.cellAt(x: ..., y: ...)`.
