import '../framework/build_context.dart';
import '../framework/widget.dart';
import '../rendering/text_style.dart';
import '../theme/theme.dart';
import 'basic.dart';
import 'text.dart';

/// Semantic severity level for [StatusText] and [Badge].
enum StatusLevel {
  /// Default / neutral status.
  neutral,

  /// Informational / accent status.
  info,

  /// Success / complete status.
  success,

  /// Warning / running status.
  warning,

  /// Error / failure status.
  error,
}

/// Displays a status [label] colored according to [level].
class const StatusText(
  /// The status text to display.
  final String label, {
  super.key,

  /// Semantic level mapping to the active [Theme].
  final StatusLevel level = StatusLevel.neutral,

  /// Optional style merged on top of the semantic level style.
  final TextStyle? style,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final base = switch (level) {
      StatusLevel.neutral => theme.text,
      StatusLevel.info => theme.accent,
      StatusLevel.success => theme.success,
      StatusLevel.warning => theme.warning,
      StatusLevel.error => theme.error,
    };
    return Text(label, style: base.merge(style));
  }
}

/// A compact inline badge with background highlight and semantic [level].
class const Badge(
  /// The badge text to display.
  final String label, {
  super.key,

  /// Semantic level mapping to the active [Theme].
  final StatusLevel level = StatusLevel.neutral,

  /// Optional style overrides.
  final TextStyle? style,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final base = switch (level) {
      StatusLevel.neutral => theme.muted,
      StatusLevel.info => theme.accent,
      StatusLevel.success => theme.success,
      StatusLevel.warning => theme.warning,
      StatusLevel.error => theme.error,
    };
    final effective = base.merge(style);
    final child = Text(' $label ', style: effective);
    if (effective.background != null) {
      return ColoredBox(color: effective.background!, child: child);
    }
    return child;
  }
}
