import '../focus/focus_node.dart';
import '../focus/focus_scope.dart';
import '../focus/traversal.dart';
import '../foundation/geometry.dart';
import '../framework/build_context.dart';
import '../framework/render_widget.dart';
import '../framework/widget.dart';
import '../input/key_event.dart';
import '../input/logical_key.dart';
import '../rendering/border_style.dart';
import '../rendering/cell.dart';
import '../rendering/text_style.dart';
import '../theme/theme.dart';
import '../widgets/basic.dart';
import '../widgets/border.dart';
import '../widgets/stack.dart';
import 'navigator.dart';
import 'route.dart';

/// Displays a modal dialog above the current route using [DialogRoute].
Future<T?> showDialog<T>(
  BuildContext context, {
  bool barrierDismissible = true,
  required WidgetBuilder builder,
  bool dimBackground = true,
  String? name,
}) {
  return Navigator.of(context).push<T>(
    DialogRoute<T>(
      barrierDismissible: barrierDismissible,
      builder: builder,
      dimBackground: dimBackground,
      name: name,
    ),
  );
}

/// A non-opaque, modal [ConsoleRoute] that traps focus and input.
class DialogRoute<T>({
  /// Whether pressing `Esc` closes the dialog with a `null` result.
  final bool barrierDismissible = true,

  /// Builds the dialog widget (typically a [Dialog] or `AlertDialog`).
  required final WidgetBuilder builder,

  /// Whether cells behind the dialog are dimmed.
  final bool dimBackground = true,

  super.name,
}) extends ConsoleRoute<T> {
  @override
  bool get opaque => false;

  @override
  Widget build(BuildContext context) {
    return _DialogRouteHost(
      barrierDismissible: barrierDismissible,
      dimBackground: dimBackground,
      child: builder(context),
    );
  }
}

/// A centered, bordered dialog box rendered on top of the current screen.
class const Dialog({
  /// Border line style around the dialog.
  final BorderStyle borderStyle = BorderStyle.rounded,

  super.key,

  /// Optional maximum height in rows.
  final int? maxHeight,

  /// Optional maximum width in columns.
  final int? maxWidth,

  /// Inner padding between the border and [child].
  final EdgeInsets padding = const EdgeInsets.symmetric(
    horizontal: 2,
    vertical: 1,
  ),

  /// Optional title drawn on the top border.
  final String? title,

  /// The content displayed inside the dialog.
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final resolvedMaxW = maxWidth ?? (context.width - 4).clamp(10, 72);
    final resolvedMaxH = maxHeight ?? (context.height - 2).clamp(5, 40);

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: resolvedMaxH,
          maxWidth: resolvedMaxW,
        ),
        child: _DialogBackdrop(
          child: Border(
            borderStyle: borderStyle,
            padding: padding,
            style: theme.border,
            title: title,
            titleStyle: theme.dialogTitle,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Clears underlying cells inside the dialog's bounds so screen text underneath
/// does not bleed through.
class const _DialogBackdrop({required Widget super.child})
    extends SingleChildRenderWidget {
  @override
  Size layout(BoxConstraints constraints, RenderLayoutContext context) {
    final c = context.child;
    if (c == null) {
      return constraints.smallest;
    }
    return context.layoutChild(c, constraints);
  }

  @override
  void paint(PaintContext context) {
    final size = context.element.size;
    if (!size.isEmpty) {
      context.canvas.fill(
        rect: Rect.fromLTWH(
          height: size.height,
          left: 0,
          top: 0,
          width: size.width,
        ),
        style: TextStyle.empty,
      );
    }
    final c = context.child;
    if (c != null) {
      context.paintChild(c, Offset.zero);
    }
  }
}

class const _DialogRouteHost({
  required final bool barrierDismissible,
  required final bool dimBackground,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State createState() => _DialogRouteHostState();
}

class _DialogRouteHostState() extends State<_DialogRouteHost> {
  late final FocusScopeNode _scope;
  FocusManager? _focusManager;

  @override
  void initState() {
    super.initState();
    _scope = FocusScopeNode(
      debugLabel: 'DialogRoute',
      isModal: true,
      onFocusedNodeLost: handleFocusedNodeLost,
      onScreenHotkey: _handleDialogKey,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final manager = FocusManagerScope.maybeOf(context);
    if (_focusManager != manager) {
      _focusManager?.removeScope(_scope);
      _focusManager = manager;
      manager?.pushScope(_scope);
    }
  }

  @override
  void dispose() {
    _focusManager?.removeScope(_scope);
    _focusManager = null;
    super.dispose();
  }

  KeyResult _handleDialogKey(KeyEvent event) {
    for (final entry in _scope.shortcuts.entries) {
      if (entry.key.matches(event)) {
        entry.value();
        return KeyResult.handled;
      }
    }
    if (widget.barrierDismissible &&
        event.key == LogicalKey.escape &&
        !event.ctrl &&
        !event.alt &&
        !event.shift) {
      Navigator.maybeOf(context)?.pop();
      return KeyResult.handled;
    }
    return KeyResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return FocusScope(
      node: _scope,
      child: Stack(
        fit: StackFit.expand,
        children: [if (widget.dimBackground) const _DimBarrier(), widget.child],
      ),
    );
  }
}

/// Dims all existing cells in the buffer behind the modal dialog.
class const _DimBarrier() extends RenderWidget {
  @override
  Size layout(BoxConstraints constraints, RenderLayoutContext context) =>
      constraints.biggest;

  @override
  void paint(PaintContext context) {
    final canvas = context.canvas;
    final buf = canvas.buffer;
    for (var y = 0; y < buf.height; y++) {
      for (var x = 0; x < buf.width; x++) {
        final cell = buf.cellAt(x: x, y: y);
        if (!cell.isContinuation) {
          buf.setCell(
            cell: Cell(
              grapheme: cell.grapheme,
              style: cell.style.copyWith(dim: true),
            ),
            x: x,
            y: y,
          );
        }
      }
    }
  }
}
