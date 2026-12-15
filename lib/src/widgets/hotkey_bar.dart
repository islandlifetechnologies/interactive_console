import '../framework/build_context.dart';
import '../framework/widget.dart';
import '../input/hotkey.dart';
import '../navigation/screen.dart';
import '../rendering/text_layout.dart';
import '../rendering/text_style.dart';
import '../theme/theme.dart';
import 'basic.dart';
import 'text.dart';

/// Displays labeled hotkeys from the enclosing [Screen] (plus [extra]).
class const HotkeyBar({
  /// Additional hotkeys appended after the screen's hotkeys.
  final List<Hotkey> extra = const [],

  super.key,

  /// Separator placed between adjacent `[key] label` items.
  final String separator = '  ',

  /// Base style for the bar (defaults to theme accent).
  final TextStyle? style,

  /// Whether to soft-wrap across multiple lines when wider than available width.
  final bool wrap = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final screenHotkeys =
        Screen.maybeOf(context)?.effectiveHotkeys ?? const <Hotkey>[];
    final combined = <Hotkey>[
      ...screenHotkeys,
      ...extra,
    ].where((hk) => hk.label != null && hk.label!.isNotEmpty).toList();

    if (combined.isEmpty) {
      return const SizedBox.shrink();
    }

    final text = combined
        .map((hk) => '${hk.describe()} ${hk.label}')
        .join(separator);

    return Text(
      text,
      maxHeight: wrap ? null : 1,
      overflow: TextOverflow.ellipsis,
      softWrap: wrap,
      style: style ?? theme.accent,
    );
  }
}
