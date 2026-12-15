# interactive_console — Progress

> Agents: follow the protocol in `PLAN.md` §0. Read this file first, resume any
> `[~]` task, otherwise take the lowest-numbered `[ ]` task whose dependencies are
> done. Update this file **before** starting and **after** finishing every task.

**Legend:** `[ ]` pending · `[~]` in progress · `[x]` done · `[!]` blocked

**Active task:** _none_
**Last updated:** 2026-12-15T16:54:00-05:00

## Resolved Decisions
- [x] Row = horizontal, Column = vertical (Flutter semantics). Confirmed 2026-12-15.
- [x] Table "equal width" = same width for every cell within a column (not all columns equal). Confirmed 2026-12-15.

## Phase 0 — Project setup
- [x] T0.1 Scaffold the package

## Phase 1 — Foundation & rendering primitives
- [x] T1.1 Geometry
- [x] T1.2 Colors & styles
- [x] T1.3 Text measurement & layout
- [x] T1.4 Cell buffer & Canvas
- [x] T1.5 Frame renderer

## Phase 2 — Terminal & input
- [x] T2.1 Terminal interface + FakeTerminal
- [x] T2.2 IoTerminal
- [x] T2.3 Key model & Hotkey
- [x] T2.4 KeyParser

## Phase 3 — Framework core
- [x] T3.1 Widget hierarchy
- [x] T3.2 Element tree & BuildOwner
- [x] T3.3 BuildContext & InheritedWidget
- [x] T3.4 RenderWidget protocol
- [x] T3.5 Binding & run loop
- [x] T3.6 WidgetTester

## Phase 4 — Basic & layout widgets
- [x] T4.1 Text & RichText
- [x] T4.2 Box widgets
- [x] T4.3 Flex (Row/Column/Expanded/Flexible/Spacer)
- [x] T4.4 Decoration & overlay primitives
- [x] T4.5 Scaffold

## Phase 5 — Theme, focus & interaction
- [x] T5.1 Theme
- [x] T5.2 Focus core
- [x] T5.3 InteractiveWidget, InteractiveProvider & traversal
- [x] T5.4 Button

## Phase 6 — Navigation & dialogs
- [x] T6.1 Screen & hotkeys
- [x] T6.2 Navigator, routes & Overlay
- [x] T6.3 Dialog
- [x] T6.4 AlertDialog & ConfirmDialog

## Phase 7 — Scrolling, data & input widgets
- [x] T7.1 ScrollView & ScrollController
- [x] T7.2 ListView
- [x] T7.3 Table
- [x] T7.4 Checkbox & RadioButton
- [x] T7.5 ChoiceList
- [x] T7.6 TextBox
- [x] T7.7 Tabs
- [x] T7.8 HelpDialog & Screen help

## Phase 8 — run_builder-derived & extended widgets
- [x] T8.1 HotkeyBar & KeyHint
- [x] T8.2 DotLeader / LeaderRow
- [x] T8.3 Status, time & Spinner widgets
- [x] T8.4 Async builders & notifiers
- [x] T8.5 ProgressBar
- [x] T8.6 Visibility
- [x] T8.7 LogView
- [x] T8.8 Toast / Snackbar

## Phase 9 — Examples, docs, release
- [x] T9.1 Examples
- [x] T9.2 Keyboard accessibility audit
- [x] T9.3 Documentation
- [x] T9.4 Hardening
- [x] T9.5 run_builder migration guide

## Task Notes
<!-- Append one entry per task when it starts/finishes:
### T#.# — Title
- Started: <timestamp>   Finished: <timestamp>
- Files: ...
- Public API: ...
- Deviations / follow-ups: ...
- Partial state (if interrupted): ...
### T0.1 — Scaffold the package
- Started: 2026-12-15T10:33:00-05:00   Finished: 2026-12-15T10:34:00-05:00
- Files: `pubspec.yaml`, `analysis_options.yaml`, `lib/interactive_console.dart`, `lib/testing.dart`, `README.md`, `CHANGELOG.md`, `LICENSE`, `.gitignore`, `test/smoke_test.dart`
- Public API: empty `interactive_console.dart` and `testing.dart` library barrels.
- Deviations / follow-ups: none.

### T1.1 — Geometry
- Started: 2026-12-15T10:34:00-05:00   Finished: 2026-12-15T10:37:00-05:00
- Files: `lib/src/foundation/geometry.dart`, `lib/interactive_console.dart`, `test/foundation/geometry_test.dart`
- Public API: `infinity`, `Offset`, `Size`, `EdgeInsets`, `Rect`, `BoxConstraints`.
- Deviations / follow-ups: `EdgeInsets.fromLTRB`, `Rect.fromLTWH`, and `Rect.fromLTRB` use named parameters to satisfy `ilt_lints`'s `prefer_named_parameters`.

### T1.2 — Colors & styles
- Started: 2026-12-15T10:37:00-05:00   Finished: 2026-12-15T10:42:00-05:00
- Files: `lib/src/rendering/color.dart`, `lib/src/rendering/text_style.dart`, `lib/src/rendering/ansi.dart`, `lib/interactive_console.dart`, `test/rendering/color_style_ansi_test.dart`
- Public API: `ColorDepth`, `ColorKind`, `Color`, `TextStyle`, `ansiSgr`, `ansiMoveTo`, `stripAnsi`, `isNoColor`, and ANSI sequence constants.
- Deviations / follow-ups: `ansi.dart` uses top-level functions/constants instead of an `Ansi` class to satisfy `avoid_classes_with_only_static_members`; `Color` RGB channels are `r`/`g`/`b` to avoid shadowing `Color.red`/`green`/`blue` static constants.

### T1.3 — Text measurement & layout
- Started: 2026-12-15T10:42:00-05:00   Finished: 2026-12-15T10:45:00-05:00
- Files: `lib/src/rendering/char_width.dart`, `lib/src/rendering/text_layout.dart`, `lib/interactive_console.dart`, `test/rendering/text_layout_test.dart`
- Public API: `runeWidth`, `graphemeWidth`, `displayWidth`, `TextAlignment`, `TextOverflow`, `alignText`, `truncateText`, `layoutTextLines`.
- Deviations / follow-ups: none.

### T1.4 — Cell buffer & Canvas
- Started: 2026-12-15T10:45:00-05:00   Finished: 2026-12-15T10:49:00-05:00
- Files: `lib/src/rendering/cell.dart`, `lib/src/rendering/border_style.dart`, `lib/src/rendering/canvas.dart`, `lib/interactive_console.dart`, `test/rendering/canvas_test.dart`
- Public API: `Cell`, `BorderStyle`, `BorderChars`, `CellBuffer`, `Canvas`.
- Deviations / follow-ups: none.

### T1.5 — Frame renderer
- Started: 2026-12-15T10:49:00-05:00   Finished: 2026-12-15T10:53:00-05:00
- Files: `lib/src/rendering/frame_renderer.dart`, `lib/interactive_console.dart`, `test/rendering/frame_renderer_test.dart`
- Public API: `FrameRenderer`.
- Deviations / follow-ups: none.

### T2.1 — Terminal interface + FakeTerminal
- Started: 2026-12-15T10:53:00-05:00   Finished: 2026-12-15T10:57:00-05:00
- Files: `lib/src/terminal/capabilities.dart`, `lib/src/terminal/terminal.dart`, `lib/src/terminal/fake_terminal.dart`, `lib/interactive_console.dart`, `lib/testing.dart`, `test/terminal/fake_terminal_test.dart`
- Public API: `TerminalCapabilities`, `Terminal`, `FakeTerminal`.
- Deviations / follow-ups: none.

### T2.2 — IoTerminal
- Started: 2026-12-15T10:57:00-05:00   Finished: 2026-12-15T11:00:00-05:00
- Files: `lib/src/terminal/io_terminal.dart`, `lib/interactive_console.dart`, `test/terminal/io_terminal_test.dart`
- Public API: `IoTerminal` (`detectCapabilities`, `detectDarkBackground`).
- Deviations / follow-ups: none.

### T2.3 — Key model & Hotkey
- Started: 2026-12-15T11:00:00-05:00   Finished: 2026-12-15T11:04:00-05:00
- Files: `lib/src/input/logical_key.dart`, `lib/src/input/key_event.dart`, `lib/src/input/hotkey.dart`, `lib/interactive_console.dart`, `test/input/hotkey_test.dart`
- Public API: `LogicalKey`, `ConsoleInputEvent`, `KeyEvent`, `PasteEvent`, `HotkeyCallback`, `Hotkey`.
- Deviations / follow-ups: none.

### T2.4 — KeyParser
- Started: 2026-12-15T11:04:00-05:00   Finished: 2026-12-15T11:10:00-05:00
- Files: `lib/src/input/key_parser.dart`, `lib/interactive_console.dart`, `test/input/key_parser_test.dart`
- Public API: `KeyParser`.
- Deviations / follow-ups: none.

### T3.1 — Widget hierarchy
- Started: 2026-12-15T11:10:00-05:00   Finished: 2026-12-15T11:18:00-05:00
- Files: `lib/src/foundation/key.dart`, `lib/src/framework/build_context.dart`, `lib/src/framework/widget.dart`, `lib/interactive_console.dart`, `test/framework/widget_test.dart`
- Public API: `Key`, `LocalKey`, `UniqueKey`, `ValueKey`, `GlobalKey`, `BuildContext`, `VoidCallback`, `Widget`, `StatelessWidget`, `StatefulWidget`, `State`, `Builder`.
- Deviations / follow-ups: `BuildContext.theme` will be added as an extension in T5.1 once `Theme` exists.

### T3.2 — Element tree & BuildOwner
- Started: 2026-12-15T11:18:00-05:00   Finished: 2026-12-15T11:24:00-05:00
- Files: `lib/src/framework/build_owner.dart`, `lib/src/framework/element.dart`, `lib/src/framework/widget.dart`, `lib/interactive_console.dart`, `test/framework/element_test.dart`
- Public API: `BuildOwner`, `Element`, `ComponentElement`, `StatelessElement`, `StatefulElement`.
- Deviations / follow-ups: `Element.updateChild` uses named parameters to satisfy `prefer_named_parameters`.

### T3.3 — BuildContext & InheritedWidget
- Started: 2026-12-15T11:24:00-05:00   Finished: 2026-12-15T11:30:00-05:00
- Files: `lib/src/framework/inherited_widget.dart`, `lib/src/framework/element.dart`, `lib/interactive_console.dart`, `test/framework/inherited_widget_test.dart`
- Public API: `InheritedWidget`, `InheritedElement`, `MediaQueryData`, `MediaQuery`.
- Deviations / follow-ups: none.

### T3.4 — RenderWidget protocol
- Started: 2026-12-15T11:30:00-05:00   Finished: 2026-12-15T11:36:00-05:00
- Files: `lib/src/framework/render_widget.dart`, `lib/src/framework/element.dart`, `lib/interactive_console.dart`, `test/framework/render_widget_test.dart`
- Public API: `RenderLayoutContext`, `PaintContext`, `RenderWidget`, `SingleChildRenderWidget`, `MultiChildRenderWidget`, `RenderElement`, `SingleChildRenderElement`, `MultiChildRenderElement`.
- Deviations / follow-ups: none.

### T3.5 — Binding & run loop
- Started: 2026-12-15T11:36:00-05:00   Finished: 2026-12-15T11:45:00-05:00
- Files: `lib/src/framework/binding.dart`, `lib/interactive_console.dart`, `test/framework/binding_test.dart`
- Public API: `InputEventHandler`, `ConsoleAppController`, `ConsoleApp`, `ConsoleBinding`, `runConsoleApp`.
- Deviations / follow-ups: `runConsoleApp` bridges errors out of `runZonedGuarded` via an external `Completer` so awaiting errors across the error-zone boundary completes cleanly.

### T3.6 — WidgetTester
- Started: 2026-12-15T11:45:00-05:00   Finished: 2026-12-15T11:52:00-05:00
- Files: `lib/src/testing/widget_tester.dart`, `lib/src/framework/binding.dart`, `lib/testing.dart`, `test/testing/widget_tester_test.dart`
- Public API: `Finder`, `find`, `testWidgets`, `WidgetTester`.
- Deviations / follow-ups: `find` is a top-level const `_Finders` instance to satisfy `avoid_classes_with_only_static_members`.

### T4.1 — Text & RichText
- Started: 2026-12-15T11:52:00-05:00   Finished: 2026-12-15T12:00:00-05:00
- Files: `lib/src/widgets/text.dart`, `lib/src/widgets/rich_text.dart`, `lib/interactive_console.dart`, `test/widgets/text_test.dart`
- Public API: `Text`, `TextSpan`, `RichText`.
- Deviations / follow-ups: none.

### T4.2 — Box widgets
- Started: 2026-12-15T12:00:00-05:00   Finished: 2026-12-15T12:12:00-05:00
- Files: `lib/src/widgets/basic.dart`, `lib/src/widgets/container.dart`, `lib/src/rendering/canvas.dart`, `lib/src/rendering/text_layout.dart`, `lib/interactive_console.dart`, `test/widgets/box_widgets_test.dart`
- Public API: `Alignment`, `ConstrainedBox`, `SizedBox`, `Padding`, `Align`, `Center`, `ColoredBox`, `Container`.
- Deviations / follow-ups: `Canvas.drawText` now preserves the underlying cell's `background` when `style.background == null` so `ColoredBox`/`Container` backgrounds show behind `Text` children; fixed `layoutTextLines` height-truncation ellipsis when a line exactly fills `maxWidth`. `Container.border` will be added in T4.4.

### T4.3 — Flex (Row/Column/Expanded/Flexible/Spacer)
- Started: 2026-12-15T12:12:00-05:00   Finished: 2026-12-15T12:20:00-05:00
- Files: `lib/src/widgets/flex.dart`, `lib/interactive_console.dart`, `test/widgets/flex_test.dart`
- Public API: `Axis`, `CrossAxisAlignment`, `FlexFit`, `MainAxisAlignment`, `MainAxisSize`, `FlexParentData`, `Flexible`, `Expanded`, `Spacer`, `Flex`, `Row`, `Column`.
- Deviations / follow-ups: none.

### T4.4 — Decoration & overlay primitives
- Started: 2026-12-15T12:20:00-05:00   Finished: 2026-12-15T12:28:00-05:00
- Files: `lib/src/widgets/divider.dart`, `lib/src/widgets/border.dart`, `lib/src/widgets/stack.dart`, `lib/src/widgets/container.dart`, `lib/interactive_console.dart`, `test/widgets/decoration_stack_test.dart`
- Public API: `Divider`, `VerticalDivider`, `Border`, `StackFit`, `StackParentData`, `Positioned`, `Stack`, plus `Container.border`/`borderStyle`.
- Deviations / follow-ups: none.

### T4.5 — Scaffold
- Started: 2026-12-15T12:28:00-05:00   Finished: 2026-12-15T12:34:00-05:00
- Files: `lib/src/widgets/scaffold.dart`, `lib/interactive_console.dart`, `test/widgets/scaffold_test.dart`
- Public API: `Scaffold`.
- Deviations / follow-ups: none.

### T5.1 — Theme
- Started: 2026-12-15T12:34:00-05:00   Finished: 2026-12-15T12:40:00-05:00
- Files: `lib/src/theme/console_theme_data.dart`, `lib/src/theme/theme.dart`, `lib/src/framework/binding.dart`, `lib/interactive_console.dart`, `test/theme/theme_test.dart`
- Public API: `ConsoleThemeData`, `Theme`, `BuildContextTheme`.
- Deviations / follow-ups: none.

### T5.2 — Focus core
- Started: 2026-12-15T12:40:00-05:00   Finished: 2026-12-15T12:48:00-05:00
- Files: `lib/src/focus/focus_node.dart`, `lib/src/focus/focus_scope.dart`, `lib/src/framework/binding.dart`, `lib/interactive_console.dart`, `test/focus/focus_core_test.dart`
- Public API: `KeyResult`, `KeyEventHandler`, `FocusNode`, `TraversalHandler`, `FocusManager`, `FocusScopeNode`, `FocusScope`, `FocusManagerScope`.
- Deviations / follow-ups: none.

### T5.3 — InteractiveWidget, InteractiveProvider & traversal
- Started: 2026-12-15T12:48:00-05:00   Finished: 2026-12-15T13:02:00-05:00
- Files: `lib/src/focus/interactive.dart`, `lib/src/focus/traversal.dart`, `lib/src/focus/focusable.dart`, `lib/src/focus/focus_node.dart`, `lib/src/focus/focus_scope.dart`, `lib/src/framework/element.dart`, `lib/src/framework/binding.dart`, `lib/src/testing/widget_tester.dart`, `lib/interactive_console.dart`, `test/focus/traversal_test.dart`, `test/framework/inherited_widget_test.dart`
- Public API: `KeyBinding`, `InteractiveWidget`, `InteractiveStatefulWidget`, `InteractiveProvider`, `TraversalDirection`, `ensureInitialFocus`, `handleFocusedNodeLost`, `handleFocusTraversal`, `moveFocusDirection`, `moveFocusNext`, `moveFocusPrevious`, `orderedInteractiveNodes`, `syncFocusRects`, `Focusable`, plus `WidgetTester.focused`/`interactiveWidgets`/`tab()`/`shiftTab()`.
- Deviations / follow-ups: `StatefulElement` now calls `didChangeDependencies()` on initial mount (matching Flutter) so `InteractiveProvider` attaches to `FocusScope` immediately.

### T5.4 — Button
- Started: 2026-12-15T13:02:00-05:00   Finished: 2026-12-15T13:14:00-05:00
- Files: `lib/src/widgets/button.dart`, `lib/src/widgets/text.dart`, `lib/src/focus/focus_scope.dart`, `lib/src/framework/binding.dart`, `lib/interactive_console.dart`, `test/widgets/button_test.dart`
- Public API: `ButtonStyle`, `Button`, `DefaultTextStyle`, plus `FocusScopeNode.shortcuts`/`registerShortcut`/`unregisterShortcut`.
- Deviations / follow-ups: `ConsoleBinding.drawFrame` runs a second build/layout/paint pass when `ensureInitialFocus` dirties the tree on the initial frame so initial focus styling renders immediately.

### T6.1 — Screen & hotkeys
- Started: 2026-12-15T13:14:00-05:00   Finished: 2026-12-15T13:20:00-05:00
- Files: `lib/src/navigation/screen.dart`, `lib/interactive_console.dart`, `test/navigation/screen_test.dart`
- Public API: `ScreenController`, `Screen`.
- Deviations / follow-ups: `Screen.onMaybePop` and `Screen.onShowHelp` hooks will be wired by `Navigator` (T6.2) and `HelpDialog` (T7.8).

### T6.2 — Navigator, routes & Overlay
- Started: 2026-12-15T13:20:00-05:00   Finished: 2026-12-15T13:30:00-05:00
- Files: `lib/src/navigation/route.dart`, `lib/src/navigation/overlay.dart`, `lib/src/navigation/navigator.dart`, `lib/src/framework/binding.dart`, `lib/interactive_console.dart`, `test/navigation/navigator_test.dart`
- Public API: `WidgetBuilder`, `ConsoleRoute`, `ScreenRoute`, `OverlayEntry`, `Overlay`, `OverlayState`, `Navigator`, `NavigatorState`.
- Deviations / follow-ups: Covered opaque routes remain mounted inside `_Offstage` so widget state and focus nodes are preserved across push/pop.

### T6.3 — Dialog
- Started: 2026-12-15T13:30:00-05:00   Finished: 2026-12-15T13:38:00-05:00
- Files: `lib/src/navigation/dialog.dart`, `lib/interactive_console.dart`, `test/navigation/dialog_test.dart`
- Public API: `showDialog`, `DialogRoute`, `Dialog`.
- Deviations / follow-ups: none.

### T6.4 — AlertDialog & ConfirmDialog
- Started: 2026-12-15T13:38:00-05:00   Finished: 2026-12-15T13:45:00-05:00
- Files: `lib/src/navigation/alert_dialog.dart`, `lib/src/navigation/confirm_dialog.dart`, `lib/interactive_console.dart`, `test/navigation/alert_confirm_dialog_test.dart`
- Public API: `showAlertDialog`, `AlertDialog`, `showConfirmDialog`.
- Deviations / follow-ups: none.

### T7.1 — ScrollView & ScrollController
- Started: 2026-12-15T13:45:00-05:00   Finished: 2026-12-15T14:00:00-05:00
- Files: `lib/src/widgets/scroll_view.dart`, `lib/src/focus/interactive.dart`, `lib/interactive_console.dart`, `test/widgets/scroll_view_test.dart`
- Public API: `ScrollController`, `ScrollView`.
- Deviations / follow-ups: none.

### T7.2 — ListView
- Started: 2026-12-15T14:00:00-05:00   Finished: 2026-12-15T14:15:00-05:00
- Files: `lib/src/widgets/list_view.dart`, `lib/interactive_console.dart`, `test/widgets/list_view_test.dart`
- Public API: `IndexedWidgetBuilder`, `ListView`.
- Deviations / follow-ups: none.

### T7.3 — Table
- Started: 2026-12-15T14:15:00-05:00   Finished: 2026-12-15T14:25:00-05:00
- Files: `lib/src/widgets/table.dart`, `lib/interactive_console.dart`, `test/widgets/table_test.dart`
- Public API: `TableSize`, `TableSpacing`, `Table` (`computeColumnWidths`).
- Deviations / follow-ups: none.

### T7.4 — Checkbox & RadioButton
- Started: 2026-12-15T14:25:00-05:00   Finished: 2026-12-15T14:35:00-05:00
- Files: `lib/src/widgets/checkbox.dart`, `lib/src/widgets/radio_button.dart`, `lib/interactive_console.dart`, `test/widgets/checkbox_radio_test.dart`
- Public API: `Checkbox`, `RadioButton`.
- Deviations / follow-ups: none.

### T7.5 — ChoiceList
- Started: 2026-12-15T14:35:00-05:00   Finished: 2026-12-15T14:46:00-05:00
- Files: `lib/src/widgets/choice_list.dart`, `lib/interactive_console.dart`, `test/widgets/choice_list_test.dart`
- Public API: `Choice`, `ChoiceListController`, `ChoiceList`.
- Deviations / follow-ups: none.

### T7.6 — TextBox
- Started: 2026-12-15T14:46:00-05:00   Finished: 2026-12-15T15:00:00-05:00
- Files: `lib/src/widgets/text_box.dart`, `lib/interactive_console.dart`, `test/widgets/text_box_test.dart`
- Public API: `TextEditingController`, `TextBox`.
- Deviations / follow-ups: none.

### T7.7 — Tabs
- Started: 2026-12-15T15:00:00-05:00   Finished: 2026-12-15T15:08:00-05:00
- Files: `lib/src/widgets/tabs.dart`, `lib/interactive_console.dart`, `test/widgets/tabs_test.dart`
- Public API: `Tab`, `TabController`, `Tabs`.
- Deviations / follow-ups: none.

### T7.8 — HelpDialog & Screen help
- Started: 2026-12-15T15:08:00-05:00   Finished: 2026-12-15T15:20:00-05:00
- Files: `lib/src/navigation/help_dialog.dart`, `lib/src/navigation/screen.dart`, `lib/src/framework/binding.dart`, `lib/interactive_console.dart`, `test/navigation/help_dialog_test.dart`
- Public API: `showScreenHelpDialog`, `showHelpDialog`, `HelpDialog`, plus `ConsoleAppController.globalHotkeys`.
- Deviations / follow-ups: none.

### T8.1 — HotkeyBar & KeyHint
- Started: 2026-12-15T15:20:00-05:00   Finished: 2026-12-15T15:30:00-05:00
- Files: `lib/src/widgets/hotkey_bar.dart`, `lib/src/widgets/key_hint.dart`, `lib/src/focus/focus_scope.dart`, `lib/interactive_console.dart`, `test/widgets/hotkey_bar_test.dart`
- Public API: `HotkeyBar`, `KeyHint`, plus `FocusScopeNode.addListener`/`removeListener`.
- Deviations / follow-ups: none.

### T8.2 — DotLeader / LeaderRow
- Started: 2026-12-15T15:30:00-05:00   Finished: 2026-12-15T15:35:00-05:00
- Files: `lib/src/widgets/dot_leader.dart`, `lib/interactive_console.dart`, `test/widgets/dot_leader_test.dart`
- Public API: `formatDotGap`, `DotLeader`, `LeaderRow`.
- Deviations / follow-ups: none.

### T8.3 — Status, time & Spinner widgets
- Started: 2026-12-15T15:35:00-05:00   Finished: 2026-12-15T15:46:00-05:00
- Files: `lib/src/widgets/status_text.dart`, `lib/src/widgets/time_text.dart`, `lib/src/widgets/spinner.dart`, `lib/interactive_console.dart`, `test/widgets/status_time_spinner_test.dart`
- Public API: `StatusLevel`, `StatusText`, `Badge`, `formatClockTime`, `formatRoundedTenths`, `PeriodicBuilder`, `ElapsedText`, `ClockText`, `SpinnerStyle`, `Spinner`.
- Deviations / follow-ups: none.

### T8.4 — Async builders & notifiers
- Started: 2026-12-15T15:46:00-05:00   Finished: 2026-12-15T15:56:00-05:00
- Files: `lib/src/foundation/notifier.dart`, `lib/src/widgets/builders.dart`, `lib/interactive_console.dart`, `test/widgets/builders_test.dart`
- Public API: `Listenable`, `ValueListenable`, `ChangeNotifier`, `ValueNotifier`, `ConnectionState`, `AsyncSnapshot`, `ValueListenableBuilder`, `StreamBuilder`, `FutureBuilder`.
- Deviations / follow-ups: none.

### T8.5 — ProgressBar
- Started: 2026-12-15T15:56:00-05:00   Finished: 2026-12-15T16:02:00-05:00
- Files: `lib/src/widgets/progress_bar.dart`, `lib/interactive_console.dart`, `test/widgets/progress_bar_test.dart`
- Public API: `ProgressBar`.
- Deviations / follow-ups: none.

### T8.6 — Visibility
- Started: 2026-12-15T16:02:00-05:00   Finished: 2026-12-15T16:10:00-05:00
- Files: `lib/src/widgets/visibility.dart`, `lib/src/focus/interactive.dart`, `lib/interactive_console.dart`, `test/widgets/visibility_test.dart`
- Public API: `Visibility`.
- Deviations / follow-ups: none.

### T8.7 — LogView
- Started: 2026-12-15T16:10:00-05:00   Finished: 2026-12-15T16:15:00-05:00
- Files: `lib/src/widgets/log_view.dart`, `lib/interactive_console.dart`, `test/widgets/log_view_test.dart`
- Public API: `LogView`.
- Deviations / follow-ups: none.

### T8.8 — Toast / Snackbar
- Started: 2026-12-15T16:16:00-05:00   Finished: 2026-12-15T16:22:00-05:00
- Files: `lib/src/widgets/toast.dart`, `lib/interactive_console.dart`, `test/widgets/toast_test.dart`
- Public API: `ToastPosition`, `ToastHandle`, `Toast`, `showToast`.
- Deviations / follow-ups: none.

### T9.1 — Examples
- Started: 2026-12-15T16:23:00-05:00   Finished: 2026-12-15T16:33:00-05:00
- Files: `example/package_selector.dart`, `example/runner_dashboard.dart`, `example/gallery.dart`, `test/examples_test.dart`
- Public API: `PackageSelectorApp`, `RunnerDashboardApp`, `GalleryApp`.
- Deviations / follow-ups: none.

### T9.2 — Keyboard accessibility audit
- Started: 2026-12-15T16:34:00-05:00   Finished: 2026-12-15T16:40:00-05:00
- Files: `test/accessibility_audit_test.dart`
- Public API: n/a (verification suite).
- Deviations / follow-ups: none.

### T9.3 — Documentation
- Started: 2026-12-15T16:41:00-05:00   Finished: 2026-12-15T16:45:00-05:00
- Files: `README.md`, `CHANGELOG.md`
- Public API: documentation only.
- Deviations / follow-ups: none.

### T9.4 — Hardening
- Started: 2026-12-15T16:46:00-05:00   Finished: 2026-12-15T16:50:00-05:00
- Files: `test/performance_test.dart`
- Public API: n/a (verification suite).
- Deviations / follow-ups: interactive TTY emulator checks skipped in headless environment; verified via `FakeTerminal` and `WidgetTester` (123 tests passing, 1000-row `ListView.builder` < 5 ms/frame).

### T9.5 — run_builder migration guide
- Started: 2026-12-15T16:51:00-05:00   Finished: 2026-12-15T16:54:00-05:00
- Files: `MIGRATION.md`
- Public API: documentation only.
- Deviations / follow-ups: none.
-->
