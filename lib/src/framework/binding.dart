import 'dart:async';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:meta/meta.dart';

import '../focus/focus_scope.dart';
import '../focus/traversal.dart';
import '../foundation/geometry.dart';
import '../input/hotkey.dart';
import '../input/key_event.dart';
import '../input/key_parser.dart';
import '../input/logical_key.dart';
import '../navigation/overlay.dart';
import '../rendering/canvas.dart';
import '../rendering/frame_renderer.dart';
import '../terminal/io_terminal.dart';
import '../terminal/terminal.dart';
import '../theme/console_theme_data.dart';
import '../theme/theme.dart';
import 'build_context.dart';
import 'build_owner.dart';
import 'element.dart';
import 'inherited_widget.dart';
import 'render_widget.dart';
import 'widget.dart';

/// Signature for top-level input event handlers attached to [ConsoleBinding].
typedef InputEventHandler = bool Function(ConsoleInputEvent event);

/// Controller exposed to widgets via [ConsoleApp.of].
abstract interface class const ConsoleAppController() {
  /// Application-wide fallback hotkeys.
  List<Hotkey> get globalHotkeys;

  /// Exits the running [runConsoleApp] loop and restores the terminal.
  void exit();

  /// Schedules a frame render.
  void scheduleFrame();
}

/// Provides [ConsoleAppController] to descendant widgets.
class const ConsoleApp({
  /// The application controller.
  required final ConsoleAppController controller,

  super.key,

  required super.child,
}) extends InheritedWidget {
  /// Returns the [ConsoleAppController] from the nearest [ConsoleApp] ancestor,
  /// or `null` if none exists.
  static ConsoleAppController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ConsoleApp>()?.controller;

  /// Returns the [ConsoleAppController] from the nearest [ConsoleApp] ancestor.
  static ConsoleAppController of(BuildContext context) {
    final controller = maybeOf(context);
    if (controller == null) {
      throw StateError('No ConsoleApp found in context.');
    }
    return controller;
  }

  @override
  bool updateShouldNotify(ConsoleApp oldWidget) =>
      controller != oldWidget.controller;
}

/// Coordinates the widget tree, frame scheduling, input parsing, and rendering
/// against a [Terminal].
class ConsoleBinding({
  /// Whether `Ctrl+C` exits the app when not consumed by a widget or hotkey.
  final bool exitOnCtrlC = true,

  /// Application-wide fallback hotkeys.
  final Map<Hotkey, HotkeyCallback?> globalHotkeys = const {},

  /// Optional input event interceptor (used by focus/navigation layers).
  var InputEventHandler? onInputEvent,

  /// The target terminal.
  required final Terminal terminal,

  /// Initial theme for the app (defaults to [ConsoleThemeData.auto]).
  final ConsoleThemeData? theme,
}) {
  this
    : _buildOwner = BuildOwner(),
      _focusManager = FocusManager(),
      _keyParser = KeyParser(),
      _renderer = FrameRenderer(
        colorDepth: terminal.capabilities.colorDepth,
        noColor: terminal.capabilities.noColor,
      ) {
    _buildOwner.onBuildScheduled = scheduleFrame;
    _focusManager.onTraversal = handleFocusTraversal;
    _rootFocusScope = FocusScopeNode(
      debugLabel: 'root',
      onFocusedNodeLost: handleFocusedNodeLost,
    );
    _focusManager.pushScope(_rootFocusScope);
  }

  static const _frameInterval = Duration(milliseconds: 16);

  final BuildOwner _buildOwner;
  final _exitCompleter = Completer<void>();
  final FocusManager _focusManager;
  final KeyParser _keyParser;
  final FrameRenderer _renderer;
  late final FocusScopeNode _rootFocusScope;

  var _disposed = false;
  var _forceFullRepaint = true;
  var _frameScheduled = false;
  Widget? _homeWidget;
  StreamSubscription<ConsoleInputEvent>? _keySub;
  DateTime? _lastFrameTime;
  CellBuffer? _previousFrame;
  StreamSubscription<Size>? _resizeSub;
  Element? _rootElement;
  StreamSubscription<List<int>>? _stdinSub;
  Timer? _throttleTimer;

  /// Completes when [exit] is called.
  Future<void> get done => _exitCompleter.future;

  /// The [FocusManager] coordinating focus scopes and key dispatch.
  FocusManager get focusManager => _focusManager;

  /// Whether [exit] has been requested.
  bool get isExiting => _exitCompleter.isCompleted;

  /// The mounted root [Element], if any.
  Element? get rootElement => _rootElement;

  /// Attaches [home] as the root widget, mounts the tree, and draws the first
  /// frame.
  void attachRootWidget(Widget home) {
    _homeWidget = home;
    final wrapped = _wrapRoot(home);
    final root = wrapped.createElement();
    root.assignOwner(
      _buildOwner,
      capabilities: terminal.capabilities,
      terminalSize: terminal.size,
    );
    _rootElement = root;
    root.mount(null, null);
    _startInputAndResize();
    drawFrame();
  }

  /// Dispatches a [ConsoleInputEvent] directly (for testing).
  @internal
  void dispatchEvent(ConsoleInputEvent event) => _handleInputEvent(event);

  /// Releases subscriptions, unmounts the tree, and disposes the [KeyParser].
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _throttleTimer?.cancel();
    _throttleTimer = null;
    _stdinSub?.cancel();
    _stdinSub = null;
    _keySub?.cancel();
    _keySub = null;
    _resizeSub?.cancel();
    _resizeSub = null;
    _rootElement?.unmount();
    _rootElement = null;
    _keyParser.dispose();
  }

  /// Rebuilds dirty elements, lays out, paints, and writes the diff to [terminal].
  void drawFrame() {
    if (_disposed || _rootElement == null) {
      return;
    }
    _frameScheduled = false;
    _throttleTimer?.cancel();
    _throttleTimer = null;
    _lastFrameTime = clock.now();

    final size = terminal.size;
    final root = _rootElement!;
    root.assignOwner(
      _buildOwner,
      capabilities: terminal.capabilities,
      terminalSize: size,
    );

    _buildOwner.buildScope();

    final layoutCtx = RenderLayoutContext(
      capabilities: terminal.capabilities,
      element: root is RenderElement
          ? root
          : RenderElement(_PlaceholderRenderWidget()),
      terminalSize: size,
    );
    root.performLayout(BoxConstraints.tight(size), layoutCtx);

    var nextBuffer = CellBuffer(height: size.height, width: size.width);
    root.performPaint(Canvas.fromBuffer(nextBuffer));

    syncFocusRects(root);
    final activeScope = _focusManager.activeScope;
    if (activeScope != null) {
      ensureInitialFocus(activeScope);
      if (_buildOwner.hasDirtyElements) {
        _buildOwner.buildScope();
        root.performLayout(BoxConstraints.tight(size), layoutCtx);
        nextBuffer = CellBuffer(height: size.height, width: size.width);
        root.performPaint(Canvas.fromBuffer(nextBuffer));
        syncFocusRects(root);
      }
    }

    final ansi = _renderer.render(
      full: _forceFullRepaint,
      next: nextBuffer,
      previous: _previousFrame,
    );
    _forceFullRepaint = false;
    _previousFrame = nextBuffer;

    if (ansi.isNotEmpty) {
      terminal.write(ansi);
    }
  }

  /// Requests the app loop to exit.
  void exit() {
    if (!_exitCompleter.isCompleted) {
      _exitCompleter.complete();
    }
  }

  /// Schedules a frame, coalescing microtasks and throttling to ~60 fps.
  void scheduleFrame() {
    if (_disposed || _frameScheduled) {
      return;
    }
    _frameScheduled = true;
    final now = clock.now();
    final last = _lastFrameTime;
    if (last != null) {
      final elapsed = now.difference(last);
      if (elapsed < _frameInterval) {
        final remaining = _frameInterval - elapsed;
        _throttleTimer = Timer(remaining, () {
          if (_frameScheduled && !_disposed) {
            drawFrame();
          }
        });
        return;
      }
    }
    scheduleMicrotask(() {
      if (_frameScheduled && !_disposed) {
        drawFrame();
      }
    });
  }

  void _handleInputEvent(ConsoleInputEvent event) {
    if (onInputEvent?.call(event) ?? false) {
      return;
    }
    if (event is KeyEvent) {
      if (_focusManager.dispatchKey(event)) {
        return;
      }
      for (final entry in globalHotkeys.entries) {
        if (entry.key.matches(event)) {
          entry.value?.call();
          return;
        }
      }
      if (exitOnCtrlC &&
          event.ctrl &&
          !event.alt &&
          !event.shift &&
          event.key == LogicalKey.character &&
          event.character == 'c') {
        exit();
      }
    }
  }

  void _startInputAndResize() {
    _stdinSub = terminal.input.listen(_keyParser.addBytes);
    _keySub = _keyParser.events.listen(_handleInputEvent);
    _resizeSub = terminal.onResize.listen((newSize) {
      _forceFullRepaint = true;
      if (_homeWidget != null && _rootElement != null) {
        _rootElement!.update(_wrapRoot(_homeWidget!));
      }
      drawFrame();
    });
  }

  Widget _wrapRoot(Widget home) {
    return ConsoleApp(
      controller: _BindingController(this),
      child: FocusManagerScope(
        manager: _focusManager,
        child: FocusScope(
          node: _rootFocusScope,
          child: MediaQuery(
            data: MediaQueryData(
              capabilities: terminal.capabilities,
              size: terminal.size,
            ),
            child: Theme(
              data: theme ?? ConsoleThemeData.auto(),
              child: Overlay(child: home),
            ),
          ),
        ),
      ),
    );
  }
}

/// Runs [home] as an interactive console application until exited.
///
/// Always restores [terminal] (including on uncaught errors or signals).
Future<void> runConsoleApp(
  Widget home, {
  bool exitOnCtrlC = true,
  Map<Hotkey, HotkeyCallback?> globalHotkeys = const {},
  bool? handleSignals,
  Terminal? terminal,
  ConsoleThemeData? theme,
}) async {
  final ownTerminal = terminal == null;
  final activeTerminal = terminal ?? IoTerminal();
  final installSignals = handleSignals ?? ownTerminal;
  final binding = ConsoleBinding(
    exitOnCtrlC: exitOnCtrlC,
    globalHotkeys: globalHotkeys,
    terminal: activeTerminal,
    theme: theme,
  );

  StreamSubscription<ProcessSignal>? sigIntSub;
  StreamSubscription<ProcessSignal>? sigTermSub;

  activeTerminal.enterRawMode();
  if (installSignals) {
    sigIntSub = ProcessSignal.sigint.watch().listen((_) => binding.exit());
    if (!Platform.isWindows) {
      sigTermSub = ProcessSignal.sigterm.watch().listen((_) => binding.exit());
    }
  }

  final done = Completer<void>();
  try {
    unawaited(
      runZonedGuarded(
        () async {
          try {
            binding.attachRootWidget(home);
            await binding.done;
            if (!done.isCompleted) {
              done.complete();
            }
          } catch (error, stack) {
            activeTerminal.restore();
            if (!done.isCompleted) {
              done.completeError(error, stack);
            }
          }
        },
        (error, stack) {
          activeTerminal.restore();
          if (!done.isCompleted) {
            done.completeError(error, stack);
          }
        },
      ),
    );
    await done.future;
  } finally {
    await sigIntSub?.cancel();
    await sigTermSub?.cancel();
    binding.dispose();
    activeTerminal.restore();
    if (ownTerminal) {
      activeTerminal.dispose();
    }
  }
}

class const _BindingController(final ConsoleBinding _binding)
    implements ConsoleAppController {
  @override
  List<Hotkey> get globalHotkeys => _binding.globalHotkeys.entries
      .where((e) => e.value != null)
      .map((e) => e.key)
      .toList();

  @override
  void exit() => _binding.exit();

  @override
  void scheduleFrame() => _binding.scheduleFrame();
}

class const _PlaceholderRenderWidget() extends RenderWidget {
  @override
  Size layout(BoxConstraints constraints, RenderLayoutContext context) =>
      constraints.smallest;

  @override
  void paint(PaintContext context) {}
}
