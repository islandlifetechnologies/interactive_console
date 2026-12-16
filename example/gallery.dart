import 'package:interactive_console/interactive_console.dart';

Future<void> main() => runConsoleApp(const GalleryApp());

/// Interactive showcase of `interactive_console` widgets organized with [Tabs].
class const GalleryApp({
  super.key,

  /// Fixed clock timestamp for deterministic tests.
  final DateTime? now,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Navigator(exitOnEmptyStack: true, home: _GalleryScreen(now: now));
  }
}

class const _GalleryScreen({final DateTime? now}) extends StatefulWidget {
  @override
  State<_GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState() extends State<_GalleryScreen> {
  final _selectedChoices = <String>{'alpha'};
  final _tabController = TabController();
  final _textController = TextEditingController(text: 'hello');
  var _buttonCount = 0;
  var _checkboxValue = true;
  String? _lastPromptInput;
  var _radioGroup = 'dark';

  @override
  void dispose() {
    _tabController.dispose();
    _textController.dispose();
    super.dispose();
  }

  Future<void> _openInputDialog() async {
    final controller = TextEditingController();
    try {
      final result = await showAlertDialog<String>(
        context,
        actions: [
          Button.text('Cancel', onActivate: () => Navigator.of(context).pop()),
          Button.text(
            'Submit',
            onActivate: () => Navigator.of(context).pop(controller.text),
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Type a note below:'),
            const SizedBox(height: 1),
            TextBox(
              autofocus: true,
              controller: controller,
              onSubmitted: (value) => Navigator.of(context).pop(value),
              placeholder: 'Type something here...',
            ),
          ],
        ),
        maxWidth: 44,
        title: const Text('Enter Value'),
      );
      if (mounted && result != null && result.isNotEmpty) {
        setState(() {
          _lastPromptInput = result;
        });
      }
    } finally {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final clock = widget.now != null
        ? ClockText(live: false, time: widget.now)
        : const ClockText();

    final controlsTab = ScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Button(
                onActivate: () => setState(() => _buttonCount++),
                child: Text('Clicked: $_buttonCount'),
              ),
              const SizedBox(width: 2),
              Button(
                onActivate: _openInputDialog,
                child: const Text('Prompt Input...'),
              ),
              const SizedBox(width: 2),
              Checkbox(
                label: const Text('Enable feature'),
                onChanged: (v) => setState(() => _checkboxValue = v ?? false),
                value: _checkboxValue,
              ),
            ],
          ),
          if (_lastPromptInput != null) ...[
            const SizedBox(height: 1),
            StatusText(
              'Entered: $_lastPromptInput',
              level: StatusLevel.success,
            ),
          ],
          const SizedBox(height: 1),
          Row(
            children: [
              RadioButton<String>(
                groupValue: _radioGroup,
                label: const Text('Dark'),
                onChanged: (v) => setState(() => _radioGroup = v),
                value: 'dark',
              ),
              const SizedBox(width: 2),
              RadioButton<String>(
                groupValue: _radioGroup,
                label: const Text('Light'),
                onChanged: (v) => setState(() => _radioGroup = v),
                value: 'light',
              ),
            ],
          ),
          const SizedBox(height: 1),
          TextBox(controller: _textController, placeholder: 'Filter...'),
          const SizedBox(height: 1),
          ChoiceList<String>(
            choices: const [
              Choice(child: Text('Alpha'), value: 'alpha'),
              Choice(child: Text('Beta'), value: 'beta'),
            ],
            onChanged: (v, sel) {
              setState(() {
                if (sel) {
                  _selectedChoices.add(v);
                } else {
                  _selectedChoices.remove(v);
                }
              });
            },
            selected: _selectedChoices,
          ),
        ],
      ),
    );

    const dataTab = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Table(
          border: BorderStyle.single,
          header: ['Package', 'Status', 'Time'],
          rows: [
            ['core', 'OK', '0.8s'],
            ['client', 'OK', '1.4s'],
          ],
        ),
        SizedBox(height: 1),
        Expanded(
          child: LogView(
            lines: [
              '\x1B[32m[info]\x1B[0m Gallery initialized',
              '\x1B[36m[debug]\x1B[0m Rendering table & logs',
            ],
          ),
        ),
      ],
    );

    final statusTab = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const LeaderRow(
          left: Text('Build status'),
          right: Badge('PASS', level: StatusLevel.success),
        ),
        const LeaderRow(
          left: Text('Elapsed'),
          right: ElapsedText(elapsed: Duration(seconds: 42)),
        ),
        LeaderRow(left: const Text('Clock'), right: clock),
        const SizedBox(height: 1),
        const ProgressBar(label: 'Progress', value: 0.75),
        const SizedBox(height: 1),
        const Row(
          children: [
            Spinner(interval: Duration(seconds: 60)),
            SizedBox(width: 1),
            StatusText('All systems nominal', level: StatusLevel.info),
          ],
        ),
      ],
    );

    return Screen(
      canPop: false,
      hotkeys: {
        Hotkey.char('i', label: 'Prompt Input'): _openInputDialog,
        Hotkey.char('q', label: 'Quit'): () => Navigator.of(context).pop(),
      },
      title: 'Widget Gallery',
      child: Scaffold(
        footer: const HotkeyBar(),
        header: ColoredBox(
          color: theme.header.background ?? theme.accent.foreground!,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1),
            child: Text(
              'interactive_console Gallery',
              style: theme.header.copyWith(bold: true),
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(1),
          child: Tabs(
            autofocus: true,
            controller: _tabController,
            tabs: [
              Tab(child: controlsTab, label: 'Controls'),
              const Tab(child: dataTab, label: 'Data & Logs'),
              Tab(child: statusTab, label: 'Status'),
            ],
          ),
        ),
      ),
    );
  }
}
