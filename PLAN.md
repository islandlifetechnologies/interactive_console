# interactive_console — Implementation Plan

A reusable, composable terminal UI package for Dart, modeled on Flutter/jaspr's
widget model (`Widget.build(BuildContext) → Widget`). It is extracted from and
guided by the hand-rolled console UI in `run_builder`
(`lib/src/console/console_ui.dart`, `console_theme.dart`, `bin/run_builder.dart`).

---

## 0. How to Use This Plan (Agent Protocol)

Work is split into **numbered tasks** (`T<phase>.<n>`). Each task is meant to fit
in one agent session and has explicit acceptance criteria. `PROGRESS.md` is the
source of truth for what has been done.

**Every agent session MUST:**

1. Read `PROGRESS.md` first. If a task is marked `[~]` (in progress), resume it
   first, starting from its notes. Otherwise pick the **lowest-numbered `[ ]`
   task** whose dependencies are all `[x]`.
2. Before writing code, mark the task `[~]` in `PROGRESS.md`, add a timestamp,
   and set "Active task" in the header.
3. Implement the task **and its tests**.
4. Run the quality gate: `dart format .`, `dart analyze` (0 issues), `dart test`
   (all pass).
5. Mark the task `[x]` in `PROGRESS.md` and add short notes: files added or
   changed, public API added, and any deviations from this plan. Clear "Active task".
   If the folder is a git repo, commit with the message `T<id>: <title>`.
6. If interrupted mid-task, write what is partially done in the task's notes
   **before** stopping whenever possible (e.g. "parser done, tests for SS3
   pending").
7. **Never redo `[x]` tasks.** If a later task needs changes to earlier code, make
   them inside the later task and record them in its notes.
8. If blocked, mark `[!]` with the reason and move to the next task that doesn't
   depend on it.

---

## 1. Findings from `run_builder`

| run_builder behavior | Where | Becomes in interactive_console |
|---|---|---|
| Alt-screen enter/exit, hide/show cursor, raw stdin (`echoMode`/`lineMode`) | `ConsoleController.enter/exit` | `Terminal` abstraction + `IoTerminal` with guaranteed restore |
| Byte → `ConsoleKey` enum (arrows, j/k, space, enter, ctrl-c, letters) | `_handleRawBytes` | Full `KeyParser` → `KeyEvent` (CSI/SS3, UTF-8, ESC timeout) |
| `maxWidth` capping body width; header/footer full width | `resolveColumns`, `formatRunnerScreen` | `ConstrainedBox` + `Scaffold` (header/footer span the full width) |
| Header bar with bg color padded to full width | `_padBar` | `ColoredBox`/`Container` filling the background |
| Hotkey hint line `[r] Refresh  [c] Clean…` | header | `HotkeyBar` generated from the `Screen` hotkey map (with labels) |
| `─` border lines | header/footer | `Divider` |
| `name ....... 1.2s complete` dot leaders | `formatDotGap` | `DotLeader` / `LeaderRow` widget |
| Ellipsis truncation `…` | `_truncate` | `Text(overflow: TextOverflow.ellipsis)` |
| Footer pinned to bottom row (`\x1b[{rows-1};1H`) | footer | `Scaffold.footer` |
| Left/right aligned footer text (`Web UI` … `Last change`) | footer | `Row` + `Spacer`/`Expanded` |
| Status colored by enum (running/complete/error) | runner list | `StatusText`/`Badge` + theme semantic colors |
| Elapsed timer (rounded tenths) and `HH:MM:SS` clock | `_formatRoundedTenths`, `_formatTime` | `ElapsedText`, `ClockText`, `PeriodicBuilder` (uses `clock`) |
| Scrollable list with cursor + scroll-follow | `promptPackageSelection` | `ListView` / `ScrollView` + `ScrollController.ensureVisible` |
| `[x]`/`[ ]` multi-select, `a` toggle-all, Enter submits | `promptPackageSelection` | `ChoiceList` (independent mode) + toggle-all helper |
| Highlighted cursor row (selection bg/fg) | selection | Theme `selection` colors used by `ChoiceList`/`ListView` |
| Re-render on `manager.onStateChanged` | `bin/run_builder.dart` | `StreamBuilder` / `setState` + coalesced frame scheduler |
| Dark/light theme, auto-detect via `COLORFGBG` | `ConsoleTheme` | `ConsoleThemeData` + `Theme` InheritedWidget |
| SIGINT/SIGTERM handling, soft vs force quit | `bin/run_builder.dart` | App binding exit hooks; Ctrl+C default handler (configurable) |
| Testability via `terminalColumnsOverride` / `totalRowsOverride` | `formatRunnerScreen` | `FakeTerminal` + `WidgetTester` that renders to plain text lines |

**Code style to keep:** Dart SDK `^3.13.0`, primary-constructor style
(`class const Foo({...})`), named parameters in alphabetical order, `ilt_lints`
analysis options. The API sketches below use conventional syntax for
readability; the implementation should follow the project conventions.

> **Resolved decisions (confirmed by author 2026-12-15):**
> 1. **Row = horizontal, Column = vertical** (Flutter/jaspr semantics). The
>    reversed wording in INSTRUCTIONS.md was a typo.
> 2. **Table "equal width"** means every cell *within a column* has the same
>    width (column width = widest content, then adjusted by `TableSize`/
>    `TableSpacing`). It does not mean all columns share one width.

---

## 2. Architecture

```mermaid
flowchart LR
  subgraph Input
    STDIN["stdin bytes"] --> KP["KeyParser"] --> KE["KeyEvent"]
    SIG["SIGWINCH / poll"] --> RS["Resize event"]
  end
  KE --> DISP["Dispatcher: Dialog → Focus chain → Screen hotkeys → App"]
  DISP --> SS["setState / Navigator ops"]
  RS --> SCHED
  SS --> SCHED["Frame scheduler (coalesced)"]
  SCHED --> BUILD["Build: Element tree reconcile"]
  BUILD --> LAYOUT["Layout: BoxConstraints → Size"]
  LAYOUT --> PAINT["Paint: Canvas (cell buffer)"]
  PAINT --> DIFF["Diff vs previous frame"] --> OUT["ANSI writer → stdout"]
```

### 2.1 Three-phase pipeline (build → layout → paint)

- **Widget**: immutable config. The base class has `Widget build(BuildContext context)`.
- **StatelessWidget / StatefulWidget + State**: composition widgets. `build`
  returns other widgets.
- **RenderWidget** (leaf/layout primitives such as Text, Row, Padding): `build`
  returns `this`. These widgets also implement
  `Size layout(BoxConstraints constraints, LayoutContext ctx)` and
  `void paint(PaintContext ctx)`.
- **Element**: the mutable instance tree that the framework keeps between frames.
  Matching uses `runtimeType` and an optional `Key`, so `State` survives rebuilds.
  This is needed for TextBox cursors, scroll offsets, focus, and ChoiceList
  cursors.
- **Canvas**: a 2-D grid of `Cell { String grapheme; TextStyle style; }`. Paint
  writes to a clipped, translated view of the canvas. Wide (CJK/emoji) graphemes
  take 2 cells.
- **Renderer**: compares the new frame with the previous one and writes only the
  changed runs, using cursor-positioning plus SGR sequences. A full repaint
  happens on resize.

### 2.2 BuildContext (minimum contents)

```dart
abstract interface class BuildContext {
  int get width;             // available columns for this widget at build time
  int get height;            // available rows for this widget at build time
  BoxConstraints get constraints;
  int get line;              // absolute row where this widget is placed (0-based) — last layout
  int get column;            // absolute column where this widget is placed — last layout
  Size get terminalSize;     // full terminal size (MediaQuery-like)
  TerminalCapabilities get capabilities; // color depth, unicode support
  ConsoleThemeData get theme;            // via Theme inherited widget
  Widget get widget;
  bool get mounted;

  T? dependOnInheritedWidgetOfExactType<T extends InheritedWidget>();
  T? findAncestorWidgetOfExactType<T extends Widget>();
  T? findAncestorStateOfType<T extends State>();
  void markNeedsBuild();
}
```

`width`/`height` come from the constraints passed down by the parent. Composite
widgets build lazily during layout (like Flutter's `LayoutBuilder`), so a
widget's `build` always sees its real available size. `line`/`column` hold the
widget's paint offset from the **previous** frame (on first build they are the
parent's origin). They are meant for things like cursor placement.

Static accessors follow Flutter conventions: `Theme.of(context)`,
`Navigator.of(context)`, `Focus.of(context)`, `Screen.of(context)`,
`MediaQuery.of(context)`.

### 2.3 Input, focus & keyboard navigation

`KeyEvent { LogicalKey key; String? character; bool ctrl, alt, shift; }`.

#### 2.3.1 InteractiveWidget & InteractiveProvider

**Rule:** every widget that the user can interact with must be an
`InteractiveStatefulWidget` whose `State` mixes in `InteractiveProvider`.
`InteractiveProvider` implements the `InteractiveWidget` interface. The focus
system only routes key events to `InteractiveWidget`s (screen, dialog, and app
hotkeys are separate). It also only traverses `InteractiveWidget`s, so every
interactive widget can be reached from the keyboard automatically.

```dart
/// The contract the focus and traversal system talks to.
abstract interface class InteractiveWidget {
  FocusNode get focusNode;
  bool get canFocus;               // enabled && mounted && visible (not inside hidden Visibility)
  bool get hasFocus;
  int? get focusOrder;             // optional explicit order within the FocusScope
  Rect get focusRect;              // painted rect from the last frame (traversal + ensureVisible)
  List<KeyBinding> get keyBindings; // documented keys -> HelpDialog "Focused control" + KeyHint
  KeyResult handleKey(KeyEvent event); // KeyResult.handled | KeyResult.ignored
  void onActivate();               // default Enter/Space behavior
  void onFocusChanged(bool focused);
  void requestFocus();
}

/// Immutable configuration shared by every interactive widget.
abstract class InteractiveStatefulWidget extends StatefulWidget {
  const InteractiveStatefulWidget({
    this.autofocus = false,
    this.enabled = true,
    this.focusNode,
    this.focusOrder,
    super.key,
  });
}

/// Default implementation. Mixed into the State of every interactive widget.
mixin InteractiveProvider<T extends InteractiveStatefulWidget> on State<T>
    implements InteractiveWidget {
  // - owns a FocusNode (or adopts widget.focusNode) and disposes the one it owns
  // - registers with the nearest FocusScope in didChangeDependencies; unregisters
  //   in dispose, when disabled, or when hidden by Visibility
  // - autofocus: requests focus after the first frame if the scope has no focus
  // - calls setState on focus changes so build() can style via hasFocus
  // - records focusRect after paint and asks ancestor ScrollViews to
  //   ensureVisible(focusRect) when it gains focus
  // - default handleKey: match keyBindings, then Enter/Space -> onActivate(),
  //   otherwise KeyResult.ignored
}
```

`Focusable(child:, onKey:, onActivate:, keyBindings:)` is a generic widget built
on `InteractiveProvider`. Apps use it when they need custom keyboard handling, so
even ad-hoc handlers follow the same rule.

**Interactive widgets:** Button, Checkbox, RadioButton, ChoiceList, TextBox,
Tabs, ListView (when selectable or overflowing), ScrollView (when its content
overflows), LogView, Focusable. Dialogs and screens are *not*
InteractiveWidgets. They own a `FocusScope` and hotkeys.

#### 2.3.2 Focus scopes & traversal

- Each route (Screen or Dialog) has its own `FocusScope`. A dialog's scope
  **traps focus**: traversal never leaves the dialog.
- **Traversal order:** widgets with a `focusOrder` come first, in ascending
  order. Then reading order (by `focusRect` line, then column). Widgets that
  can't focus (disabled or hidden) are skipped.
- **Off-screen widgets are still reachable.** A ScrollView lays out its whole
  child, so every descendant has a `focusRect`. When one gains focus, the
  ScrollView scrolls it into view. `ListView.builder` is a single
  InteractiveWidget with an internal cursor, so lazy items never need focus
  nodes.
- **Initial focus:** the `autofocus` widget, otherwise the first widget in
  traversal order, applied when the route becomes active.
- **Losing the focused widget:** if it unmounts or becomes disabled, focus
  moves to the next widget in order (or the previous one if it was last).
- **Route changes:** popping a route restores focus to the widget that had it
  in the revealed route.
- **Directional fallthrough:** if the focused widget ignores an arrow key (a
  Button ignores all arrows; a ChoiceList ignores ↑ on its first item), the
  scope moves focus to the nearest InteractiveWidget in that direction, by
  `focusRect` geometry. So a Column of buttons works with ↑/↓, and dialog
  action rows work with ←/→.

#### 2.3.3 Key dispatch order (the first handler that consumes the event wins)

1. If a **Dialog** is on top, only its scope receives events (it is modal).
   Inside the dialog, steps 2–4 apply to the dialog's scope, and its hotkeys
   act as "Screen hotkeys". Only the app-level Ctrl+C gets through.
2. **Focused InteractiveWidget** `handleKey`. A TextBox consumes printable
   characters, so single-character screen hotkeys don't fire while you type.
3. **Traversal keys** handled by the FocusScope: Tab, Shift+Tab, and arrow
   fallthrough.
4. **Screen hotkeys**, including the implicit ESC → pop (§2.4) and ?/F1 → help.
5. **App-level** hotkeys. Ctrl+C defaults to `app.exit()`, because raw mode
   suppresses SIGINT.

#### 2.3.4 Default keyboard map

| Key | Behavior |
|---|---|
| Tab / Shift+Tab | Focus the next/previous InteractiveWidget in the current scope (wraps around) |
| ↑ / ↓ (also `k` / `j` in lists, as in run_builder) | Move inside the focused list, choices, scroll area, LogView, or multi-line TextBox. At the edge, or if unhandled, focus moves to the nearest interactive widget above or below |
| ← / → | Move the TextBox cursor or switch tabs in Tabs. Otherwise focus moves to the nearest widget left or right (e.g. dialog action buttons) |
| Home / End / PgUp / PgDn | Jump or scroll in ListView, ChoiceList, ScrollView, LogView (End resumes tail-follow). In a TextBox, go to line start/end |
| Enter | `onActivate`: fire a Button, toggle a Checkbox/RadioButton/choice, submit a single-line TextBox, select a tab |
| Space | Toggle a Checkbox/RadioButton/choice, activate a Button (typed as a character in a TextBox) |
| Esc | Close the dialog (if `barrierDismissible`) or pop the screen (§2.4). Widgets don't consume it by default |
| `?` / F1 | Open the screen's HelpDialog (§2.4). F1 also works while a TextBox has focus |
| Ctrl+C | Exit the app (global, configurable) |

Every InteractiveWidget publishes its own `keyBindings`, which appear in the
HelpDialog's "Focused control" section and in `KeyHint.focused()`.

### 2.4 Screen hotkey & ESC rule

```dart
class Screen extends StatefulWidget {
  const Screen({
    required this.child,
    this.canPop = true,
    this.helpHotkeys = const [Hotkey.char('?'), Hotkey(LogicalKey.f1)],
    this.hotkeys = const {},     // Map<Hotkey, HotkeyCallback?>
    this.showHelp = true,
    this.title,
  });
}
class Hotkey { // e.g. Hotkey.char('r', label: 'Refresh'), Hotkey.ctrl('s'), Hotkey(LogicalKey.escape)
  final LogicalKey key; final String? character; final bool ctrl, alt, shift;
  final String? label;  // used by HotkeyBar
}
```

- If `canPop == true` **and** `!hotkeys.containsKey(Hotkey.escape)`, ESC calls
  `Navigator.maybePop()`.
- If the map contains ESC, its value always wins, **even if it is `null`**.
  A `null` value means the key is consumed and does nothing. Detection uses
  `containsKey`, not a null check.
- Hotkey equality ignores `label`. Character hotkeys are case-sensitive
  (`q` ≠ `Q`, as in run_builder).
- **Help:** when `showHelp` is true, every key in `helpHotkeys` that is *not*
  in `hotkeys` opens a `HelpDialog`. It gets the screen's hotkey list: entries
  with non-null callbacks, the implicit `Esc — Back` if applicable, the help
  key itself, the focused InteractiveWidget's `keyBindings`, and app-level
  hotkeys. As with ESC, an explicit map entry always wins. Apps can also call
  `Screen.of(context).showHelp()`.

### 2.5 Navigator & Dialog

- `Navigator` is a stack of `Route`s (`ScreenRoute`, `DialogRoute`). It supports
  `push<T>` (returns `Future<T?>`), `pop([result])`, `maybePop`,
  `pushReplacement`, `popUntil`, and `canPop`.
- Popping the last route completes `runConsoleApp`, unless the app sets
  `exitOnEmptyStack: false`.
- `showDialog<T>(context, builder:, barrierDismissible: true)` pushes a
  `DialogRoute`. The navigator paints routes bottom-up with a `Stack`. Opaque
  screens hide the routes below them. Dialogs are non-opaque and can optionally
  dim the background.
- `Dialog` widget: a centered bordered box around a `child`, with
  `maxWidth`/`maxHeight`. When `barrierDismissible` is true, ESC pops it. Each
  DialogRoute has its own focus-trapping `FocusScope`.
- `AlertDialog` (title `Text`, child, action widgets), `ConfirmDialog`, and
  `HelpDialog` are built on `Dialog` (§3.2).
- The binding also keeps an app-level `Overlay` layer above all routes. Toasts
  use it, and it never takes focus.

### 2.6 App binding / run loop

```dart
Future<void> runConsoleApp(
  Widget home, {
  Terminal? terminal,               // defaults to IoTerminal(); FakeTerminal in tests
  ConsoleThemeData? theme,          // defaults to ConsoleThemeData.auto()
  Map<Hotkey, HotkeyCallback?> globalHotkeys = const {},
  bool exitOnEmptyStack = true,
});
```

- `setState` marks elements dirty. Frames are coalesced with `scheduleMicrotask`
  and throttled to 60 fps at most.
- The terminal is **always** restored: try/finally, SIGINT/SIGTERM handlers,
  and the zone error handler. Uncaught build errors are rendered as an error box
  in debug mode and rethrown after restore.
- `ConsoleApp.of(context).exit()` lets apps run run_builder's soft-quit and
  force-quit flows.

---

## 3. Widget Catalog

### 3.1 Required (from the instructions)

🎮 = an interactive widget (`InteractiveStatefulWidget` + `InteractiveProvider`, reachable from the keyboard).

| Widget | Key API | Implementation notes |
|---|---|---|
| **Scaffold** | `header`, `child`, `footer` | Lays out the header and footer at their intrinsic height. The body gets the remaining height. The footer is pinned to the last rows. All three get the full width (wrap the body in `ConstrainedBox` for run_builder's `maxWidth`). |
| **Row** | `children`, `mainAxisAlignment`, `crossAxisAlignment`, `mainAxisSize`, `spacing` | Horizontal flex. First pass: lay out non-flex children with unbounded width. Second pass: split the remaining width among `Expanded`/`Flexible` children by `flex`. |
| **Column** | same as Row | Vertical flex, using the same `Flex` implementation. |
| **ScrollView** 🎮 | `child`, `controller`, `showScrollbar` | Lays out the child with unbounded height and paints a window of `height` rows at `offset`. It can take focus only when its content overflows. When focused it handles ↑/↓/PgUp/PgDn/Home/End. If an interactive descendant has focus, the descendant gets keys first and the ScrollView scrolls it into view. `ScrollController.ensureVisible(rect)` ports run_builder's scroll-follow. Optional `▐` scrollbar. |
| **ConstrainedBox** | `constraints: BoxConstraints(minWidth,maxWidth,minHeight,maxHeight)` | Combines its constraints with the parent's. `SizedBox` is a convenience on top. |
| **Text** | `data`, `foreground`, `background`, `maxWidth`, `maxHeight`, `style` (`TextStyle`: bold, italic, underline, dim, inverse, strikethrough), `alignment: TextAlignment.leading/center/trailing`, `overflow: clip/ellipsis`, `softWrap` | Measures display width by grapheme (wide characters = 2). Word-wraps up to `maxHeight` lines and truncates the last line with `…` when overflowing. Alignment pads each line inside the resolved width. `background` fills the whole box. Also add `RichText`/`TextSpan`, because run_builder lines mix colors. |
| **Table** | `rows: List<List<String>>`, `header: List<String>?`, `size: TableSize.min/max`, `spacing: TableSpacing.same/proportional`, `columnGap`, `border` | Every cell in a column has the same width. Base width = the widest content in that column. **min**: base widths plus `columnGap`. **max**: fill the available width and spread the extra space either **same** (equal extra per column, remainder left to right) or **proportional** (extra ∝ base width, largest-remainder rounding). When content is wider than the space, shrink proportionally and use ellipsis. |
| **ChoiceList\<T\>** 🎮 | `choices: List<Choice<T>>` where `Choice(value:, child:, groupName:)`, `selected: Set<T>`, `onChanged(T value, bool selected)`, optional list-level `groupName` default | Choices that share a `groupName` act as a radio group: selecting one fires an unselect for the others in that group. Choices without a group toggle on their own. Renders `(•)`/`( )` for radio and `[x]`/`[ ]` for independent choices, followed by `child`. Has a focused cursor row with selection colors; ↑/↓ (and j/k) move, Space/Enter toggle. Scrolls inside its height (reuses the ScrollView logic). Helper: `ChoiceListController.toggleAll()` (run_builder's `a`). |
| **TextBox** 🎮 | `value`, `maxWidth`, `maxHeight`, `onChanged(String)`, `onSubmitted`, `placeholder`, `obscure`, `controller` | Single line when `maxHeight == 1`, otherwise multi-line. Cursor moves with ←/→/Home/End (↑/↓ when multi-line). Supports Backspace/Delete, inserting UTF-8 characters, and paste. Scrolls horizontally/vertically to keep the cursor visible. The cursor is drawn as an inverse cell, or the real terminal cursor is placed there. |
| **Screen** | `child`, `hotkeys`, `canPop = true`, `helpHotkeys`, `showHelp = true`, `title` | See §2.4. Owns the route's `FocusScope`. Provides `Screen.of(context)` so `HotkeyBar` and `HelpDialog` can list its hotkeys. |
| **Navigator** | `initialRoute`/`home`, static `of`, `push`, `pop`, … | See §2.5. |
| **Dialog** | `child`, `maxWidth`, `maxHeight`, `barrierDismissible`, `dimBackground` | See §2.5. Uses `Border` + `Center` + `Stack`. Its focus-trapping scope is created by `DialogRoute`. |

### 3.2 Requested additions

| Widget | Key API | Implementation notes |
|---|---|---|
| **Button** 🎮 | `child`, `onActivate` (null = disabled), `enabled`, `autofocus`, `focusNode`, `focusOrder`, `shortcut: Hotkey?`, `style: ButtonStyle?`; `Button.text('OK', onActivate:)` | Renders `[ OK ]`. When focused it uses the theme's `focus`/selection style; when disabled it is muted and skipped by traversal. Enter/Space call `onActivate`. Ignores arrows, so directional fallthrough moves between buttons. An optional `shortcut` is registered with the enclosing Screen or Dialog while mounted and appears in HotkeyBar and HelpDialog. |
| **AlertDialog** | `title: Text` (required), `child: Widget` (required), `actions: List<Widget>`, `actionsAlignment` (default end), `maxWidth`, `barrierDismissible`; helper `showAlertDialog<T>(context, ...)` | Composes `Dialog(Column[title (theme dialog-title style), Divider, Padding(child), Row(actions, spacing: 2)])`. Actions are usually Buttons that call `Navigator.pop(context, result)`. Initial focus goes to the autofocus action, otherwise the first interactive widget in the dialog (child first, then actions). Tab cycles inside the dialog; ←/→ move between actions. |
| **ConfirmDialog** | `showConfirmDialog(context, title:, message:, confirmLabel: 'OK', cancelLabel: 'Cancel', destructive: false) → Future<bool>` | A thin AlertDialog with two Buttons. ESC returns `false`. Useful for run_builder's "Clean & Restart" and quit confirmations. |
| **HelpDialog** | `hotkeys: List<Hotkey>` (the screen's list), `focusedBindings: List<KeyBinding>`, `globalHotkeys: List<Hotkey>`, `includeNavigation: true`, `title: 'Keyboard shortcuts'` | Opened by a Screen (§2.4) or `Screen.of(context).showHelp()`. A scrollable body with sections: **Screen** (labeled hotkeys; unlabeled ones show the key only), **Focused control**, **Navigation** (the §2.3.4 table), and **Global**. Each section is a `Table(size: min)` of `key │ description`. A single autofocused "Close" Button. ESC, Enter, `?`, and F1 all close it. |

### 3.3 Additional widgets derived from run_builder

| Widget | Why (run_builder source) |
|---|---|
| `Padding`, `SizedBox`, `Align`/`Center` | Leading spaces and fixed padding all over `console_ui.dart` |
| `Expanded`, `Flexible`, `Spacer` | Left/right footer layout, body fills remaining rows |
| `ColoredBox` / `Container` (bg, padding, border, constraints) | `_padBar` full-width header and footer bars |
| `Divider` (horizontal/vertical, custom char) | `'─' * fullCols` borders |
| `DotLeader` / `LeaderRow(left:, right:, fill: '.')` | `formatDotGap` + the runner row layout (same rule: < 3 cells → spaces) |
| `HotkeyBar` | `[r] Refresh  [c] Clean & Restart …`, generated from `Screen.hotkeys` labels |
| `StatusText` / `Badge` | Colored `running/complete/error` labels |
| `ElapsedText`, `ClockText`, `PeriodicBuilder` | `_formatRoundedTenths`, `_formatTime`, live timers (`clock` package for tests) |
| `ListView` 🎮 / `ListView.builder` (selectable, cursor-follow) | `promptPackageSelection` scrolling list |
| `StreamBuilder`, `FutureBuilder`, `ValueListenableBuilder` + `ValueNotifier`/`ChangeNotifier` | Re-render on `manager.onStateChanged` |
| `Theme` (InheritedWidget) + `ConsoleThemeData` | `ConsoleTheme.dark/light/resolve` |
| `Stack` / `Positioned` | Needed for Dialog overlays |
| `Border` / `Box` (single, double, rounded, heavy) | Dialog frame and table borders |
| `Builder`, `LayoutBuilder` | Size-dependent layouts (header full width vs body maxWidth) |
| `Focusable` 🎮 | Generic escape hatch for custom key handling that still follows the InteractiveWidget rule |

### 3.4 Extended widgets (formerly "nice to have" — all in scope)

| Widget | Key API | Implementation notes |
|---|---|---|
| **Spinner** | `style: SpinnerStyle.braille/line/dots`, `interval`, `label` | Built on `PeriodicBuilder`. Cycles frames (`⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏`, `-\|/`, …). Stops its timer on dispose. Falls back to ASCII when the terminal lacks unicode support. |
| **ProgressBar** | `value: double?` (0–1; null = indeterminate), `width`, `showPercent`, `label`, `filledChar`/`emptyChar` | Determinate mode uses `█` plus partial blocks `▏▎▍▌▋▊▉` for sub-cell precision. Indeterminate mode bounces a segment via `PeriodicBuilder`. |
| **Visibility** | `visible`, `maintainSize`, `child` | When hidden, it paints nothing and (unless `maintainSize`) takes zero size. Interactive descendants report `canFocus == false` and are skipped by traversal. |
| **Checkbox** 🎮 | `value: bool?`, `onChanged(bool?)`, `tristate`, `label: Widget?` | `[x]` / `[ ]` / `[-]`. Enter/Space toggle. Used inside ChoiceList. |
| **RadioButton\<T\>** 🎮 | `value`, `groupValue`, `onChanged(T)`, `label: Widget?` | `(•)` / `( )`. Enter/Space select. Arrow fallthrough moves between radios in a Column. Used inside ChoiceList. |
| **Tabs** 🎮 | `tabs: List<Tab(label:, child:)>`, `controller`/`initialIndex`, `onChanged(int)` | The tab bar row is the InteractiveWidget: ←/→ and Home/End switch tabs, and Enter selects. Only the selected tab's child is mounted. Its interactive widgets come after the tab bar in traversal order. |
| **LogView** 🎮 | `lines: List<String>` or `stream: Stream<String>`, `maxLines` (ring buffer), `follow = true`, `parseAnsi = true`, `wrap` | Shows the tail of streaming output (run_builder's `lastOutput` / build_runner logs). Basic SGR codes in log lines become styles. When focused, ↑/↓/PgUp/PgDn scroll and pause follow; End resumes it. |
| **Toast / Snackbar** | `showToast(context, message, duration: 3s, position: bottom/top, level: info/success/warning/error)` | Rendered in the app `Overlay` above routes. Never takes focus. Multiple toasts are queued. Auto-dismissed by a timer (`fake_async` testable). |
| **KeyHint** | `KeyHint(hotkey)` or `KeyHint.focused()` | Inline `[key] label` hint. `KeyHint.focused()` shows the currently focused InteractiveWidget's `keyBindings` and updates as focus moves. |

---

## 4. Proposed Dependencies

| Package | Kind | Purpose |
|---|---|---|
| `meta` | runtime | `@immutable`, `@protected`, `@mustCallSuper`, `@visibleForTesting` |
| `characters` | runtime | Grapheme-cluster iteration, so emoji and combining marks measure correctly |
| `clock` | runtime | Testable time for timers and `ElapsedText`/`ClockText` (already used by run_builder) |
| `collection` | runtime | `ListEquality`/`SetEquality`, used for change detection in widget updates |
| `test` | dev | Unit and widget tests |
| `fake_async` | dev | Deterministic tests for ESC-timeout disambiguation, frame throttling, and periodic widgets |
| `ilt_lints` | dev | House lint rules (matches run_builder) |

Deliberately **not** used: `dart_console`, `ansi_styles`, `io`. Terminal control
is small enough to own outright, and owning it keeps diff rendering and the
`FakeTerminal` testing fully under our control. Display-width tables for East
Asian Wide and emoji ranges will be a small generated table in
`lib/src/rendering/char_width.dart`. Prior art worth a quick look while working
on Phase 3: `nocterm` (Flutter-style TUI in Dart) and `jaspr`'s component/element
model.

---

## 5. Package Layout

```
interactive_console/
  pubspec.yaml  analysis_options.yaml  README.md  CHANGELOG.md  LICENSE
  lib/
    interactive_console.dart          # public barrel
    testing.dart                      # WidgetTester, FakeTerminal (separate import)
    src/
      foundation/  geometry.dart (Size, Offset, Rect, EdgeInsets, BoxConstraints), key.dart (Key, ValueKey), notifier.dart
      rendering/   color.dart, text_style.dart, ansi.dart, char_width.dart, text_layout.dart, cell.dart, canvas.dart, frame_renderer.dart
      terminal/    terminal.dart, io_terminal.dart, capabilities.dart, fake_terminal.dart
      input/       logical_key.dart, key_event.dart, key_parser.dart, hotkey.dart
      framework/   widget.dart, element.dart, build_context.dart, state.dart, inherited_widget.dart, render_widget.dart, build_owner.dart, binding.dart
      focus/       focus_node.dart, focus_scope.dart, interactive.dart (InteractiveWidget, InteractiveStatefulWidget, InteractiveProvider), traversal.dart, focusable.dart
      theme/       console_theme_data.dart, theme.dart
      navigation/  route.dart, navigator.dart, overlay.dart, screen.dart, dialog.dart, alert_dialog.dart, confirm_dialog.dart, help_dialog.dart
      widgets/     text.dart, rich_text.dart, basic.dart (Padding, SizedBox, Align, Center, ColoredBox), container.dart, flex.dart, scaffold.dart,
                   divider.dart, border.dart, stack.dart, visibility.dart, scroll_view.dart, list_view.dart, table.dart, button.dart, checkbox.dart,
                   radio_button.dart, choice_list.dart, text_box.dart, tabs.dart, log_view.dart, toast.dart, hotkey_bar.dart, key_hint.dart,
                   dot_leader.dart, status_text.dart, time_text.dart, builders.dart, spinner.dart, progress_bar.dart
      testing/     widget_tester.dart
  example/
    package_selector.dart             # port of promptPackageSelection
    runner_dashboard.dart             # port of formatRunnerScreen
    gallery.dart                      # every widget, navigable
  test/  (mirrors lib/src)
```

---

## 6. Tasks

Each task has these **implicit acceptance criteria**: unit/widget tests added for
the new behavior, `dart analyze` clean, `dart test` green, public APIs have
dartdoc, and `PROGRESS.md` updated.

### Phase 0 — Project setup
- **T0.1 Scaffold the package.** Add `pubspec.yaml` (name `interactive_console`,
  sdk `^3.13.0`, the deps from §4), `analysis_options.yaml`
  (`include: package:ilt_lints/...`, same as run_builder), an empty barrel,
  `testing.dart`, README/CHANGELOG stubs, LICENSE, and `.gitignore`.
  *Accept:* `dart pub get` and `dart analyze` succeed. A trivial test passes.

### Phase 1 — Foundation & rendering primitives
- **T1.1 Geometry.** `Size`, `Offset`, `Rect`, `EdgeInsets`, and `BoxConstraints`
  (tight, loose, tighten, loosen, deflate, constrain, enforce, isTight,
  hasBoundedWidth/Height). Uses integer cell units; `infinity` = an `int` sentinel.
- **T1.2 Colors & styles.** `Color` (default, ansi16, ansi256, rgb) with
  downgrade to the terminal's color depth. `TextStyle`
  (fg, bg, bold, italic, underline, dim, inverse, strikethrough, `merge`,
  `copyWith`). An `ansi.dart` SGR encoder, plus cursor, clear, and alt-screen
  sequences. Honors `NO_COLOR`.
- **T1.3 Text measurement & layout.** `char_width.dart` (wcwidth: zero-width,
  wide, emoji) with `displayWidth(String)` over graphemes. `TextLayout`: wrap,
  truncate with ellipsis (port `_truncate`), align leading/center/trailing, and
  pad to width. Strips ANSI from measured strings.
- **T1.4 Cell buffer & Canvas.** `Cell`, `CellBuffer(width,height)`, and
  `Canvas` views with translation and clip rect. Supports `drawText(offset,
  text, style)`, `fill(rect, style)`, and `drawBox(rect, BorderStyle)`. Wide
  graphemes take 2 cells (the continuation cell is a placeholder).
- **T1.5 Frame renderer.** `FrameRenderer.render(prev, next) → String` that
  writes the minimal changes (cursor moves + SGR runs) and handles `full` mode.
  *Accept:* applying the diff to a simulated screen produces `next`
  (round-trip test).

### Phase 2 — Terminal & input
- **T2.1 Terminal interface + FakeTerminal.** `Terminal` exposes size,
  `onResize`, `input` byte stream, `write`, `enterRawMode`/`restore`,
  `capabilities`. `FakeTerminal` captures output, keeps a virtual screen built
  from the T1.5 sequences, and scripts input and resize.
- **T2.2 IoTerminal.** Real `dart:io` implementation: raw mode, alt screen
  `?1049h`, hide cursor `?25l`, restore guaranteed (idempotent). Resize via
  `ProcessSignal.sigwinch`, polling every 250 ms on Windows. Capability
  detection (`COLORTERM`, `TERM`, `NO_COLOR`, `hasTerminal`) and `COLORFGBG`
  theme detection (ported). Falls back to 80×24 when there is no terminal.
- **T2.3 Key model & Hotkey.** `LogicalKey` enum (arrows, enter, escape, tab,
  backspace, delete, home, end, pageUp, pageDown, insert, f1–f12, space,
  character), `KeyEvent`, and `Hotkey` with value equality that ignores
  `label`. Also `Hotkey.parse('ctrl+s')` and a `describe()` used by HotkeyBar
  (`[r]`, `[Ctrl+S]`, `[Esc]`).
- **T2.4 KeyParser.** Turns a byte stream into a `KeyEvent` stream. Covers CSI
  and SS3 sequences, modifier params (`1;5A`), ctrl letters (bytes 1–26),
  DEL/BS, multi-byte UTF-8 split across chunks, and a lone-ESC timeout (~50 ms)
  to tell Escape apart from Alt+key and sequences. Bracketed paste
  (`200~`/`201~`) arrives as a single `PasteEvent`. *Accept:* table-driven
  tests plus `fake_async` timeout tests.

### Phase 3 — Framework core
- **T3.1 Widget hierarchy.** `Widget` (abstract `build`, `key`),
  `StatelessWidget`, `StatefulWidget` + `State<T>` (`initState`,
  `didUpdateWidget`, `didChangeDependencies`, `dispose`, `setState`, `mounted`),
  `Key`/`ValueKey`/`GlobalKey`.
- **T3.2 Element tree & BuildOwner.** Element mounting, `updateChild`
  reconciliation (`runtimeType` + key, keyed list diff for multi-child), dirty
  list sorted by depth, `markNeedsBuild`, and unmount/dispose ordering.
- **T3.3 BuildContext & InheritedWidget.** Implements the §2.2 interface on
  `Element`. `InheritedWidget` has `updateShouldNotify` and dependency tracking.
  Adds `MediaQuery` (terminal size and capabilities) and the ancestor lookups.
- **T3.4 RenderWidget protocol.** `RenderWidget` (`build` returns `this`),
  `layout(constraints)` → `Size`, `paint(PaintContext)`, plus intrinsic
  `minIntrinsicWidth`/`maxIntrinsicWidth`/`intrinsicHeight(width)` (needed by
  Table, Row, and Scaffold). Composite elements build during layout so
  `context.width/height` are correct. Records `line`/`column` after paint.
  Adds `SingleChildRenderWidget` and `MultiChildRenderWidget` base classes.
- **T3.5 Binding & run loop.** `runConsoleApp`, `ConsoleApp.of(context).exit()`,
  frame scheduler (microtask coalescing + 16 ms throttle), resize → full relayout
  and repaint, error handling with guaranteed restore, and SIGINT/SIGTERM hooks.
- **T3.6 WidgetTester.** `testWidgets`-style helper: `pumpWidget(widget,
  size:)`, `pump([duration])`, `sendKey(...)`, `sendText(...)`, `resize(...)`,
  `lines` (plain text), `cellAt(x,y)` (style assertions), and `find.text(...)`.
  Exported from `testing.dart`.

### Phase 4 — Basic & layout widgets
- **T4.1 Text & RichText.** The full Text API from §3.1, plus `TextSpan` trees
  and `RichText`.
- **T4.2 Box widgets.** `SizedBox`, `ConstrainedBox`, `Padding`, `Align`,
  `Center`, `ColoredBox`, `Container` (composes these).
- **T4.3 Flex.** `Flex` base, `Row`, `Column`, `Expanded`, `Flexible`, `Spacer`,
  `MainAxisAlignment` (start/end/center/spaceBetween/spaceAround/spaceEvenly),
  `CrossAxisAlignment` (start/end/center/stretch), `MainAxisSize`, `spacing`.
  Row = horizontal, Column = vertical (confirmed).
- **T4.4 Decoration & overlay primitives.** `Divider`, `VerticalDivider`,
  `Border`/`BorderStyle` (single/double/rounded/heavy/ascii), `Stack`,
  `Positioned`.
- **T4.5 Scaffold.** Header, child, footer as in §3.1. *Accept:* a golden test
  reproducing run_builder's `console_ui_test` expectations (100-wide header and
  dividers, body capped at 60 via ConstrainedBox, footer on the last row).

### Phase 5 — Theme, focus & interaction
- **T5.1 Theme.** `ConsoleThemeData` with semantic `TextStyle`s ported from
  run_builder (accent, border, muted, text, header, footer, selection,
  success/warning/error) and `dark`/`light`/`auto()` constructors. Adds the
  `Theme` InheritedWidget, and widgets pick their defaults from it.
  Also adds `focus`, `disabled`, `dialogTitle`, and `button` styles.
- **T5.2 Focus core.** `FocusNode`, `FocusScope` (one per route, optionally
  trapping), and the key dispatch chain from §2.3.3 (with temporary hooks for
  dialog and screen layers, filled in by Phase 6). *Accept:* dispatch-order tests
  using a stub handler at every layer.
- **T5.3 InteractiveWidget, InteractiveProvider & traversal.** The
  `InteractiveWidget` interface, `InteractiveStatefulWidget` base, and
  `InteractiveProvider` mixin (§2.3.1), plus the `Focusable` widget. Traversal
  (§2.3.2): Tab/Shift+Tab with wrap, `focusOrder`, reading order from
  `focusRect`, skipping disabled widgets, autofocus/initial focus, reassigning
  focus when the focused widget unmounts, directional arrow fallthrough, and an
  `ensureVisible` hook. A debug assertion makes the focus system reject key
  handlers that aren't InteractiveWidgets. `WidgetTester` helpers: `focused`,
  `interactiveWidgets`, `tab()`, `shiftTab()`. *Accept:* a reachability test on
  a mixed tree (nested Rows/Columns, disabled and hidden widgets): every
  enabled InteractiveWidget is visited exactly once going forward and once
  going backward.
- **T5.4 Button.** The full Button API from §3.2: focus and disabled styling,
  Enter/Space → `onActivate`, a `shortcut` registered with the enclosing
  Screen/Dialog through a temporary registry until T6.1, and
  `Button.text`. *Accept:* activation, disabled-skip, and arrow-fallthrough
  tests in a Column and a Row of buttons.

### Phase 6 — Navigation & dialogs
- **T6.1 Screen & hotkeys.** The `Screen` widget, its route `FocusScope`,
  hotkey dispatch, the ESC/canPop rule (tests: default ESC pops;
  `canPop:false` doesn't; ESC→null consumed; ESC→custom callback runs instead of
  pop), Button shortcut registration, and `Screen.of(context)`. Adds the
  `helpHotkeys`/`showHelp` params and the override rule; opening the dialog is
  wired in T7.8.
- **T6.2 Navigator, routes & Overlay.** Route stack, `push`/`pop`/`maybePop`/
  `pushReplacement`/`popUntil`, typed results as `Future`s, exit on empty stack,
  focus save/restore per route, and the app-level `Overlay` layer.
- **T6.3 Dialog.** `DialogRoute` with a focus-trapping scope, `showDialog`,
  the `Dialog` widget, modal input capture, optional background dim.
  *Accept:* Tab never leaves the dialog; the screen beneath gets no keys; focus
  returns to the previous widget after the dialog closes.
- **T6.4 AlertDialog & ConfirmDialog.** `AlertDialog(title: Text, child,
  actions)`, `showAlertDialog`, `showConfirmDialog → Future<bool>`. *Accept:*
  initial-focus rules, Tab from the child to the actions, ←/→ between actions,
  ESC → `false`, golden render.

### Phase 7 — Scrolling, data & input widgets
- **T7.1 ScrollView & ScrollController.** Offset clamping, focusable only when
  content overflows, key handling, `ensureVisible(rect)` connected to the
  InteractiveProvider focus hook, `jumpTo`/`scrollBy`, optional scrollbar.
  *Accept:* tabbing to an off-screen Button scrolls it into view.
- **T7.2 ListView.** `ListView(children)` and `ListView.builder(itemCount,
  itemBuilder)` with lazy building of the visible window only. Selectable cursor
  mode as an InteractiveWidget (port of the `promptPackageSelection`
  scroll-follow math, j/k support).
- **T7.3 Table.** Column width algorithm from §3.1 (min/max ×
  same/proportional), header row styling, optional borders, overflow
  shrinking. *Accept:* exact width tests for all four combinations, including
  remainder distribution.
- **T7.4 Checkbox & RadioButton.** Standalone interactive widgets from §3.4
  (tristate, groupValue, labels).
- **T7.5 ChoiceList.** Radio groups by `groupName`, independent toggles,
  `onChanged` semantics (unselect callbacks for radio siblings), a single
  InteractiveWidget with an internal cursor, scrolling, toggle-all helper.
  Reuses the T7.4 rendering. Edge arrows fall through to the neighboring
  widgets.
- **T7.6 TextBox.** Editing model + `TextEditingController`, single and
  multi-line, cursor and viewport scrolling, paste, placeholder, obscure,
  `onSubmitted`. Consumes printable characters but not Tab, Esc, or F1.
- **T7.7 Tabs.** Tab bar InteractiveWidget, controller, only the selected
  child mounted, traversal order (bar first, then content).
- **T7.8 HelpDialog & Screen help.** The `HelpDialog` from §3.2 (sections,
  tables, scrolling, Close button) and Screen's `?`/F1 handling with the
  explicit-override rule. *Accept:* the dialog lists the screen's labeled
  hotkeys, the implicit Esc entry, the focused widget's bindings, and global
  keys; a hotkey map that overrides `?` disables help on `?` but not on F1.

### Phase 8 — run_builder-derived & extended widgets
- **T8.1 HotkeyBar & KeyHint.** HotkeyBar reads labeled hotkeys from the nearest
  `Screen` (plus Button shortcuts, optional extras, and `[?] Help` when help is
  enabled) and wraps or truncates them to fit the width. `KeyHint(hotkey)` and
  `KeyHint.focused()`.
- **T8.2 DotLeader / LeaderRow.** Port `formatDotGap` exactly, with
  configurable fill character and minimum gap. Left side truncates with ellipsis
  first.
- **T8.3 Status, time & Spinner widgets.** `StatusText`/`Badge`,
  `PeriodicBuilder`, `ElapsedText` (rounded tenths), `ClockText` (`HH:MM:SS`),
  `Spinner` (styles, ASCII fallback). Uses `clock` + `fake_async`.
- **T8.4 Async builders & notifiers.** `ChangeNotifier`, `ValueNotifier`,
  `ValueListenableBuilder`, `StreamBuilder`, `FutureBuilder`.
- **T8.5 ProgressBar.** Determinate (partial blocks) and indeterminate modes.
- **T8.6 Visibility.** Including `maintainSize` and removing hidden interactive
  descendants from traversal (extends the T5.3 reachability test).
- **T8.7 LogView.** Ring buffer, stream input, ANSI SGR parsing, tail-follow,
  focused scrolling and pausing.
- **T8.8 Toast / Snackbar.** `showToast` in the app Overlay, queueing, levels,
  timed dismiss. Never takes focus.

### Phase 9 — Examples, docs, release
- **T9.1 Examples.** `package_selector.dart` and `runner_dashboard.dart` that
  rebuild run_builder's two screens with this package, using fake data and
  timers. The dashboard adds a ConfirmDialog for Clean & Restart and a LogView
  pane. Plus a `gallery.dart` with a Tabs page per widget group. Golden tests
  for all three.
- **T9.2 Keyboard accessibility audit.** An automated test pumps the gallery
  and both examples (every tab and dialog) and checks that every enabled
  InteractiveWidget is reachable by Tab and by Shift+Tab, that forward and
  backward orders mirror each other, and that every focused widget is visible.
  A source-scan test fails if any `State` in `lib/src` handles keys without
  mixing in `InteractiveProvider`. Every Screen in the examples opens a
  non-empty HelpDialog.
- **T9.3 Documentation.** README (concepts, quick start, widget catalog with
  🎮 markers, **keyboard navigation guide** reproducing §2.3.4, how to write a
  custom InteractiveWidget, testing guide), dartdoc pass on all public APIs,
  CHANGELOG `0.1.0`.
- **T9.4 Hardening.** Manual check in macOS Terminal, iTerm2, VS Code terminal,
  and Windows Terminal if available: resize, wide characters, restore on crash,
  F1 and Shift+Tab escape sequences. Performance check: a 1000-row ListView
  should render a frame in under 5 ms. Coverage of at least 85% on `lib/src`.
- **T9.5 run_builder migration guide** (doc only). Maps `ConsoleController`
  APIs to widgets. Migrating run_builder itself is a separate follow-up project.

### Dependency graph (summary)

```mermaid
flowchart LR
  T0["Phase 0"] --> T1["Phase 1 Rendering"] --> T2["Phase 2 Terminal/Input"] --> T3["Phase 3 Framework"]
  T3 --> T4["Phase 4 Layout widgets"] --> T5["Phase 5 Theme/Focus/Interactive/Button"]
  T5 --> T6["Phase 6 Navigation and Dialogs"] --> T7["Phase 7 Scroll/Data/Input + HelpDialog"]
  T7 --> T8["Phase 8 Extended widgets"] --> T9["Phase 9 Examples/Audit/Docs"]
```

---

## 7. Testing Strategy

- **Pure unit tests** for geometry, width measurement, text layout, the key
  parser, table math, and the frame diff.
- **Widget tests** with `WidgetTester` + `FakeTerminal`. Assertions check
  `tester.lines` (plain text) and `cellAt` styles. This replaces run_builder's
  `*Override` parameters.
- **Golden-style tests** compare rendered lines with expected multi-line
  strings for the Scaffold, Table, Dialog, and example screens.
- **Time-dependent tests** use `fake_async` + `clock.withClock`.
- **Keyboard reachability tests** (T5.3, T8.6, T9.2) drive Tab, Shift+Tab, and
  arrows through `WidgetTester` and check that every enabled InteractiveWidget
  can be reached and is visible once focused.
- No test touches the real `stdin`/`stdout`. `IoTerminal` gets a thin smoke test
  that is skipped when `!stdout.hasTerminal`.
