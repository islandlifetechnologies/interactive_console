import 'package:interactive_console/interactive_console.dart';

Future<void> main() => runConsoleApp(const RunnerDashboardApp());

/// Example build-runner dashboard modeled after `run_builder`.
class const RunnerDashboardApp({
  /// Fixed elapsed duration for deterministic tests; `null` uses live defaults.
  final Duration? elapsed,
  super.key,

  /// Fixed clock timestamp for deterministic tests; `null` uses `DateTime.now()`.
  final DateTime? now,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Navigator(
      exitOnEmptyStack: true,
      home: _RunnerDashboardScreen(elapsed: elapsed, now: now),
    );
  }
}

class const _RunnerDashboardScreen({
  final Duration? elapsed,
  final DateTime? now,
}) extends StatefulWidget {
  @override
  State<_RunnerDashboardScreen> createState() => _RunnerDashboardScreenState();
}

class _RunnerDashboardScreenState() extends State<_RunnerDashboardScreen> {
  final _logs = <String>[
    '\x1B[32m[core_models]\x1B[0m Succeeded after 1.2s with 4 outputs',
    '\x1B[33m[api_client]\x1B[0m Running build_runner...',
    '\x1B[90m[ui_kit]\x1B[0m Waiting for dependencies',
  ];
  var _showLogs = true;
  var _statusMessage = 'Watching 3 packages';

  Future<void> _promptRestart() async {
    final confirmed = await showConfirmDialog(
      context,
      message: 'Clean build caches and restart all runners?',
      title: 'Clean & Restart',
    );
    if (!mounted || !confirmed) {
      return;
    }
    setState(() {
      _statusMessage = 'Restarted all runners';
      _logs.add('\x1B[36m[runner]\x1B[0m Clean & restart triggered');
    });
  }

  void _toggleLogs() {
    setState(() {
      _showLogs = !_showLogs;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final elapsed = widget.elapsed ?? const Duration(seconds: 14);
    final clock = widget.now != null
        ? ClockText(live: false, time: widget.now)
        : const ClockText();

    return Screen(
      canPop: false,
      hotkeys: {
        Hotkey.char('r', label: 'Clean & Restart'): _promptRestart,
        Hotkey.char('l', label: 'Toggle Logs'): _toggleLogs,
        Hotkey.char('q', label: 'Quit'): () => Navigator.of(context).pop(),
      },
      title: 'Build Runner',
      child: Scaffold(
        footer: const Row(
          children: [
            Expanded(child: HotkeyBar()),
            KeyHint.focused(),
          ],
        ),
        header: ColoredBox(
          color: theme.header.background ?? theme.accent.foreground!,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1),
            child: Row(
              children: [
                Text(
                  'Build Runner Dashboard',
                  style: theme.header.copyWith(bold: true),
                ),
                const Spacer(),
                StatusText(_statusMessage, level: StatusLevel.info),
                const SizedBox(width: 2),
                clock,
              ],
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(1),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Border(
                title: 'Packages',
                child: Column(
                  children: [
                    const LeaderRow(
                      left: Text('core_models'),
                      right: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          StatusText('Complete', level: StatusLevel.success),
                          SizedBox(width: 1),
                          ElapsedText(elapsed: Duration(seconds: 1)),
                        ],
                      ),
                    ),
                    LeaderRow(
                      left: const Text('api_client'),
                      right: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const StatusText(
                            'Running',
                            level: StatusLevel.warning,
                          ),
                          const SizedBox(width: 1),
                          ElapsedText(elapsed: elapsed),
                        ],
                      ),
                    ),
                    const LeaderRow(
                      left: Text('ui_kit'),
                      right: StatusText('Queued', level: StatusLevel.neutral),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 1),
              const ProgressBar(label: 'Overall', value: 0.65),
              const SizedBox(height: 1),
              Row(
                children: [
                  Button(
                    autofocus: true,
                    onActivate: _promptRestart,
                    child: const Text('Clean & Restart'),
                  ),
                  const SizedBox(width: 2),
                  Button(
                    onActivate: _toggleLogs,
                    child: Text(_showLogs ? 'Hide Logs' : 'Show Logs'),
                  ),
                ],
              ),
              if (_showLogs) ...[
                const SizedBox(height: 1),
                Expanded(
                  child: Border(
                    title: 'Logs',
                    child: LogView(lines: List.of(_logs)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
