import 'dart:async';

import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('LogView', () {
    testWidgets(
      'streams lines with ring buffer, ANSI SGR, tail-follow, and pause/resume',
      (tester) async {
        final stream = StreamController<String>();

        await tester.pumpWidget(
          LogView(
            lines: const ['line 1', '\x1b[32mline 2\x1b[0m'],
            maxLines: 5,
            stream: stream.stream,
          ),
          size: const Size(20, 3),
        );

        expect(tester.lines[0].trimRight(), 'line 1');
        expect(tester.lines[1].trimRight(), 'line 2');
        expect(tester.cellAt(x: 0, y: 1).style.foreground, Color.green);

        stream.add('line 3\nline 4');
        await tester.pump();
        // Tail-following shows lines 2, 3, 4.
        expect(tester.lines[0].substring(0, 6), 'line 2');
        expect(tester.lines[2].substring(0, 6), 'line 4');

        // Scrolling up pauses follow.
        await tester.sendKey(LogicalKey.arrowUp);
        expect(tester.lines[0].substring(0, 6), 'line 1');

        stream.add('line 5');
        await tester.pump();
        // Paused, so line 1 stays at top.
        expect(tester.lines[0].substring(0, 6), 'line 1');

        // End resumes tail-follow.
        await tester.sendKey(LogicalKey.end);
        expect(tester.lines[2].substring(0, 6), 'line 5');

        await stream.close();
      },
    );
  });
}
