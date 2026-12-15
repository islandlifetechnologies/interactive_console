import 'package:interactive_console/interactive_console.dart';
import 'package:test/test.dart';

void main() {
  group('char_width', () {
    test('measures ASCII, wide CJK, combining marks, and emoji', () {
      expect(displayWidth('hello'), 5);
      expect(displayWidth('日本語'), 6);
      expect(displayWidth('e\u0301'), 1); // combining acute accent
      expect(displayWidth('🚀'), 2);
      expect(displayWidth('\x1b[31mred\x1b[0m'), 3);
    });
  });

  group('truncateText', () {
    test('truncates with ellipsis and clip', () {
      expect(truncateText('abcdef', 6), 'abcdef');
      expect(truncateText('abcdef', 5), 'abcd…');
      expect(truncateText('abcdef', 1), '…');
      expect(truncateText('abcdef', 0), '');
      expect(truncateText('abcdef', 4, overflow: TextOverflow.clip), 'abcd');
      // Respects 2-cell wide characters.
      expect(truncateText('日本語', 5), '日本…');
      expect(truncateText('日本語', 4), '日…');
    });
  });

  group('alignText', () {
    test('aligns leading, center, and trailing', () {
      expect(alignText('hi', 6, alignment: TextAlignment.leading), 'hi    ');
      expect(alignText('hi', 6, alignment: TextAlignment.trailing), '    hi');
      expect(alignText('hi', 6, alignment: TextAlignment.center), '  hi  ');
      expect(alignText('hi', 5, alignment: TextAlignment.center), ' hi  ');
    });
  });

  group('layoutTextLines', () {
    test('wraps words, respects maxHeight, and aligns', () {
      final lines = layoutTextLines(
        'hello world from dart',
        alignToWidth: true,
        alignment: TextAlignment.center,
        maxWidth: 11,
      );
      expect(lines, ['hello world', ' from dart ']);

      final capped = layoutTextLines(
        'line one\nline two\nline three',
        maxHeight: 2,
        maxWidth: 10,
      );
      expect(capped, ['line one', 'line two…']);
    });

    test('breaks overly long words', () {
      expect(layoutTextLines('abcdefgh', maxWidth: 3), ['abc', 'def', 'gh']);
    });
  });
}
