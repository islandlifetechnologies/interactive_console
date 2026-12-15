import 'dart:async';

import 'package:meta/meta.dart';

import '../foundation/notifier.dart';
import '../framework/build_context.dart';
import '../framework/widget.dart';

/// The state of connection to an asynchronous computation.
enum ConnectionState {
  /// Not currently connected to any asynchronous computation.
  none,

  /// Connected to an asynchronous computation and awaiting interaction.
  waiting,

  /// Connected to an active asynchronous computation (e.g. a [Stream]).
  active,

  /// Connected to a terminated asynchronous computation.
  done,
}

/// Immutable representation of the most recent interaction with an asynchronous
/// computation.
@immutable
class const AsyncSnapshot<T>._({
  /// Current [ConnectionState].
  required final ConnectionState connectionState,

  /// The latest data received, if any.
  final T? data,

  /// The latest error object received, if any.
  final Object? error,

  /// The stack trace associated with [error], if any.
  final StackTrace? stackTrace,
}) {
  /// Creates an [AsyncSnapshot] in [ConnectionState.none] with no data or error.
  const AsyncSnapshot.nothing() : this._(connectionState: ConnectionState.none);

  /// Creates an [AsyncSnapshot] in [ConnectionState.waiting] with no data or error.
  const AsyncSnapshot.waiting()
    : this._(connectionState: ConnectionState.waiting);

  /// Creates an [AsyncSnapshot] with [data] and [state].
  const AsyncSnapshot.withData(ConnectionState state, T data)
    : this._(connectionState: state, data: data);

  /// Creates an [AsyncSnapshot] with [error] and [state].
  const AsyncSnapshot.withError(
    ConnectionState state,
    Object error, {
    StackTrace? stackTrace,
  }) : this._(connectionState: state, error: error, stackTrace: stackTrace);

  /// Whether [data] is non-null.
  bool get hasData => data != null;

  /// Whether [error] is non-null.
  bool get hasError => error != null;

  @override
  int get hashCode => Object.hash(connectionState, data, error, stackTrace);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AsyncSnapshot<T> &&
          connectionState == other.connectionState &&
          data == other.data &&
          error == other.error &&
          stackTrace == other.stackTrace;

  /// Returns a copy with [connectionState] replaced by [state].
  AsyncSnapshot<T> inState(ConnectionState state) => AsyncSnapshot<T>._(
    connectionState: state,
    data: data,
    error: error,
    stackTrace: stackTrace,
  );
}

/// Rebuilds its child whenever [valueListenable] notifies of a value change.
class const ValueListenableBuilder<T>({
  super.key,

  /// The listenable whose value triggers rebuilds.
  required final ValueListenable<T> valueListenable,

  /// Builds the widget for the current [value].
  required final Widget Function(BuildContext context, T value, Widget? child)
  builder,

  /// Optional static child passed to [builder] for optimization.
  final Widget? child,
}) extends StatefulWidget {
  @override
  State createState() => _ValueListenableBuilderState<T>();
}

/// Rebuilds its child based on the latest snapshot of interaction with a [Stream].
class const StreamBuilder<T>({
  /// Optional initial data used before the stream emits its first event.
  final T? initialData,

  super.key,

  /// The stream to subscribe to.
  final Stream<T>? stream,

  /// Builds the widget for the current [snapshot].
  required final Widget Function(
    BuildContext context,
    AsyncSnapshot<T> snapshot,
  )
  builder,
}) extends StatefulWidget {
  @override
  State createState() => _StreamBuilderState<T>();
}

/// Rebuilds its child based on the latest snapshot of interaction with a [Future].
class const FutureBuilder<T>({
  /// The future to await.
  final Future<T>? future,

  /// Optional initial data used while the future is incomplete.
  final T? initialData,

  super.key,

  /// Builds the widget for the current [snapshot].
  required final Widget Function(
    BuildContext context,
    AsyncSnapshot<T> snapshot,
  )
  builder,
}) extends StatefulWidget {
  @override
  State createState() => _FutureBuilderState<T>();
}

class _ValueListenableBuilderState<T>()
    extends State<ValueListenableBuilder<T>> {
  late T _value;

  @override
  void initState() {
    super.initState();
    _value = widget.valueListenable.value;
    widget.valueListenable.addListener(_valueChanged);
  }

  @override
  void didUpdateWidget(ValueListenableBuilder<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.valueListenable != widget.valueListenable) {
      oldWidget.valueListenable.removeListener(_valueChanged);
      _value = widget.valueListenable.value;
      widget.valueListenable.addListener(_valueChanged);
    }
  }

  @override
  void dispose() {
    widget.valueListenable.removeListener(_valueChanged);
    super.dispose();
  }

  void _valueChanged() {
    if (mounted) {
      setState(() => _value = widget.valueListenable.value);
    }
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _value, widget.child);
}

class _StreamBuilderState<T>() extends State<StreamBuilder<T>> {
  late AsyncSnapshot<T> _snapshot;
  StreamSubscription<T>? _subscription;

  @override
  void initState() {
    super.initState();
    _snapshot = widget.initialData is T
        ? AsyncSnapshot<T>.withData(
            ConnectionState.none,
            widget.initialData as T,
          )
        : AsyncSnapshot<T>.nothing();
    _subscribe();
  }

  @override
  void didUpdateWidget(StreamBuilder<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stream != widget.stream) {
      _unsubscribe();
      _subscribe();
    }
  }

  @override
  void dispose() {
    _unsubscribe();
    super.dispose();
  }

  void _subscribe() {
    final stream = widget.stream;
    if (stream == null) {
      return;
    }
    _snapshot = _snapshot.inState(ConnectionState.waiting);
    _subscription = stream.listen(
      (data) {
        if (mounted) {
          setState(
            () => _snapshot = AsyncSnapshot<T>.withData(
              ConnectionState.active,
              data,
            ),
          );
        }
      },
      onDone: () {
        if (mounted) {
          setState(() => _snapshot = _snapshot.inState(ConnectionState.done));
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (mounted) {
          setState(
            () => _snapshot = AsyncSnapshot<T>.withError(
              ConnectionState.active,
              error,
              stackTrace: stackTrace,
            ),
          );
        }
      },
    );
  }

  void _unsubscribe() {
    _subscription?.cancel();
    _subscription = null;
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _snapshot);
}

class _FutureBuilderState<T>() extends State<FutureBuilder<T>> {
  Object? _activeIdentity;
  late AsyncSnapshot<T> _snapshot;

  @override
  void initState() {
    super.initState();
    _snapshot = widget.initialData is T
        ? AsyncSnapshot<T>.withData(
            ConnectionState.none,
            widget.initialData as T,
          )
        : AsyncSnapshot<T>.nothing();
    _subscribe();
  }

  @override
  void didUpdateWidget(FutureBuilder<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.future != widget.future) {
      _activeIdentity = null;
      _subscribe();
    }
  }

  @override
  void dispose() {
    _activeIdentity = null;
    super.dispose();
  }

  void _subscribe() {
    final future = widget.future;
    if (future == null) {
      return;
    }
    final identity = Object();
    _activeIdentity = identity;
    _snapshot = _snapshot.inState(ConnectionState.waiting);
    future.then<void>(
      (data) {
        if (mounted && identical(_activeIdentity, identity)) {
          setState(
            () => _snapshot = AsyncSnapshot<T>.withData(
              ConnectionState.done,
              data,
            ),
          );
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (mounted && identical(_activeIdentity, identity)) {
          setState(
            () => _snapshot = AsyncSnapshot<T>.withError(
              ConnectionState.done,
              error,
              stackTrace: stackTrace,
            ),
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _snapshot);
}
