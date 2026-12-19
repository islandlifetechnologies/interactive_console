import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('Checkbox & RadioButton', () {
    testWidgets('Checkbox toggles boolean and tristate values', (tester) async {
      bool? value = false;
      late void Function(VoidCallback) hostSetState;

      await tester.pumpWidget(
        _Host(
          onInit: (s) => hostSetState = s,
          builder: () => Checkbox(
            label: const Text('Enable'),
            onChanged: (next) => hostSetState(() => value = next),
            tristate: true,
            value: value,
          ),
        ),
        size: const Size(15, 1),
      );

      expect(tester.lines[0].trimRight(), '[ ] Enable');
      await tester.sendKey(LogicalKey.space);
      expect(value, isTrue);
      expect(tester.lines[0].trimRight(), '[x] Enable');

      await tester.sendKey(LogicalKey.enter);
      expect(value, isNull);
      expect(tester.lines[0].trimRight(), '[-] Enable');

      await tester.sendKey(LogicalKey.space);
      expect(value, isFalse);
      expect(tester.lines[0].trimRight(), '[ ] Enable');
    });

    testWidgets('RadioButton navigates with Up/Down and selects groupValue', (
      tester,
    ) async {
      var selected = 'a';
      late void Function(VoidCallback) hostSetState;

      await tester.pumpWidget(
        _Host(
          onInit: (s) => hostSetState = s,
          builder: () => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RadioButton<String>(
                groupValue: selected,
                label: const Text('Alpha'),
                onChanged: (v) => hostSetState(() => selected = v),
                value: 'a',
              ),
              RadioButton<String>(
                groupValue: selected,
                label: const Text('Beta'),
                onChanged: (v) => hostSetState(() => selected = v),
                value: 'b',
              ),
            ],
          ),
        ),
        size: const Size(15, 2),
      );

      expect(tester.lines[0].trimRight(), '(•) Alpha');
      expect(tester.lines[1].trimRight(), '( ) Beta');

      await tester.sendKey(LogicalKey.arrowDown);
      await tester.sendKey(LogicalKey.space);
      expect(selected, 'b');
      expect(tester.lines[0].trimRight(), '( ) Alpha');
      expect(tester.lines[1].trimRight(), '(•) Beta');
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
