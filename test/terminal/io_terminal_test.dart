import 'dart:io';

import 'package:interactive_console/interactive_console.dart';
import 'package:test/test.dart';

void main() {
  group('IoTerminal.detectCapabilities', () {
    test('detects trueColor, ansi256, ansi16, and NO_COLOR', () {
      expect(
        IoTerminal.detectCapabilities(
          environment: const {
            'COLORTERM': 'truecolor',
            'LANG': 'en_US.UTF-8',
            'TERM': 'xterm-256color',
          },
          hasTerminal: true,
        ),
        TerminalCapabilities.full,
      );

      expect(
        IoTerminal.detectCapabilities(
          environment: const {'TERM': 'xterm-256color'},
          hasTerminal: true,
        ).colorDepth,
        ColorDepth.ansi256,
      );

      expect(
        IoTerminal.detectCapabilities(
          environment: const {'TERM': 'xterm'},
          hasTerminal: true,
        ).colorDepth,
        ColorDepth.ansi16,
      );

      expect(
        IoTerminal.detectCapabilities(
          environment: const {'COLORTERM': 'truecolor', 'NO_COLOR': '1'},
          hasTerminal: true,
        ).colorDepth,
        ColorDepth.none,
      );

      expect(
        IoTerminal.detectCapabilities(
          environment: const {'TERM': 'dumb'},
          hasTerminal: true,
        ).supportsUnicode,
        isFalse,
      );
    });
  });

  group('IoTerminal.detectDarkBackground', () {
    test('interprets COLORFGBG light and dark indices', () {
      expect(IoTerminal.detectDarkBackground(const {}), isTrue);
      expect(
        IoTerminal.detectDarkBackground(const {'COLORFGBG': '15;0'}),
        isTrue,
      );
      expect(
        IoTerminal.detectDarkBackground(const {'COLORFGBG': '0;15'}),
        isFalse,
      );
      expect(
        IoTerminal.detectDarkBackground(const {'COLORFGBG': '0;7'}),
        isFalse,
      );
    });
  });

  group('IoTerminal fallback', () {
    test('falls back to 80x24 when not attached to a terminal', () {
      final term = IoTerminal();
      if (!stdout.hasTerminal) {
        expect(term.size, const Size(80, 24));
      } else {
        expect(term.size.width, greaterThan(0));
        expect(term.size.height, greaterThan(0));
      }
      term.dispose();
    });
  });
}
