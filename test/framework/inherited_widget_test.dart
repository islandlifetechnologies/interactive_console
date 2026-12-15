import 'package:interactive_console/interactive_console.dart';
import 'package:test/test.dart';

class const _Config({required final int value, required super.child})
    extends InheritedWidget {
  @override
  bool updateShouldNotify(_Config oldWidget) => value != oldWidget.value;
}

class const _Leaf() extends StatelessWidget {
  @override
  Element createElement() => _LeafElement(this);

  @override
  Widget build(BuildContext context) => this;
}

class _LeafElement(super.widget) extends Element {
  @override
  void performRebuild() {
    clearDirty();
  }
}

class const _Reader({required final void Function(_ReaderState) onCreated})
    extends StatefulWidget {
  @override
  State createState() => _ReaderState();
}

class _ReaderState() extends State<_Reader> {
  var builds = 0;
  var depChanges = 0;
  int? lastValue;

  @override
  void initState() {
    super.initState();
    widget.onCreated(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    depChanges++;
  }

  @override
  Widget build(BuildContext context) {
    builds++;
    lastValue = context.dependOnInheritedWidgetOfExactType<_Config>()?.value;
    return const _Leaf();
  }
}

void main() {
  group('InheritedWidget & MediaQuery', () {
    test('notifies dependents only when updateShouldNotify returns true', () {
      final owner = BuildOwner();
      late _ReaderState readerState;
      final reader = _Reader(onCreated: (s) => readerState = s);

      final root = _Config(value: 1, child: reader).createElement();
      root.assignOwner(owner);
      root.mount(null, null);

      expect(readerState.lastValue, 1);
      expect(readerState.builds, 1);
      expect(readerState.depChanges, 1);

      // Same value -> no notification.
      root.update(_Config(value: 1, child: reader));
      owner.buildScope();
      expect(readerState.depChanges, 1);
      expect(readerState.builds, 1);

      // Changed value -> notifies and rebuilds dependent.
      root.update(_Config(value: 2, child: reader));
      owner.buildScope();
      expect(readerState.depChanges, 2);
      expect(readerState.builds, 2);
      expect(readerState.lastValue, 2);

      root.unmount();
    });

    test('MediaQuery.of returns size and capabilities', () {
      final owner = BuildOwner();
      late MediaQueryData captured;
      final root = MediaQuery(
        data: const MediaQueryData(size: Size(100, 30)),
        child: Builder(
          builder: (context) {
            captured = MediaQuery.of(context);
            return const _Leaf();
          },
        ),
      ).createElement();
      root.assignOwner(owner);
      root.mount(null, null);

      expect(captured.size, const Size(100, 30));
      expect(captured.capabilities, TerminalCapabilities.full);
      root.unmount();
    });
  });
}
