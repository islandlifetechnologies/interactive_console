import '../focus/focus_scope.dart';
import '../focus/interactive.dart';
import '../foundation/key.dart';
import '../framework/build_context.dart';
import '../framework/widget.dart';
import '../input/hotkey.dart';
import '../rendering/text_style.dart';
import '../theme/theme.dart';
import 'basic.dart';
import 'rich_text.dart';

/// Displays a single inline `[key] label` hint, or all bindings of the
/// currently focused [InteractiveWidget] via [KeyHint.focused].
class const KeyHint._({
  /// Optional description overriding [hotkey.label].
  final String? description,

  /// Whether to read bindings from the currently focused widget.
  final bool focused = false,

  /// The hotkey to display (ignored when [focused] is `true`).
  final Hotkey? hotkey,

  super.key,

  /// Style applied to the `[key]` part (defaults to theme accent).
  final TextStyle? keyStyle,

  /// Style applied to the description part (defaults to theme text).
  final TextStyle? labelStyle,

  /// Separator between multiple hints when [focused] is `true`.
  final String separator = '  ',
}) extends StatefulWidget {
  /// Displays a single `[key] label` hint for [hotkey].
  const KeyHint({
    String? description,
    required Hotkey hotkey,
    Key? key,
    TextStyle? keyStyle,
    TextStyle? labelStyle,
  }) : this._(
         description: description,
         hotkey: hotkey,
         key: key,
         keyStyle: keyStyle,
         labelStyle: labelStyle,
       );

  /// Displays the [InteractiveWidget.keyBindings] of the currently focused
  /// control in the active [FocusScope].
  const KeyHint.focused({
    Key? key,
    TextStyle? keyStyle,
    TextStyle? labelStyle,
    String separator = '  ',
  }) : this._(
         focused: true,
         key: key,
         keyStyle: keyStyle,
         labelStyle: labelStyle,
         separator: separator,
       );

  @override
  State createState() => _KeyHintState();
}

class _KeyHintState() extends State<KeyHint> {
  FocusScopeNode? _scope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = widget.focused ? FocusScope.maybeOf(context) : null;
    if (_scope != scope) {
      _scope?.removeListener(_onFocusChanged);
      _scope = scope;
      _scope?.addListener(_onFocusChanged);
    }
  }

  @override
  void dispose() {
    _scope?.removeListener(_onFocusChanged);
    _scope = null;
    super.dispose();
  }

  void _onFocusChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final kStyle = widget.keyStyle ?? theme.accent;
    final lStyle = widget.labelStyle ?? theme.text;

    if (!widget.focused) {
      final hk = widget.hotkey;
      if (hk == null) {
        return const SizedBox.shrink();
      }
      final label = widget.description ?? hk.label;
      return RichText(
        text: TextSpan(
          children: [
            TextSpan(style: kStyle, text: hk.describe()),
            if (label != null && label.isNotEmpty)
              TextSpan(style: lStyle, text: ' $label'),
          ],
        ),
      );
    }

    final manager = FocusManagerScope.maybeOf(context);
    final target = manager?.activeScope?.focusedNode?.interactive;
    if (target is! InteractiveWidget || target.keyBindings.isEmpty) {
      return const SizedBox.shrink();
    }

    final spans = <TextSpan>[];
    for (var i = 0; i < target.keyBindings.length; i++) {
      if (i > 0) {
        spans.add(TextSpan(style: lStyle, text: widget.separator));
      }
      final b = target.keyBindings[i];
      spans.add(TextSpan(style: kStyle, text: b.hotkey.describe()));
      if (b.description.isNotEmpty) {
        spans.add(TextSpan(style: lStyle, text: ' ${b.description}'));
      }
    }
    return RichText(text: TextSpan(children: spans));
  }
}
