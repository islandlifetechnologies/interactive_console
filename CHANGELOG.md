## 1.0.0

- Initial release of `interactive_console`.
- Added ANSI/Unicode cell rendering (`Canvas`, `FrameRenderer`, `TerminalCapabilities`, `IoTerminal`, `FakeTerminal`).
- Added Flutter/jaspr-style widget framework (`Widget`, `BuildContext`, `BuildOwner`, `Element`, `InheritedWidget`, `ConsoleBinding`, `runConsoleApp`).
- Added layout, text, data, status, and async widgets (`Scaffold`, `Row`, `Column`, `Stack`, `Border`, `Text`, `RichText`, `Table`, `DotLeader`, `LeaderRow`, `StatusText`, `Badge`, `ProgressBar`, `Spinner`, `ElapsedText`, `ClockText`, `HotkeyBar`, `KeyHint`, `LogView`, `Toast`, `Visibility`, `ValueListenableBuilder`, `StreamBuilder`, `FutureBuilder`).
- Added keyboard focus management and interactive controls (`InteractiveProvider`, `InteractiveWidget`, `FocusNode`, `FocusScope`, `Button`, `Checkbox`, `RadioButton`, `ChoiceList`, `TextBox`, `ScrollView`, `ListView`, `Tabs`).
- Added navigation and modal dialogs (`Navigator`, `Screen`, `Dialog`, `AlertDialog`, `ConfirmDialog`, `HelpDialog`).
- Added `WidgetTester` (`package:interactive_console/testing.dart`) and example applications (`example/package_selector.dart`, `example/runner_dashboard.dart`, `example/gallery.dart`).
