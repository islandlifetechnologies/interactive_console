import 'package:meta/meta.dart';

import '../foundation/geometry.dart';
import '../framework/element.dart';
import '../framework/widget.dart';
import '../input/hotkey.dart';
import '../input/key_event.dart';
import '../input/logical_key.dart';
import '../widgets/visibility.dart';
import 'focus_node.dart';
import 'focus_scope.dart';

/// Describes a key binding published by an [InteractiveWidget] for `HelpDialog`
/// and `KeyHint`.
@immutable
class const KeyBinding({
  /// Human-readable description of what the key does.
  required final String description,

  /// The key combination.
  required final Hotkey hotkey,
}) {
  @override
  int get hashCode => Object.hash(hotkey, description);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is KeyBinding &&
          hotkey == other.hotkey &&
          description == other.description;
}

/// Contract implemented by every interactive widget via [InteractiveProvider].
///
/// The focus and keyboard traversal system routes key events exclusively to
/// [InteractiveWidget]s and visits every enabled [InteractiveWidget] during
/// Tab / Shift+Tab and directional navigation.
abstract interface class const InteractiveWidget() {
  /// Whether this widget can currently receive focus.
  bool get canFocus;

  /// The [FocusNode] representing this widget in the active [FocusScopeNode].
  FocusNode get focusNode;

  /// Optional explicit traversal order within the enclosing [FocusScopeNode].
  int? get focusOrder;

  /// Painted bounding rectangle from the last frame, in terminal coordinates.
  Rect get focusRect;

  /// Whether this widget currently has keyboard focus.
  bool get hasFocus;

  /// Key bindings handled by this widget when focused.
  List<KeyBinding> get keyBindings;

  /// Handles [event] when this widget is focused.
  KeyResult handleKey(KeyEvent event);

  /// Default activation behavior (typically triggered by Enter or Space).
  void onActivate();

  /// Called when [hasFocus] changes.
  void onFocusChanged(bool focused);

  /// Requests keyboard focus for this widget.
  void requestFocus();
}

/// Base class for all interactive stateful widgets.
abstract class const InteractiveStatefulWidget({
  /// Whether this widget should request focus when its scope becomes active.
  final bool autofocus = false,

  /// Whether this widget is enabled and focusable.
  final bool enabled = true,

  /// Optional external [FocusNode] to control focus programmatically.
  final FocusNode? focusNode,

  /// Optional explicit traversal order within the enclosing [FocusScope].
  final int? focusOrder,

  super.key,
}) extends StatefulWidget {}

/// Mixin providing the [InteractiveWidget] implementation for [State] classes
/// of [InteractiveStatefulWidget]s.
mixin InteractiveProvider<T extends InteractiveStatefulWidget> on State<T>
    implements InteractiveWidget {
  /// Optional hook registered by an ancestor `ScrollView` to scroll [rect] into view.
  static void Function(Element target, Rect rect)? onEnsureVisible;

  var _ancestorVisible = true;
  FocusNode? _ownedNode;
  FocusScopeNode? _registeredScope;
  var _wasFocused = false;

  @override
  bool get canFocus => mounted && widget.enabled && _ancestorVisible;

  @override
  FocusNode get focusNode => widget.focusNode ?? _ownedNode!;

  @override
  int? get focusOrder => widget.focusOrder;

  @override
  Rect get focusRect {
    if (!mounted) {
      return Rect.zero;
    }
    final elem = context as Element;
    return Rect.fromLTWH(
      height: elem.size.height,
      left: elem.column,
      top: elem.line,
      width: elem.size.width,
    );
  }

  @override
  bool get hasFocus => focusNode.hasFocus;

  @override
  List<KeyBinding> get keyBindings => const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ancestorVisible = Visibility.isVisible(context);
    _attachToScope();
  }

  @override
  void didUpdateWidget(covariant T oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusNode != oldWidget.focusNode) {
      _detachNode();
      _initNode();
      _attachToScope();
    } else {
      _syncMetadata();
    }
  }

  @override
  void dispose() {
    _detachNode();
    super.dispose();
  }

  @override
  KeyResult handleKey(KeyEvent event) {
    if (!event.ctrl &&
        !event.alt &&
        (event.key == LogicalKey.enter || event.key == LogicalKey.space)) {
      onActivate();
      return KeyResult.handled;
    }
    return KeyResult.ignored;
  }

  @override
  void initState() {
    super.initState();
    _initNode();
  }

  @override
  void onActivate() {}

  @override
  void onFocusChanged(bool focused) {}

  @override
  void requestFocus() {
    _syncMetadata();
    focusNode.requestFocus();
  }

  /// Updates [focusNode] layout metadata after layout/paint (called by framework).
  @internal
  void syncFocusRect() {
    if (!mounted) {
      return;
    }
    _syncMetadata();
  }

  void _attachToScope() {
    final scope = FocusScope.maybeOf(context);
    if (_registeredScope != scope) {
      _registeredScope?.unregister(focusNode);
      _registeredScope = scope;
      if (scope != null && canFocus) {
        scope.register(focusNode);
      }
    } else if (scope != null) {
      if (canFocus) {
        scope.register(focusNode);
      } else {
        scope.unregister(focusNode);
      }
    }
    _syncMetadata();
    if (widget.autofocus &&
        canFocus &&
        scope != null &&
        scope.focusedNode == null) {
      scope.setFocus(focusNode);
    }
  }

  void _detachNode() {
    final node = widget.focusNode ?? _ownedNode;
    node?.removeListener(_handleFocusChange);
    node?.attachInteractive(null);
    _registeredScope?.unregister(node!);
    _registeredScope = null;
    _ownedNode?.dispose();
    _ownedNode = null;
  }

  void _handleFocusChange() {
    final nowFocused = focusNode.hasFocus;
    if (nowFocused != _wasFocused) {
      _wasFocused = nowFocused;
      onFocusChanged(nowFocused);
      if (nowFocused && mounted) {
        onEnsureVisible?.call(context as Element, focusRect);
      }
      if (mounted) {
        setState(() {});
      }
    }
  }

  void _initNode() {
    if (widget.focusNode == null) {
      _ownedNode = FocusNode(debugLabel: widget.runtimeType.toString());
    }
    final node = focusNode;
    node.attachInteractive(this);
    node.onKey = handleKey;
    node.addListener(_handleFocusChange);
    _wasFocused = node.hasFocus;
  }

  void _syncMetadata() {
    focusNode.updateMetadata(
      canFocus: canFocus,
      focusOrder: focusOrder,
      focusRect: focusRect,
    );
    final scope = _registeredScope;
    if (scope != null) {
      if (canFocus) {
        scope.register(focusNode);
      } else {
        scope.unregister(focusNode);
      }
    }
  }
}
