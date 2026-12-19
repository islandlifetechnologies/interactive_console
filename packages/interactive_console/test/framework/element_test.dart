import 'package:interactive_console/interactive_console.dart';
import 'package:test/test.dart';

class const _Leaf({super.key}) extends StatelessWidget {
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

class const _Counter({required final void Function(_CounterState) onCreated})
    extends StatefulWidget {
  @override
  State createState() => _CounterState();
}

class _CounterState() extends State<_Counter> {
  var count = 0;
  var disposed = false;

  @override
  void initState() {
    super.initState();
    widget.onCreated(this);
  }

  @override
  void dispose() {
    disposed = true;
    super.dispose();
  }

  void increment() => setState(() => count++);

  @override
  Widget build(BuildContext context) => const _Leaf();
}

void main() {
  group('Element & BuildOwner', () {
    test(
      'mounts, rebuilds on setState in depth order, and disposes on unmount',
      () {
        var buildScheduled = 0;
        final owner = BuildOwner(onBuildScheduled: () => buildScheduled++);
        late _CounterState state;

        final root = _Counter(onCreated: (s) => state = s).createElement();
        root.assignOwner(owner);
        root.mount(null, null);

        expect(state.mounted, isTrue);
        expect(state.count, 0);

        state.increment();
        expect(buildScheduled, 1);
        expect(owner.hasDirtyElements, isTrue);

        owner.buildScope();
        expect(state.count, 1);
        expect(owner.hasDirtyElements, isFalse);

        root.unmount();
        expect(state.disposed, isTrue);
        expect(state.mounted, isFalse);
      },
    );

    test('GlobalKey tracks mounted element and clears on unmount', () {
      final gk = GlobalKey<_CounterState>();
      final owner = BuildOwner();
      final root = _Leaf(key: gk).createElement();
      root.assignOwner(owner);
      root.mount(null, null);
      expect(gk.currentElement, root);
      root.unmount();
      expect(gk.currentElement, isNull);
    });
  });
}
