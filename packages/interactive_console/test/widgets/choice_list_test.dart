import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('ChoiceList', () {
    testWidgets('supports radio groups, independent toggles, and toggleAll', (
      tester,
    ) async {
      final selected = <String>{'r1'};
      final events = <(String, bool)>[];
      late void Function(VoidCallback) hostSetState;

      const choices = [
        Choice<String>(child: Text('Fast'), groupName: 'mode', value: 'r1'),
        Choice<String>(child: Text('Full'), groupName: 'mode', value: 'r2'),
        Choice<String>(child: Text('Verbose'), value: 'c1'),
        Choice<String>(child: Text('Watch'), value: 'c2'),
      ];

      await tester.pumpWidget(
        _Host(
          onInit: (s) => hostSetState = s,
          builder: () => ChoiceList<String>(
            choices: choices,
            onChanged: (value, isSelected) {
              events.add((value, isSelected));
              hostSetState(() {
                if (isSelected) {
                  selected.add(value);
                } else {
                  selected.remove(value);
                }
              });
            },
            selected: selected,
          ),
        ),
        size: const Size(20, 4),
      );

      expect(tester.lines, [
        '(•) Fast            ',
        '( ) Full            ',
        '[ ] Verbose         ',
        '[ ] Watch           ',
      ]);

      // Move to Full and select -> unselects r1 and selects r2.
      await tester.sendKey(LogicalKey.arrowDown);
      await tester.sendKey(LogicalKey.space);
      expect(events, [('r1', false), ('r2', true)]);
      expect(selected, {'r2'});

      // Move to Verbose and toggle on.
      events.clear();
      await tester.sendKey(LogicalKey.arrowDown);
      await tester.sendKey(LogicalKey.enter);
      expect(events, [('c1', true)]);
      expect(selected, {'r2', 'c1'});

      // ChoiceListController.toggleAll only touches independent choices.
      const ChoiceListController().toggleAll<String>(
        choices: choices,
        onChanged: (value, isSelected) {
          if (isSelected) {
            selected.add(value);
          } else {
            selected.remove(value);
          }
        },
        selected: selected,
      );
      expect(selected, {'r2', 'c1', 'c2'});
    });

    testWidgets('edge arrows fall through to neighboring widgets', (
      tester,
    ) async {
      await tester.pumpWidget(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ChoiceList<String>(
              choices: const [
                Choice(child: Text('A'), value: 'a'),
                Choice(child: Text('B'), value: 'b'),
              ],
              onChanged: (_, _) {},
              selected: const {},
            ),
            Button.text('Done', onActivate: () {}),
          ],
        ),
        size: const Size(15, 3),
      );

      await tester.sendKey(LogicalKey.arrowDown); // A -> B
      await tester.sendKey(LogicalKey.arrowDown); // B (bottom edge) -> Done
      expect(tester.focused!.focusNode.debugLabel, 'Button');
    });

    testWidgets('toggleOnEnter: false lets Enter bubble while Space toggles', (
      tester,
    ) async {
      var toggles = 0;
      var enterBubbled = 0;

      await tester.pumpWidget(
        Screen(
          canPop: false,
          hotkeys: {Hotkey.enter: () => enterBubbled++},
          child: ChoiceList<String>(
            autofocus: true,
            choices: const [Choice(child: Text('A'), value: 'a')],
            onChanged: (_, _) => toggles++,
            selected: const {},
            toggleOnEnter: false,
          ),
        ),
      );

      await tester.sendKey(LogicalKey.enter);
      expect(toggles, 0);
      expect(enterBubbled, 1);

      await tester.sendKey(LogicalKey.space);
      expect(toggles, 1);
    });
  });
}

class const _Host({
  required final void Function(void Function(VoidCallback)) onInit,
  required final Widget Function() builder,
}) extends StatefulWidget {
  @override
  State createState() => _HostState();
}

class _HostState() extends State<_Host> {
  @override
  void initState() {
    super.initState();
    widget.onInit((fn) => setState(fn));
  }

  @override
  Widget build(BuildContext context) => widget.builder();
}
