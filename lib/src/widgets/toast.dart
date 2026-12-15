import 'dart:async';
import 'dart:collection';

import '../foundation/geometry.dart';
import '../framework/build_context.dart';
import '../framework/widget.dart';
import '../navigation/overlay.dart';
import '../rendering/border_style.dart';
import '../theme/theme.dart';
import 'basic.dart';
import 'border.dart';
import 'flex.dart';
import 'status_text.dart';
import 'text.dart';

/// Vertical placement for a [Toast] banner inside an [Overlay].
enum ToastPosition {
  /// Anchored at the top center of the overlay.
  top,

  /// Anchored at the bottom center of the overlay.
  bottom,
}

/// Handle returned by [showToast] to allow early dismissal.
class ToastHandle._(final VoidCallback _onDismiss) {
  var _dismissed = false;

  /// Whether this toast is still active or queued.
  bool get isActive => !_dismissed;

  /// Dismisses the toast early (or cancels it if still queued).
  void dismiss() {
    if (_dismissed) {
      return;
    }
    _dismissed = true;
    _onDismiss();
  }
}

/// A non-focusable transient notification banner rendered in an [Overlay].
class const Toast(
  /// The notification message to display.
  final String message, {
  super.key,

  /// Semantic severity level controlling accent color and icon.
  final StatusLevel level = StatusLevel.info,

  /// Vertical position within the enclosing [Overlay].
  final ToastPosition position = ToastPosition.bottom,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final prefix = switch (level) {
      StatusLevel.neutral => '•',
      StatusLevel.info => 'ℹ',
      StatusLevel.success => '✓',
      StatusLevel.warning => '⚠',
      StatusLevel.error => '✗',
    };
    final accent = switch (level) {
      StatusLevel.neutral => theme.text,
      StatusLevel.info => theme.accent,
      StatusLevel.success => theme.success,
      StatusLevel.warning => theme.warning,
      StatusLevel.error => theme.error,
    };

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(prefix, style: accent.copyWith(bold: true)),
        const SizedBox(width: 1),
        Text(message, style: theme.text),
      ],
    );

    final bg = theme.header.background;
    final padded = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: content,
    );
    final box = Border(
      borderStyle: BorderStyle.rounded,
      color: accent.foreground,
      child: bg != null ? ColoredBox(color: bg, child: padded) : padded,
    );

    return Align(
      alignment: position == ToastPosition.top
          ? Alignment.topCenter
          : Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 1),
        child: box,
      ),
    );
  }
}

/// Displays a transient non-focusable [Toast] in the nearest [Overlay].
///
/// Multiple calls on the same [Overlay] are queued and displayed sequentially.
ToastHandle showToast(
  BuildContext context,
  String message, {
  Duration duration = const Duration(seconds: 3),
  StatusLevel level = StatusLevel.info,
  ToastPosition position = ToastPosition.bottom,
}) {
  final overlay = Overlay.of(context);
  var queue = _queues[overlay];
  if (queue == null) {
    queue = _ToastQueue(overlay);
    _queues[overlay] = queue;
  }
  return queue.enqueue(
    _ToastRequest(
      duration: duration,
      level: level,
      message: message,
      position: position,
    ),
  );
}

final _queues = Expando<_ToastQueue>();

class _ToastQueue(final OverlayState overlay) {
  final _pending = Queue<_ToastEntry>();
  _ToastEntry? _active;
  Timer? _timer;

  ToastHandle enqueue(_ToastRequest request) {
    late final _ToastEntry entry;
    final handle = ToastHandle._(() {
      if (_active == entry) {
        _advance();
      } else {
        _pending.remove(entry);
      }
    });
    entry = _ToastEntry(handle: handle, request: request);
    _pending.add(entry);
    if (_active == null) {
      _showNext();
    }
    return handle;
  }

  void _advance() {
    _timer?.cancel();
    _timer = null;
    final current = _active;
    _active = null;
    if (current != null) {
      current.handle._dismissed = true;
      current.overlayEntry?.remove();
    }
    _showNext();
  }

  void _showNext() {
    if (_pending.isEmpty || !overlay.mounted) {
      _active = null;
      _timer?.cancel();
      _timer = null;
      return;
    }

    final next = _pending.removeFirst();
    final overlayEntry = OverlayEntry(
      builder: (_) => Toast(
        next.request.message,
        level: next.request.level,
        position: next.request.position,
      ),
    );
    next.overlayEntry = overlayEntry;
    _active = next;
    overlay.insert(overlayEntry);
    _timer = Timer(next.request.duration, _advance);
  }
}

class _ToastEntry({
  required final ToastHandle handle,
  required final _ToastRequest request,
}) {
  OverlayEntry? overlayEntry;
}

class const _ToastRequest({
  required final Duration duration,
  required final StatusLevel level,
  required final String message,
  required final ToastPosition position,
});
