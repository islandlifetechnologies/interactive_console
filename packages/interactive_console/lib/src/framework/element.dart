// ignore_for_file: invalid_use_of_protected_member

import 'package:meta/meta.dart';

import '../foundation/geometry.dart';
import '../foundation/key.dart';
import '../rendering/canvas.dart';
import '../terminal/capabilities.dart';
import 'build_context.dart';
import 'build_owner.dart';
import 'inherited_widget.dart';
import 'render_widget.dart';
import 'widget.dart';

/// Mutable instantiation of a [Widget] at a particular location in the tree.
abstract class Element(var Widget _widget) implements BuildContext {
  /// Optional layout data attached by an ancestor [RenderWidget] (e.g. Flex, Stack).
  Object? parentData;

  var _capabilities = TerminalCapabilities.full;
  var _constraints = const BoxConstraints();
  Set<InheritedElement>? _dependencies;
  var _depth = 0;
  var _dirty = true;
  Map<Type, InheritedElement>? _inheritedWidgets;
  var _mounted = false;
  BuildOwner? _owner;
  var _paintOffset = Offset.zero;
  Element? _parent;
  var _size = Size.zero;
  Object? _slot;
  var _terminalSize = Size.zero;

  @override
  TerminalCapabilities get capabilities => _capabilities;

  @override
  int get column => _paintOffset.dx;

  @override
  BoxConstraints get constraints => _constraints;

  /// Tree depth (0 for the root element).
  int get depth => _depth;

  /// Whether this element needs to rebuild.
  bool get dirty => _dirty;

  @override
  int get height => _constraints.hasBoundedHeight
      ? _constraints.maxHeight
      : _terminalSize.height;

  @override
  int get line => _paintOffset.dy;

  @override
  bool get mounted => _mounted;

  /// The [BuildOwner] managing this element's rebuilds.
  BuildOwner? get owner => _owner;

  /// The parent element in the tree, or `null` for the root.
  Element? get parent => _parent;

  /// The resolved layout size from the most recent [performLayout].
  Size get size => _size;

  /// Slot identifier assigned by the parent element.
  Object? get slot => _slot;

  @override
  Size get terminalSize => _terminalSize;

  @override
  Widget get widget => _widget;

  @override
  int get width => _constraints.hasBoundedWidth
      ? _constraints.maxWidth
      : _terminalSize.width;

  /// Assigns the [BuildOwner] and root environment for the root element.
  void assignOwner(
    BuildOwner owner, {
    TerminalCapabilities? capabilities,
    Size? terminalSize,
  }) {
    _owner = owner;
    if (capabilities != null) {
      _capabilities = capabilities;
    }
    if (terminalSize != null) {
      _terminalSize = terminalSize;
    }
  }

  /// Clears the dirty flag (for subclasses implementing [performRebuild]).
  @protected
  void clearDirty() {
    _dirty = false;
  }

  /// Computes the intrinsic height of this element for the given [width].
  int computeIntrinsicHeight(int width, RenderLayoutContext context) => 0;

  /// Computes the maximum intrinsic width of this element for the given [height].
  int computeMaxIntrinsicWidth(int height, RenderLayoutContext context) => 0;

  /// Computes the minimum intrinsic width of this element for the given [height].
  int computeMinIntrinsicWidth(int height, RenderLayoutContext context) => 0;

  @override
  T? dependOnInheritedWidgetOfExactType<T extends Widget>() {
    final ancestor = _inheritedWidgets?[T];
    if (ancestor == null) {
      return null;
    }
    _dependencies ??= <InheritedElement>{};
    if (_dependencies!.add(ancestor)) {
      ancestor.addDependent(this);
    }
    return ancestor.widget as T;
  }

  /// Called when an [InheritedWidget] that this element depends on changes.
  @mustCallSuper
  void didChangeDependencies() {
    markNeedsBuild();
  }

  @override
  T? findAncestorStateOfType<T extends State<StatefulWidget>>() {
    var current = _parent;
    while (current != null) {
      if (current is StatefulElement && current.state is T) {
        return current.state as T;
      }
      current = current._parent;
    }
    return null;
  }

  @override
  T? findAncestorWidgetOfExactType<T extends Widget>() {
    var current = _parent;
    while (current != null) {
      if (current.widget is T) {
        return current.widget as T;
      }
      current = current._parent;
    }
    return null;
  }

  /// Creates and mounts a new child element for [newWidget] at [slot].
  @protected
  Element inflateWidget(Widget newWidget, Object? slot) {
    final child = newWidget.createElement();
    child.mount(this, slot);
    return child;
  }

  /// Marks this element dirty without scheduling a build (e.g. during update).
  @protected
  void markDirtyInternal() {
    _dirty = true;
  }

  @override
  void markNeedsBuild() {
    if (!_mounted || _dirty) {
      return;
    }
    _dirty = true;
    _owner?.scheduleBuildFor(this);
  }

  /// Attaches this element to [parent] at [slot].
  @mustCallSuper
  void mount(Element? parent, Object? slot) {
    _parent = parent;
    _slot = slot;
    _depth = parent == null ? 0 : parent._depth + 1;
    _owner = parent?._owner ?? _owner;
    if (parent != null) {
      _capabilities = parent._capabilities;
      _terminalSize = parent._terminalSize;
      _constraints = parent._constraints;
    }
    _updateInheritance();
    _mounted = true;
    final key = _widget.key;
    if (key is GlobalKey) {
      key.attachElement(this);
    }
  }

  /// Lays out this element under [constraints] and returns its resolved [Size].
  Size performLayout(BoxConstraints constraints, RenderLayoutContext context) {
    updateBuildEnvironment(
      capabilities: context.capabilities,
      constraints: constraints,
      terminalSize: context.terminalSize,
    );
    _size = constraints.smallest;
    return _size;
  }

  /// Paints this element onto [canvas] and records its paint offset.
  void performPaint(Canvas canvas) {
    updatePaintOffset(canvas.origin);
  }

  /// Subclasses implement this to update their children from [widget].
  @protected
  void performRebuild();

  /// Rebuilds this element if it is dirty and mounted.
  void rebuild() {
    if (!_mounted || !_dirty) {
      return;
    }
    performRebuild();
  }

  /// Detaches this element from the tree and releases resources.
  @mustCallSuper
  void unmount() {
    final key = _widget.key;
    if (key is GlobalKey && identical(key.currentElement, this)) {
      key.attachElement(null);
    }
    final deps = _dependencies;
    if (deps != null) {
      for (final dep in deps) {
        dep.removeDependent(this);
      }
      _dependencies = null;
    }
    visitChildren((child) => child.unmount());
    _inheritedWidgets = null;
    _mounted = false;
    _parent = null;
    _owner = null;
  }

  /// Updates this element with a new [Widget] configuration of the same type/key.
  @mustCallSuper
  void update(covariant Widget newWidget) {
    _widget = newWidget;
  }

  /// Updates the environment (constraints, terminal size, capabilities) passed
  /// down to this element during layout/build.
  @internal
  void updateBuildEnvironment({
    TerminalCapabilities? capabilities,
    BoxConstraints? constraints,
    Size? terminalSize,
  }) {
    if (capabilities != null) {
      _capabilities = capabilities;
    }
    if (constraints != null) {
      _constraints = constraints;
    }
    if (terminalSize != null) {
      _terminalSize = terminalSize;
    }
  }

  /// Reconciles [child] with [newWidget] at [slot].
  @protected
  Element? updateChild({Element? child, Widget? newWidget, Object? slot}) {
    if (newWidget == null) {
      child?.unmount();
      return null;
    }
    if (child != null) {
      if (child.widget == newWidget) {
        if (child.slot != slot) {
          child._slot = slot;
        }
        return child;
      }
      if (Widget.canUpdate(child.widget, newWidget)) {
        if (child.slot != slot) {
          child._slot = slot;
        }
        child.update(newWidget);
        return child;
      }
      child.unmount();
    }
    return inflateWidget(newWidget, slot);
  }

  /// Reconciles a list of [oldChildren] against [newWidgets] using keys when
  /// present and positional matching otherwise.
  @protected
  List<Element> updateChildren(
    List<Element> oldChildren,
    List<Widget> newWidgets,
  ) {
    final result = List<Element?>.filled(newWidgets.length, null);
    final keyedOld = <Key, Element>{};
    final unkeyedOld = <Element>[];

    for (final child in oldChildren) {
      final k = child.widget.key;
      if (k != null) {
        keyedOld[k] = child;
      } else {
        unkeyedOld.add(child);
      }
    }

    var unkeyedIndex = 0;
    final reused = <Element>{};

    for (var i = 0; i < newWidgets.length; i++) {
      final newWidget = newWidgets[i];
      final k = newWidget.key;
      Element? match;
      if (k != null) {
        final candidate = keyedOld[k];
        if (candidate != null &&
            Widget.canUpdate(candidate.widget, newWidget)) {
          match = candidate;
          keyedOld.remove(k);
        }
      } else {
        while (unkeyedIndex < unkeyedOld.length) {
          final candidate = unkeyedOld[unkeyedIndex++];
          if (Widget.canUpdate(candidate.widget, newWidget)) {
            match = candidate;
            break;
          } else {
            candidate.unmount();
          }
        }
      }

      if (match != null) {
        match._slot = i;
        match.update(newWidget);
        reused.add(match);
        result[i] = match;
      } else {
        result[i] = inflateWidget(newWidget, i);
      }
    }

    for (final leftover in keyedOld.values) {
      if (!reused.contains(leftover)) {
        leftover.unmount();
      }
    }
    while (unkeyedIndex < unkeyedOld.length) {
      final leftover = unkeyedOld[unkeyedIndex++];
      if (!reused.contains(leftover)) {
        leftover.unmount();
      }
    }

    return result.cast<Element>();
  }

  /// Updates the recorded layout [size].
  @internal
  void updateLayoutSize(Size size) {
    _size = size;
  }

  /// Updates the recorded paint [offset] from the last frame.
  @internal
  void updatePaintOffset(Offset offset) {
    _paintOffset = offset;
  }

  /// Calls [visitor] for each direct child element.
  void visitChildren(void Function(Element child) visitor) {}

  void _updateInheritance() {
    _inheritedWidgets = _parent?._inheritedWidgets;
  }
}

/// Base [Element] for widgets that compose a single child via [build].
abstract class ComponentElement(super.widget) extends Element {
  Element? _child;

  /// The current child element, if any.
  Element? get child => _child;

  /// Builds the child [Widget] for this component.
  @protected
  Widget build();

  @override
  int computeIntrinsicHeight(int width, RenderLayoutContext context) =>
      _child?.computeIntrinsicHeight(width, context) ?? 0;

  @override
  int computeMaxIntrinsicWidth(int height, RenderLayoutContext context) =>
      _child?.computeMaxIntrinsicWidth(height, context) ?? 0;

  @override
  int computeMinIntrinsicWidth(int height, RenderLayoutContext context) =>
      _child?.computeMinIntrinsicWidth(height, context) ?? 0;

  @override
  void mount(Element? parent, Object? slot) {
    super.mount(parent, slot);
    onMountBeforeFirstBuild();
    markDirtyInternal();
    performRebuild();
  }

  /// Hook invoked after [super.mount] and before the initial [performRebuild].
  @protected
  void onMountBeforeFirstBuild() {}

  @override
  Size performLayout(BoxConstraints constraints, RenderLayoutContext context) {
    final constraintsChanged = _constraints != constraints;
    updateBuildEnvironment(
      capabilities: context.capabilities,
      constraints: constraints,
      terminalSize: context.terminalSize,
    );
    if (_dirty || constraintsChanged) {
      markDirtyInternal();
      performRebuild();
    }
    final resolved = _child != null
        ? _child!.performLayout(constraints, context)
        : constraints.smallest;
    updateLayoutSize(resolved);
    return resolved;
  }

  @override
  void performPaint(Canvas canvas) {
    updatePaintOffset(canvas.origin);
    _child?.performPaint(canvas);
  }

  @override
  void performRebuild() {
    clearDirty();
    final built = build();
    _child = updateChild(child: _child, newWidget: built, slot: slot);
  }

  @override
  void visitChildren(void Function(Element child) visitor) {
    final c = _child;
    if (c != null) {
      visitor(c);
    }
  }
}

/// [Element] for a [StatelessWidget].
class StatelessElement(StatelessWidget super.widget) extends ComponentElement {
  @override
  StatelessWidget get widget => super.widget as StatelessWidget;

  @override
  Widget build() => widget.build(this);

  @override
  void update(StatelessWidget newWidget) {
    super.update(newWidget);
    markDirtyInternal();
    performRebuild();
  }
}

/// [Element] for a [StatefulWidget].
class StatefulElement(StatefulWidget super.widget) extends ComponentElement {
  this : _state = widget.createState() {
    _state.attach(this, widget);
  }

  final State<StatefulWidget> _state;

  /// The [State] instance associated with this element.
  State<StatefulWidget> get state => _state;

  @override
  StatefulWidget get widget => super.widget as StatefulWidget;

  @override
  Widget build() => _state.build(this);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _state.didChangeDependencies();
  }

  @override
  void onMountBeforeFirstBuild() {
    _state.initState();
    _state.didChangeDependencies();
  }

  @override
  void unmount() {
    super.unmount();
    _state.dispose();
  }

  @override
  void update(StatefulWidget newWidget) {
    final oldWidget = widget;
    super.update(newWidget);
    _state.updateWidget(newWidget);
    _state.didUpdateWidget(oldWidget);
    markDirtyInternal();
    performRebuild();
  }
}

/// [Element] for an [InheritedWidget] that tracks and notifies dependents.
class InheritedElement(InheritedWidget super.widget) extends ComponentElement {
  final _dependents = <Element>{};

  @override
  InheritedWidget get widget => super.widget as InheritedWidget;

  /// Registers [dependent] to be notified when [widget] updates.
  void addDependent(Element dependent) {
    _dependents.add(dependent);
  }

  @override
  Widget build() => widget.child;

  /// Removes [dependent] from notification tracking.
  void removeDependent(Element dependent) {
    _dependents.remove(dependent);
  }

  @override
  void update(InheritedWidget newWidget) {
    final oldWidget = widget;
    super.update(newWidget);
    if (newWidget.updateShouldNotify(oldWidget)) {
      for (final dependent in _dependents.toList()) {
        if (dependent.mounted) {
          dependent.didChangeDependencies();
        }
      }
    }
    markDirtyInternal();
    performRebuild();
  }

  @override
  void _updateInheritance() {
    final incoming = _parent?._inheritedWidgets;
    final map = incoming != null
        ? Map<Type, InheritedElement>.of(incoming)
        : <Type, InheritedElement>{};
    map[widget.runtimeType] = this;
    _inheritedWidgets = map;
  }
}
