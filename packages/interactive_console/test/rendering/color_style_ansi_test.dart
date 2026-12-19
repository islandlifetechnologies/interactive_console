import 'package:interactive_console/interactive_console.dart';
import 'package:test/test.dart';

void main() {
  group('Color', () {
    test('downgrades RGB to ansi256, ansi16, and none', () {
      const pureRed = Color.rgb(blue: 0, green: 0, red: 255);
      expect(pureRed.downgrade(ColorDepth.trueColor), pureRed);

      final as256 = pureRed.downgrade(ColorDepth.ansi256);
      expect(as256.kind, ColorKind.ansi256);
      expect(as256.index, 196);

      final as16 = pureRed.downgrade(ColorDepth.ansi16);
      expect(as16, Color.brightRed);

      expect(pureRed.downgrade(ColorDepth.none), Color.defaultColor);
      expect(
        Color.defaultColor.downgrade(ColorDepth.ansi16),
        Color.defaultColor,
      );
    });

    test('downgrades grayscale RGB to 256-color grayscale ramp', () {
      const midGray = Color.rgb(blue: 128, green: 128, red: 128);
      final as256 = midGray.downgrade(ColorDepth.ansi256);
      expect(as256.kind, ColorKind.ansi256);
      expect(as256.index, inInclusiveRange(232, 255));
    });

    test('fromHex extracts channels', () {
      const c = Color.fromHex(0x112233);
      expect(c, const Color.rgb(blue: 0x33, green: 0x22, red: 0x11));
    });
  });

  group('TextStyle', () {
    test('merge and copyWith override non-null fields', () {
      const base = TextStyle(bold: true, foreground: Color.red);
      const overlay = TextStyle(foreground: Color.blue, italic: true);
      final merged = base.merge(overlay);
      expect(merged.bold, isTrue);
      expect(merged.italic, isTrue);
      expect(merged.foreground, Color.blue);
      expect(merged.background, isNull);

      final copied = merged.copyWith(dim: true);
      expect(copied.dim, isTrue);
      expect(copied.bold, isTrue);
      expect(TextStyle.empty.isEmpty, isTrue);
    });
  });

  group('Ansi', () {
    test('encodes SGR attributes and colors', () {
      const style = TextStyle(
        background: Color.ansi256(236),
        bold: true,
        foreground: Color.brightGreen,
        italic: true,
      );
      expect(ansiSgr(style), '\x1b[1;3;92;48;5;236m');
      expect(ansiSgr(TextStyle.empty), '');
      expect(
        ansiSgr(
          const TextStyle(foreground: Color.rgb(blue: 3, green: 2, red: 1)),
        ),
        '\x1b[38;2;1;2;3m',
      );
    });

    test('honors NO_COLOR by stripping colors but keeping attributes', () {
      const style = TextStyle(
        background: Color.blue,
        bold: true,
        foreground: Color.red,
      );
      expect(ansiSgr(style, noColor: true), '\x1b[1m');
      expect(isNoColor(const {'NO_COLOR': '1'}), isTrue);
      expect(isNoColor(const {'NO_COLOR': ''}), isFalse);
      expect(isNoColor(const {}), isFalse);
    });

    test('provides cursor, screen, and strip helpers', () {
      expect(ansiMoveTo(column: 10, row: 5), '\x1b[5;10H');
      expect(stripAnsi('\x1b[31mhello\x1b[0m'), 'hello');
    });
  });
}
