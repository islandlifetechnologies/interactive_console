import 'package:interactive_console/interactive_console.dart';

Future<void> main() => runConsoleApp(const PackageSelectorApp());

/// Example package-selection prompt modeled after `run_builder`.
class const PackageSelectorApp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Navigator(
      exitOnEmptyStack: true,
      home: const _PackageSelectorScreen(),
    );
  }
}

class const _PackageSelectorScreen() extends StatefulWidget {
  @override
  State<_PackageSelectorScreen> createState() => _PackageSelectorScreenState();
}

class _PackageSelectorScreenState() extends State<_PackageSelectorScreen> {
  static const _packages = ['core_models', 'api_client', 'ui_kit', 'app_shell'];

  final _controller = const ChoiceListController();
  final _selected = <String>{'core_models', 'api_client'};
  var _confirmed = false;

  void _confirm() {
    setState(() {
      _confirmed = true;
    });
  }

  void _onChoiceChanged(String value, bool isSelected) {
    setState(() {
      if (isSelected) {
        _selected.add(value);
      } else {
        _selected.remove(value);
      }
      _confirmed = false;
    });
  }

  void _toggleAll() {
    setState(() {
      _controller.toggleAll<String>(
        choices: [
          for (final pkg in _packages) Choice(child: Text(pkg), value: pkg),
        ],
        onChanged: _onChoiceChanged,
        selected: _selected,
      );
      _confirmed = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final choices = [
      for (final pkg in _packages) Choice(child: Text(pkg), value: pkg),
    ];

    return Screen(
      canPop: false,
      hotkeys: {
        Hotkey.char('a', label: 'Toggle All'): _toggleAll,
        const Hotkey(key: LogicalKey.enter, label: 'Confirm'): _confirm,
        Hotkey.char('q', label: 'Quit'): () => Navigator.of(context).pop(),
      },
      title: 'Select Packages',
      child: Scaffold(
        footer: const HotkeyBar(),
        header: ColoredBox(
          color: theme.header.background ?? theme.accent.foreground!,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1),
            child: Row(
              children: [
                Text(
                  'Select packages to build',
                  style: theme.header.copyWith(bold: true),
                ),
                const Spacer(),
                Text(
                  '${_selected.length}/${_packages.length} selected',
                  style: theme.muted,
                ),
              ],
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(1),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Border(
                  title: 'Packages',
                  child: ChoiceList<String>(
                    autofocus: true,
                    choices: choices,
                    onChanged: _onChoiceChanged,
                    selected: _selected,
                    toggleOnEnter: false,
                  ),
                ),
              ),
              const SizedBox(height: 1),
              Row(
                children: [
                  Button(
                    onActivate: _toggleAll,
                    child: const Text('Toggle All'),
                  ),
                  const SizedBox(width: 2),
                  Button(onActivate: _confirm, child: const Text('Confirm')),
                  const SizedBox(width: 2),
                  if (_confirmed)
                    StatusText(
                      'Confirmed ${_selected.length} package(s)',
                      level: StatusLevel.success,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
