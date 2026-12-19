import 'package:fake_async/fake_async.dart';
import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

class const _TextRender({required final String text}) extends RenderWidget {
  @override
  Size layout(BoxConstraints constraints, RenderLayoutContext context) =>
      constraints.biggest;

  @override
  void paint(PaintContext context) {
    context.canvas.drawText(offset: Offset.zero, text: text);
  }
}

class const _Rebuildable({
  required final void Function(_RebuildableState) onCreated,
}) extends StatefulWidget {
  @override
  State createState() => _RebuildableState();
}

class _RebuildableState() extends State<_Rebuildable> {
  var label = 'init';

  @override
  void initState() {
    super.initState();
    widget.onCreated(this);
  }

  void setLabel(String value) => setState(() => label = value);

  @override
  Widget build(BuildContext context) =>
      _TextRender(text: '$label ${context.width}x${context.height}');
}

void main() {
  group('ConsoleBinding & runConsoleApp', () {
    test('exits via Ctrl+C and restores terminal', () async {
      final term = FakeTerminal(size: const Size(20, 3));
      var finished = false;
      final future = runConsoleApp(
        const _TextRender(text: 'Hello'),
        terminal: term,
      ).then((_) => finished = true);

      await pumpEventQueue();
      expect(term.isRawMode, isTrue);
      expect(term.lines[0].trimRight(), 'Hello');
      expect(finished, isFalse);

      term.sendBytes([3]); // Ctrl+C
      await future;
      expect(finished, isTrue);
      expect(term.isRawMode, isFalse);
    });

    test('exits via ConsoleApp.of(context).exit() and globalHotkeys', () async {
      final term = FakeTerminal(size: const Size(20, 3));
      var hotkeyCount = 0;
      late BuildContext captured;

      final future = runConsoleApp(
        Builder(
          builder: (context) {
            captured = context;
            return const _TextRender(text: 'App');
          },
        ),
        globalHotkeys: {const Hotkey.char('x'): () => hotkeyCount++},
        terminal: term,
      );

      await pumpEventQueue();
      term.sendString('x');
      await pumpEventQueue();
      expect(hotkeyCount, 1);

      ConsoleApp.of(captured).exit();
      await future;
      expect(term.isRawMode, isFalse);
    });

    test('coalesces frames, throttles to 16ms, and repaints on resize', () {
      fakeAsync((async) {
        final term = FakeTerminal(size: const Size(20, 3));
        late _RebuildableState state;
        final binding = ConsoleBinding(terminal: term);
        binding.attachRootWidget(_Rebuildable(onCreated: (s) => state = s));

        expect(term.lines[0].trimRight(), 'init 20x3');

        // Multiple setStates within 16ms coalesce into one throttled frame.
        state.setLabel('one');
        state.setLabel('two');
        async.elapse(const Duration(milliseconds: 5));
        expect(term.lines[0].trimRight(), 'init 20x3');

        async.elapse(const Duration(milliseconds: 12));
        expect(term.lines[0].trimRight(), 'two 20x3');

        // Resize triggers immediate full relayout and repaint.
        term.resize(const Size(30, 5));
        async.flushMicrotasks();
        expect(term.lines[0].trimRight(), 'two 30x5');

        binding.dispose();
      });
    });

    test('restores terminal when build throws', () async {
      final term = FakeTerminal(size: const Size(20, 3));
      await expectLater(
        () => runConsoleApp(
          Builder(builder: (_) => throw StateError('boom')),
          terminal: term,
        ),
        throwsStateError,
      );
      expect(term.isRawMode, isFalse);
    });
  });
}
