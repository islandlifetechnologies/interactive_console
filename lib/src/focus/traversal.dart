import '../framework/element.dart';
import '../input/key_event.dart';
import '../input/logical_key.dart';
import 'focus_node.dart';
import 'focus_scope.dart';
import 'interactive.dart';

/// Cardinal direction for directional focus traversal.
enum TraversalDirection {
  /// Move focus upward.
  up,

  /// Move focus downward.
  down,

  /// Move focus leftward.
  left,

  /// Move focus rightward.
  right,
}

/// Moves focus to the first eligible widget in [scope] (preferring
/// `autofocus` widgets) when [scope.focusedNode] is `null`.
void ensureInitialFocus(FocusScopeNode scope) {
  if (scope.focusedNode != null && scope.focusedNode!.canFocus) {
    return;
  }
  final ordered = orderedInteractiveNodes(scope);
  if (ordered.isEmpty) {
    return;
  }
  for (final iw in ordered) {
    if (iw is InteractiveProvider && iw.widget.autofocus) {
      scope.setFocus(iw.focusNode);
      return;
    }
  }
  scope.setFocus(ordered.first.focusNode);
}

/// Reassigns focus when the currently focused node unmounts or becomes disabled.
void handleFocusedNodeLost(FocusScopeNode scope) {
  final ordered = orderedInteractiveNodes(scope);
  if (ordered.isNotEmpty) {
    scope.setFocus(ordered.first.focusNode);
  }
}

/// Handles Tab, Shift+Tab, and directional arrow fallthrough on [scope].
KeyResult handleFocusTraversal(FocusScopeNode scope, KeyEvent event) {
  if (event.ctrl || event.alt) {
    return KeyResult.ignored;
  }
  if (event.key == LogicalKey.tab) {
    final moved = event.shift ? moveFocusPrevious(scope) : moveFocusNext(scope);
    return moved ? KeyResult.handled : KeyResult.ignored;
  }
  if (event.shift) {
    return KeyResult.ignored;
  }
  final moved = switch (event.key) {
    LogicalKey.arrowUp => moveFocusDirection(scope, TraversalDirection.up),
    LogicalKey.arrowDown => moveFocusDirection(scope, TraversalDirection.down),
    LogicalKey.arrowLeft => moveFocusDirection(scope, TraversalDirection.left),
    LogicalKey.arrowRight => moveFocusDirection(
      scope,
      TraversalDirection.right,
    ),
    _ => false,
  };
  return moved ? KeyResult.handled : KeyResult.ignored;
}

/// Moves focus to the nearest [InteractiveWidget] in [direction], if any.
bool moveFocusDirection(FocusScopeNode scope, TraversalDirection direction) {
  final ordered = orderedInteractiveNodes(scope);
  if (ordered.length <= 1) {
    return false;
  }
  final currentNode = scope.focusedNode;
  if (currentNode == null) {
    scope.setFocus(ordered.first.focusNode);
    return true;
  }
  final currentRect = currentNode.focusRect;
  final cx = currentRect.left + currentRect.width / 2.0;
  final cy = currentRect.top + currentRect.height / 2.0;

  InteractiveWidget? best;
  var bestScore = double.infinity;

  for (final candidate in ordered) {
    if (candidate.focusNode == currentNode) {
      continue;
    }
    final r = candidate.focusRect;
    final tx = r.left + r.width / 2.0;
    final ty = r.top + r.height / 2.0;
    final dx = tx - cx;
    final dy = ty - cy;

    final inDirection = switch (direction) {
      TraversalDirection.up => dy < -0.5,
      TraversalDirection.down => dy > 0.5,
      TraversalDirection.left => dx < -0.5,
      TraversalDirection.right => dx > 0.5,
    };
    if (!inDirection) {
      continue;
    }

    final primary =
        (direction == TraversalDirection.up ||
            direction == TraversalDirection.down)
        ? dy.abs()
        : dx.abs();
    final secondary =
        (direction == TraversalDirection.up ||
            direction == TraversalDirection.down)
        ? dx.abs()
        : dy.abs();
    final score = primary + secondary * 2.0;
    if (score < bestScore) {
      bestScore = score;
      best = candidate;
    }
  }

  if (best != null) {
    scope.setFocus(best.focusNode);
    return true;
  }
  return false;
}

/// Moves focus to the next [InteractiveWidget] in traversal order (wrapping).
bool moveFocusNext(FocusScopeNode scope) {
  final ordered = orderedInteractiveNodes(scope);
  if (ordered.isEmpty) {
    return false;
  }
  final current = scope.focusedNode;
  if (current == null) {
    scope.setFocus(ordered.first.focusNode);
    return true;
  }
  final idx = ordered.indexWhere((w) => w.focusNode == current);
  final nextIdx = idx == -1 ? 0 : (idx + 1) % ordered.length;
  scope.setFocus(ordered[nextIdx].focusNode);
  return true;
}

/// Moves focus to the previous [InteractiveWidget] in traversal order (wrapping).
bool moveFocusPrevious(FocusScopeNode scope) {
  final ordered = orderedInteractiveNodes(scope);
  if (ordered.isEmpty) {
    return false;
  }
  final current = scope.focusedNode;
  if (current == null) {
    scope.setFocus(ordered.last.focusNode);
    return true;
  }
  final idx = ordered.indexWhere((w) => w.focusNode == current);
  final prevIdx = idx == -1
      ? ordered.length - 1
      : (idx - 1 + ordered.length) % ordered.length;
  scope.setFocus(ordered[prevIdx].focusNode);
  return true;
}

/// Returns all focusable [InteractiveWidget]s in [scope] sorted by
/// [InteractiveWidget.focusOrder] (non-null first) and then reading order
/// (top-to-bottom, left-to-right).
List<InteractiveWidget> orderedInteractiveNodes(FocusScopeNode scope) {
  final list = <InteractiveWidget>[];
  for (final node in scope.nodes) {
    if (!node.canFocus) {
      continue;
    }
    final target = node.interactive;
    assert(
      target is InteractiveWidget,
      'Focusable node $node must be backed by an InteractiveWidget.',
    );
    if (target is InteractiveWidget && target.canFocus) {
      list.add(target);
    }
  }
  list.sort((a, b) {
    final ao = a.focusOrder;
    final bo = b.focusOrder;
    if (ao != null && bo != null) {
      final cmp = ao.compareTo(bo);
      if (cmp != 0) {
        return cmp;
      }
    } else if (ao != null) {
      return -1;
    } else if (bo != null) {
      return 1;
    }
    final ra = a.focusRect;
    final rb = b.focusRect;
    final rowCmp = ra.top.compareTo(rb.top);
    if (rowCmp != 0) {
      return rowCmp;
    }
    return ra.left.compareTo(rb.left);
  });
  return list;
}

/// Syncs `focusRect` on every [InteractiveProvider] in the mounted tree under [root].
void syncFocusRects(Element root) {
  void walk(Element element) {
    if (element is StatefulElement && element.state is InteractiveProvider) {
      // ignore: invalid_use_of_internal_member
      (element.state as InteractiveProvider).syncFocusRect();
    }
    element.visitChildren(walk);
  }

  walk(root);
}
