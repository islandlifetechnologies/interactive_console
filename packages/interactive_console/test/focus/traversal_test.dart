import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('InteractiveWidget & FocusTraversal', () {
    testWidgets(
      'visits every enabled InteractiveWidget once forward and backward, skipping disabled',
      (tester) async {
        final activated = <String>[];

        await tester.pumpWidget(
          Column(
            children: [
              Row(
                spacing: 1,
                children: [
                  Focusable(
                    key: const Key('a'),
                    onActivate: () => activated.add('a'),
                    child: const Text('A'),
                  ),
                  Focusable(
                    enabled: false,
                    key: const Key('disabled'),
                    onActivate: () => activated.add('disabled'),
                    child: const Text('X'),
                  ),
                  Focusable(
                    key: const Key('b'),
                    onActivate: () => activated.add('b'),
                    child: const Text('B'),
                  ),
                ],
              ),
              Focusable(
                key: const Key('c'),
                onActivate: () => activated.add('c'),
                child: const Text('C'),
              ),
            ],
          ),
          size: const Size(20, 4),
        );

        expect(tester.interactiveWidgets.length, 3);
        expect(tester.focused?.focusNode.debugLabel, 'Focusable');

        // Forward Tab through all 3 and wrap back to A.
        final forwardKeys = <Key?>[];
        for (var i = 0; i < 3; i++) {
          final state = tester.focused! as State;
          forwardKeys.add(state.widget.key);
          await tester.sendKey(LogicalKey.enter);
          await tester.tab();
        }
        expect(forwardKeys, const [Key('a'), Key('b'), Key('c')]);
        expect(activated, ['a', 'b', 'c']);
        expect((tester.focused! as State).widget.key, const Key('a'));

        // Backward Shift+Tab mirrors forward order.
        final backwardKeys = <Key?>[];
        for (var i = 0; i < 3; i++) {
          await tester.shiftTab();
          final state = tester.focused! as State;
          backwardKeys.add(state.widget.key);
        }
        expect(backwardKeys, const [Key('c'), Key('b'), Key('a')]);
      },
    );

    testWidgets(
      'supports focusOrder, autofocus, and directional arrow fallthrough',
      (tester) async {
        await tester.pumpWidget(
          Column(
            children: [
              Row(
                spacing: 2,
                children: [
                  Focusable(
                    key: const Key('top-left'),
                    child: const Text('TL'),
                  ),
                  Focusable(
                    autofocus: true,
                    key: const Key('top-right'),
                    child: const Text('TR'),
                  ),
                ],
              ),
              Focusable(
                focusOrder: 0,
                key: const Key('bottom'),
                child: const Text('BT'),
              ),
            ],
          ),
          size: const Size(20, 4),
        );

        // Autofocus picks top-right initially.
        expect((tester.focused! as State).widget.key, const Key('top-right'));

        // Tab follows focusOrder (0 -> bottom) then reading order (top-left).
        await tester.tab();
        expect((tester.focused! as State).widget.key, const Key('bottom'));
        await tester.tab();
        expect((tester.focused! as State).widget.key, const Key('top-left'));

        // ArrowRight and ArrowDown move forward; ArrowLeft and ArrowUp move back.
        await tester.sendKey(LogicalKey.arrowRight);
        expect((tester.focused! as State).widget.key, const Key('top-right'));
        await tester.sendKey(LogicalKey.arrowDown);
        expect((tester.focused! as State).widget.key, const Key('bottom'));
        await tester.sendKey(LogicalKey.arrowLeft);
        expect((tester.focused! as State).widget.key, const Key('top-right'));
        await tester.sendKey(LogicalKey.arrowUp);
        expect((tester.focused! as State).widget.key, const Key('top-left'));
      },
    );

    testWidgets('reassigns focus when the focused widget unmounts', (
      tester,
    ) async {
      var showFirst = true;
      late StateSetter outerSetState;

      await tester.pumpWidget(
        _StatefulHost(
          onInit: (s) => outerSetState = s,
          builder: () => Column(
            children: [
              if (showFirst)
                Focusable(key: const Key('first'), child: const Text('First')),
              Focusable(key: const Key('second'), child: const Text('Second')),
            ],
          ),
        ),
        size: const Size(20, 3),
      );

      expect((tester.focused! as State).widget.key, const Key('first'));

      outerSetState(() => showFirst = false);
      await tester.pump();
      expect((tester.focused! as State).widget.key, const Key('second'));
    });
  });
}

typedef StateSetter = void Function(VoidCallback fn);

class const _StatefulHost({
  required final void Function(StateSetter) onInit,
  required final Widget Function() builder,
}) extends StatefulWidget {
  @override
  State createState() => _StatefulHostState();
}

class _StatefulHostState() extends State<_StatefulHost> {
  @override
  void initState() {
    super.initState();
    widget.onInit((fn) => setState(fn));
  }

  @override
  Widget build(BuildContext context) => widget.builder();
}
