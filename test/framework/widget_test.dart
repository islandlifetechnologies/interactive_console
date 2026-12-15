import 'package:interactive_console/interactive_console.dart';
import 'package:test/test.dart';

class const _DummyWidget({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => this;
}

class const _OtherWidget() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => this;
}

void main() {
  group('Key', () {
    test('ValueKey compares runtimeType and value; UniqueKey is identity', () {
      expect(const Key('a'), const ValueKey<String>('a'));
      expect(const Key('a'), isNot(const Key('b')));
      expect(const ValueKey<int>(1), isNot(const ValueKey<String>('1')));

      final u1 = UniqueKey();
      final u2 = UniqueKey();
      expect(u1, u1);
      expect(u1, isNot(u2));

      final g1 = GlobalKey<State<StatefulWidget>>(debugLabel: 'g1');
      final g2 = GlobalKey<State<StatefulWidget>>();
      expect(g1, g1);
      expect(g1, isNot(g2));
    });
  });

  group('Widget.canUpdate', () {
    test('matches runtimeType and key', () {
      const a1 = _DummyWidget();
      const a2 = _DummyWidget();
      const aKey1 = _DummyWidget(key: Key('1'));
      const aKey2 = _DummyWidget(key: Key('2'));
      const b = _OtherWidget();

      expect(Widget.canUpdate(a1, a2), isTrue);
      expect(Widget.canUpdate(a1, aKey1), isFalse);
      expect(Widget.canUpdate(aKey1, aKey2), isFalse);
      expect(Widget.canUpdate(a1, b), isFalse);
    });
  });
}
