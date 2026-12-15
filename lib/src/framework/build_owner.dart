import 'element.dart';
import 'widget.dart';

/// Manages dirty [Element]s and coordinates rebuild passes.
class BuildOwner({
  /// Called when an element is marked dirty for the first time in a frame.
  var VoidCallback? onBuildScheduled,
}) {
  final _dirtyElements = <Element>[];
  var _scheduledFlush = false;

  /// Whether any elements are currently marked dirty.
  bool get hasDirtyElements => _dirtyElements.isNotEmpty;

  /// Rebuilds all dirty elements in ascending [Element.depth] order.
  void buildScope([VoidCallback? callback]) {
    if (callback != null) {
      callback();
    }
    if (_dirtyElements.isEmpty) {
      _scheduledFlush = false;
      return;
    }

    while (_dirtyElements.isNotEmpty) {
      _dirtyElements.sort((a, b) => a.depth.compareTo(b.depth));
      final batch = List<Element>.of(_dirtyElements);
      _dirtyElements.clear();
      for (final element in batch) {
        if (element.mounted && element.dirty) {
          element.rebuild();
        }
      }
    }
    _scheduledFlush = false;
  }

  /// Adds [element] to the dirty list and notifies [onBuildScheduled].
  void scheduleBuildFor(Element element) {
    if (!_dirtyElements.contains(element)) {
      _dirtyElements.add(element);
    }
    if (!_scheduledFlush) {
      _scheduledFlush = true;
      onBuildScheduled?.call();
    }
  }
}
