import 'dart:async';

import 'package:clock/clock.dart';

import '../framework/build_context.dart';
import '../framework/widget.dart';
import '../rendering/text_style.dart';
import '../theme/theme.dart';
import 'text.dart';

/// Formats a [DateTime] as `HH:MM:SS` (ported from `run_builder`).
String formatClockTime(DateTime? dt) {
  if (dt == null) {
    return '--:--:--';
  }
  final h = dt.hour.toString().padLeft(2, '0');
  final m = dt.minute.toString().padLeft(2, '0');
  final s = dt.second.toString().padLeft(2, '0');
  return '$h:$m:$s';
}

/// Formats [elapsedMs] as rounded tenths of a second, e.g. `1.2s`
/// (ported from `run_builder`).
String formatRoundedTenths(int elapsedMs) {
  final roundedTenths = (elapsedMs + 50) ~/ 100;
  final seconds = roundedTenths / 10.0;
  return '${seconds.toStringAsFixed(1)}s';
}

/// Rebuilds its subtree on a periodic [interval], cancelling the timer on
/// dispose.
class const PeriodicBuilder({
  /// Interval between ticks.
  final Duration interval = const Duration(seconds: 1),

  super.key,

  /// Called on each tick (starting at `0`) to build the child widget.
  required final Widget Function(BuildContext context, int tick) builder,
}) extends StatefulWidget {
  @override
  State createState() => _PeriodicBuilderState();
}

/// Displays an elapsed duration formatted to rounded tenths (`1.2s`), either
/// from a static [elapsed] or live since [since] using `clock`.
class const ElapsedText({
  /// Static elapsed duration to display.
  final Duration? elapsed,

  super.key,

  /// Optional start timestamp for a live ticking timer.
  final DateTime? since,

  /// Text style (defaults to theme muted).
  final TextStyle? style,

  /// Tick interval when [since] is non-null.
  final Duration updateInterval = const Duration(milliseconds: 100),
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final effectiveStyle = style ?? context.theme.muted;
    if (since == null) {
      final ms = elapsed?.inMilliseconds ?? 0;
      return Text(formatRoundedTenths(ms), style: effectiveStyle);
    }
    return PeriodicBuilder(
      interval: updateInterval,
      builder: (_, _) {
        final ms = clock.now().difference(since!).inMilliseconds;
        return Text(
          formatRoundedTenths(ms < 0 ? 0 : ms),
          style: effectiveStyle,
        );
      },
    );
  }
}

/// Displays a `HH:MM:SS` clock, either for a static [time] or live using `clock`.
class const ClockText({
  super.key,

  /// Whether to tick live using `clock.now()` when [time] is `null`.
  final bool live = false,

  /// Text style (defaults to theme text).
  final TextStyle? style,

  /// Static timestamp to display (renders `--:--:--` when `null` and `!live`).
  final DateTime? time,

  /// Tick interval when [live] is `true`.
  final Duration updateInterval = const Duration(seconds: 1),
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final effectiveStyle = style ?? context.theme.text;
    if (!live || time != null) {
      return Text(formatClockTime(time), style: effectiveStyle);
    }
    return PeriodicBuilder(
      interval: updateInterval,
      builder: (_, _) =>
          Text(formatClockTime(clock.now()), style: effectiveStyle),
    );
  }
}

class _PeriodicBuilderState() extends State<PeriodicBuilder> {
  var _tick = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void didUpdateWidget(PeriodicBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.interval != oldWidget.interval) {
      _timer?.cancel();
      _startTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }

  void _startTimer() {
    _timer = Timer.periodic(widget.interval, (_) {
      if (mounted) {
        setState(() => _tick++);
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _tick);
}
