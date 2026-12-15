import 'package:meta/meta.dart';

/// Color capabilities supported by a terminal.
enum ColorDepth {
  /// No color (monochrome / `NO_COLOR`).
  none,

  /// Standard 16 ANSI colors (indices 0–15).
  ansi16,

  /// Extended 256-color xterm palette (indices 0–255).
  ansi256,

  /// 24-bit RGB truecolor.
  trueColor,
}

/// Kind of terminal color representation.
enum ColorKind {
  /// Terminal's default foreground or background color.
  terminalDefault,

  /// 4-bit ANSI color (0–15).
  ansi16,

  /// 8-bit xterm-256 palette color (0–255).
  ansi256,

  /// 24-bit RGB color.
  rgb,
}

/// An immutable terminal color supporting default, 16-color, 256-color, and RGB.
@immutable
class const Color._({
  /// The 24-bit RGB blue channel (0–255), or 0 if not [ColorKind.rgb].
  final int b = 0,

  /// The 24-bit RGB green channel (0–255), or 0 if not [ColorKind.rgb].
  final int g = 0,

  /// The palette index for [ColorKind.ansi16] or [ColorKind.ansi256].
  final int index = 0,

  /// The representation kind of this color.
  required final ColorKind kind,

  /// The 24-bit RGB red channel (0–255), or 0 if not [ColorKind.rgb].
  final int r = 0,
}) {
  this
    : assert(
        kind != ColorKind.ansi16 || (index >= 0 && index <= 15),
        'ansi16 index must be 0..15',
      ),
      assert(
        kind != ColorKind.ansi256 || (index >= 0 && index <= 255),
        'ansi256 index must be 0..255',
      ),
      assert(
        r >= 0 && r <= 255 && g >= 0 && g <= 255 && b >= 0 && b <= 255,
        'RGB channels must be 0..255',
      );

  /// Creates a 16-color ANSI palette color with [index] in `0..15`.
  const Color.ansi16(int index) : this._(index: index, kind: ColorKind.ansi16);

  /// Creates a 256-color xterm palette color with [index] in `0..255`.
  const Color.ansi256(int index)
    : this._(index: index, kind: ColorKind.ansi256);

  /// Creates an RGB color from a `0xRRGGBB` integer.
  const Color.fromHex(int hex)
    : this.rgb(
        blue: hex & 0xFF,
        green: (hex >> 8) & 0xFF,
        red: (hex >> 16) & 0xFF,
      );

  /// Creates a 24-bit RGB color with channels in `0..255`.
  const Color.rgb({required int blue, required int green, required int red})
    : this._(b: blue, g: green, kind: ColorKind.rgb, r: red);

  /// Standard ANSI black (0).
  static const black = Color.ansi16(0);

  /// Standard ANSI blue (4).
  static const blue = Color.ansi16(4);

  /// Bright ANSI black / dark gray (8).
  static const brightBlack = Color.ansi16(8);

  /// Bright ANSI blue (12).
  static const brightBlue = Color.ansi16(12);

  /// Bright ANSI cyan (14).
  static const brightCyan = Color.ansi16(14);

  /// Bright ANSI green (10).
  static const brightGreen = Color.ansi16(10);

  /// Bright ANSI magenta (13).
  static const brightMagenta = Color.ansi16(13);

  /// Bright ANSI red (9).
  static const brightRed = Color.ansi16(9);

  /// Bright ANSI white (15).
  static const brightWhite = Color.ansi16(15);

  /// Bright ANSI yellow (11).
  static const brightYellow = Color.ansi16(11);

  /// Standard ANSI cyan (6).
  static const cyan = Color.ansi16(6);

  /// The terminal's default foreground or background color.
  static const defaultColor = Color._(kind: ColorKind.terminalDefault);

  /// Standard ANSI green (2).
  static const green = Color.ansi16(2);

  /// Standard ANSI magenta (5).
  static const magenta = Color.ansi16(5);

  /// Standard ANSI red (1).
  static const red = Color.ansi16(1);

  /// Standard ANSI white (7).
  static const white = Color.ansi16(7);

  /// Standard ANSI yellow (3).
  static const yellow = Color.ansi16(3);

  static const _ansi16Rgb = <(int, int, int)>[
    (0, 0, 0),
    (128, 0, 0),
    (0, 128, 0),
    (128, 128, 0),
    (0, 0, 128),
    (128, 0, 128),
    (0, 128, 128),
    (192, 192, 192),
    (128, 128, 128),
    (255, 0, 0),
    (0, 255, 0),
    (255, 255, 0),
    (0, 0, 255),
    (255, 0, 255),
    (0, 255, 255),
    (255, 255, 255),
  ];

  static const _cubeSteps = <int>[0, 95, 135, 175, 215, 255];

  static int _ansi256ToAnsi16(int idx) {
    if (idx < 16) {
      return idx;
    }
    final (r, g, b) = _ansi256ToRgb(idx);
    return _rgbToAnsi16(b: b, g: g, r: r);
  }

  static (int, int, int) _ansi256ToRgb(int idx) {
    if (idx < 16) {
      return _ansi16Rgb[idx];
    }
    if (idx >= 232) {
      final v = 8 + (idx - 232) * 10;
      return (v, v, v);
    }
    final n = idx - 16;
    final ri = n ~/ 36;
    final gi = (n % 36) ~/ 6;
    final bi = n % 6;
    return (_cubeSteps[ri], _cubeSteps[gi], _cubeSteps[bi]);
  }

  static int _nearestCubeIndex(int value) {
    var bestIdx = 0;
    var bestDist = (value - _cubeSteps[0]).abs();
    for (var i = 1; i < _cubeSteps.length; i++) {
      final d = (value - _cubeSteps[i]).abs();
      if (d < bestDist) {
        bestDist = d;
        bestIdx = i;
      }
    }
    return bestIdx;
  }

  static int _rgbToAnsi16({required int b, required int g, required int r}) {
    var bestIdx = 0;
    var bestDist = 1 << 30;
    for (var i = 0; i < _ansi16Rgb.length; i++) {
      final (ar, ag, ab) = _ansi16Rgb[i];
      final dr = r - ar;
      final dg = g - ag;
      final db = b - ab;
      final dist = dr * dr + dg * dg + db * db;
      if (dist < bestDist) {
        bestDist = dist;
        bestIdx = i;
      }
    }
    return bestIdx;
  }

  static int _rgbToAnsi256({required int b, required int g, required int r}) {
    final ri = _nearestCubeIndex(r);
    final gi = _nearestCubeIndex(g);
    final bi = _nearestCubeIndex(b);
    final cr = _cubeSteps[ri];
    final cg = _cubeSteps[gi];
    final cb = _cubeSteps[bi];
    final cubeDist =
        (r - cr) * (r - cr) + (g - cg) * (g - cg) + (b - cb) * (b - cb);

    final avg = (r + g + b) ~/ 3;
    final grayIdx = ((avg - 8) / 10).round().clamp(0, 23);
    final gv = 8 + grayIdx * 10;
    final grayDist =
        (r - gv) * (r - gv) + (g - gv) * (g - gv) + (b - gv) * (b - gv);

    if (grayDist < cubeDist) {
      return 232 + grayIdx;
    }
    return 16 + 36 * ri + 6 * gi + bi;
  }

  @override
  int get hashCode => Object.hash(kind, index, r, g, b);

  /// Whether this is [defaultColor].
  bool get isDefault => kind == ColorKind.terminalDefault;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Color &&
          kind == other.kind &&
          index == other.index &&
          r == other.r &&
          g == other.g &&
          b == other.b;

  /// Returns a version of this color downgraded to fit within [depth].
  Color downgrade(ColorDepth depth) {
    if (isDefault || depth == ColorDepth.trueColor) {
      return this;
    }
    if (depth == ColorDepth.none) {
      return defaultColor;
    }
    if (depth == ColorDepth.ansi256) {
      return switch (kind) {
        ColorKind.terminalDefault ||
        ColorKind.ansi16 ||
        ColorKind.ansi256 => this,
        ColorKind.rgb => Color.ansi256(_rgbToAnsi256(b: b, g: g, r: r)),
      };
    }
    return switch (kind) {
      ColorKind.terminalDefault || ColorKind.ansi16 => this,
      ColorKind.ansi256 => Color.ansi16(_ansi256ToAnsi16(index)),
      ColorKind.rgb => Color.ansi16(_rgbToAnsi16(b: b, g: g, r: r)),
    };
  }

  @override
  String toString() {
    return switch (kind) {
      ColorKind.terminalDefault => 'Color.defaultColor',
      ColorKind.ansi16 => 'Color.ansi16($index)',
      ColorKind.ansi256 => 'Color.ansi256($index)',
      ColorKind.rgb => 'Color.rgb(red: $r, green: $g, blue: $b)',
    };
  }
}
