import 'dart:async';

import 'package:meta/meta.dart';
// ignore: depend_on_referenced_packages
import 'package:test/test.dart';

import '../focus/interactive.dart';
import '../focus/traversal.dart';
import '../foundation/geometry.dart';
import '../foundation/key.dart';
import '../framework/binding.dart';
import '../framework/element.dart';
import '../framework/widget.dart';
import '../input/hotkey.dart';
import '../input/key_event.dart';
import '../input/logical_key.dart';
import '../rendering/cell.dart';
import '../terminal/capabilities.dart';
import '../terminal/fake_terminal.dart';

/// Base class for locating [Element]s in a widget tree during tests.
abstract class const Finder() {
  /// Returns all matching [Element]s under [root].
  List<Element> evaluate(Element root);
}

/// Common [Finder] factories, similar to Flutter's `find`.
const find = _Finders._();

/// Helper class backing [find].
class const _Finders._() {
  /// Finds elements whose [Widget] has [key].
  Finder byKey(Key key) => _KeyFinder(key);

  /// Finds elements whose [Widget] is of type [T].
  Finder byType<T extends Widget>() => _TypeFinder<T>();

  /// Finds elements whose rendered text or widget description contains [text].
  Finder text(String text) => _TextFinder(text);
}

/// Runs a widget test with a [WidgetTester] backed by a [FakeTerminal].
@isTest
void testWidgets(
  String description,
  Future<void> Function(WidgetTester tester) callback, {
  TerminalCapabilities capabilities = TerminalCapabilities.full,
  Map<Hotkey, HotkeyCallback?> globalHotkeys = const {},
  Size size = const Size(80, 24),
}) {
  test(description, () async {
    final tester = WidgetTester(
      capabilities: capabilities,
      globalHotkeys: globalHotkeys,
      size: size,
    );
    try {
      await callback(tester);
    } finally {
      tester.dispose();
    }
  });
}

/// Test harness for pumping widgets, sending input, resizing, and inspecting
/// rendered terminal cells and lines.
class WidgetTester({
  TerminalCapabilities capabilities = TerminalCapabilities.full,
  final Map<Hotkey, HotkeyCallback?> _globalHotkeys = const {},
  Size size = const Size(80, 24),
}) {
  this : terminal = FakeTerminal(capabilities: capabilities, size: size);

  /// The underlying [FakeTerminal].
  final FakeTerminal terminal;

  ConsoleBinding? _binding;

  /// The active [ConsoleBinding], if [pumpWidget] has been called.
  ConsoleBinding get binding {
    final b = _binding;
    if (b == null) {
      throw StateError('Call pumpWidget() before accessing binding.');
    }
    return b;
  }

  /// The currently focused [InteractiveWidget] in the active scope, if any.
  InteractiveWidget? get focused {
    final target = binding.focusManager.activeScope?.focusedNode?.interactive;
    return target is InteractiveWidget ? target : null;
  }

  /// All enabled [InteractiveWidget]s in traversal order in the active scope.
  List<InteractiveWidget> get interactiveWidgets {
    final scope = binding.focusManager.activeScope;
    if (scope == null) {
      return const [];
    }
    return orderedInteractiveNodes(scope);
  }

  /// Plain-text lines currently rendered on the virtual terminal.
  List<String> get lines => terminal.lines;

  /// The mounted root [Element], or `null` if [pumpWidget] has not been called.
  Element? get rootElement => _binding?.rootElement;

  /// Returns the [Cell] at `([x], [y])` on the virtual terminal.
  Cell cellAt({required int x, required int y}) => terminal.cellAt(x: x, y: y);

  /// Releases the binding and terminal resources.
  void dispose() {
    _binding?.dispose();
    _binding = null;
    terminal.dispose();
  }

  /// Evaluates [finder] against the current widget tree.
  List<Element> findElements(Finder finder) {
    final root = rootElement;
    if (root == null) {
      return const [];
    }
    return finder.evaluate(root);
  }

  /// Returns whether any rendered line on the virtual terminal contains [text].
  bool hasText(String text) => lines.any((line) => line.contains(text));

  /// Advances microtasks (and optional [duration]) and flushes pending frames.
  Future<void> pump([Duration? duration]) async {
    if (duration != null && duration > Duration.zero) {
      await Future<void>.delayed(duration);
    }
    await pumpEventQueue();
    _binding?.drawFrame();
  }

  /// Mounts [widget] (optionally resizing the terminal to [size]) and renders
  /// the initial frame.
  Future<void> pumpWidget(Widget widget, {Size? size}) async {
    if (size != null && size != terminal.size) {
      terminal.resize(size);
    }
    _binding?.dispose();
    final b = ConsoleBinding(globalHotkeys: _globalHotkeys, terminal: terminal);
    _binding = b;
    terminal.enterRawMode();
    b.attachRootWidget(widget);
    await pumpEventQueue();
  }

  /// Simulates resizing the terminal to [newSize] and pumps a frame.
  Future<void> resize(Size newSize) async {
    terminal.resize(newSize);
    await pump();
  }

  /// Dispatches a [KeyEvent] to the binding and pumps a frame.
  Future<void> sendKey(
    LogicalKey key, {
    bool alt = false,
    String? character,
    bool ctrl = false,
    bool shift = false,
  }) async {
    binding.dispatchEvent(
      KeyEvent(
        alt: alt,
        character: character,
        ctrl: ctrl,
        key: key,
        shift: shift,
      ),
    );
    await pump();
  }

  /// Sends a UTF-8 [text] string into the terminal input stream and pumps.
  Future<void> sendText(String text) async {
    terminal.sendString(text);
    await pump();
  }

  /// Sends a Shift+Tab key event and pumps a frame.
  Future<void> shiftTab() => sendKey(LogicalKey.tab, shift: true);

  /// Finds the first [State] of type [T] in the widget tree, or `null`.
  T? state<T extends State<StatefulWidget>>() {
    final root = rootElement;
    if (root == null) {
      return null;
    }
    T? found;
    void walk(Element e) {
      if (found != null) {
        return;
      }
      if (e is StatefulElement && e.state is T) {
        found = e.state as T;
        return;
      }
      e.visitChildren(walk);
    }

    walk(root);
    return found;
  }

  /// Sends a Tab key event and pumps a frame.
  Future<void> tab() => sendKey(LogicalKey.tab);
}

class const _KeyFinder(final Key _target) extends Finder {
  @override
  List<Element> evaluate(Element root) {
    final matches = <Element>[];
    void walk(Element e) {
      if (e.widget.key == _target) {
        matches.add(e);
      }
      e.visitChildren(walk);
    }

    walk(root);
    return matches;
  }
}

class const _TextFinder(final String _text) extends Finder {
  @override
  List<Element> evaluate(Element root) {
    final matches = <Element>[];
    void walk(Element e) {
      if (e.widget.toString().contains(_text)) {
        matches.add(e);
      }
      e.visitChildren(walk);
    }

    walk(root);
    return matches;
  }
}

class const _TypeFinder<T extends Widget>() extends Finder {
  @override
  List<Element> evaluate(Element root) {
    final matches = <Element>[];
    void walk(Element e) {
      if (e.widget is T) {
        matches.add(e);
      }
      e.visitChildren(walk);
    }

    walk(root);
    return matches;
  }
}
