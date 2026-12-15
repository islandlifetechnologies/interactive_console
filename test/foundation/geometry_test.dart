import 'package:interactive_console/interactive_console.dart';
import 'package:test/test.dart';

void main() {
  group('Offset', () {
    test('supports arithmetic, translate, and equality', () {
      const a = Offset(3, 4);
      const b = Offset(1, 2);
      expect(a + b, const Offset(4, 6));
      expect(a - b, const Offset(2, 2));
      expect(-a, const Offset(-3, -4));
      expect(a.translate(-1, 5), const Offset(2, 9));
      expect(Offset.zero, Offset.zero);
    });
  });

  group('Size', () {
    test('reports isEmpty and isFinite', () {
      expect(Size.zero.isEmpty, isTrue);
      expect(const Size(0, 5).isEmpty, isTrue);
      expect(const Size(-1, 5).isEmpty, isTrue);
      expect(const Size(10, 5).isEmpty, isFalse);

      expect(const Size(10, 5).isFinite, isTrue);
      expect(Size.infinite.isFinite, isFalse);
      expect(const Size(10, infinity).isFinite, isFalse);
      expect(const Size.square(4), const Size(4, 4));
      expect(const Size.fromWidth(5), const Size(5, 0));
      expect(const Size.fromHeight(3), const Size(0, 3));
    });
  });

  group('EdgeInsets', () {
    test('computes horizontal, vertical, and arithmetic', () {
      const insets = EdgeInsets.symmetric(horizontal: 2, vertical: 1);
      expect(insets.horizontal, 4);
      expect(insets.vertical, 2);
      expect(insets.collapsedSize, const Size(4, 2));

      const only = EdgeInsets.only(left: 1, top: 2);
      expect(
        insets + only,
        const EdgeInsets.fromLTRB(bottom: 1, left: 3, right: 2, top: 3),
      );
      expect(
        insets - only,
        const EdgeInsets.fromLTRB(bottom: 1, left: 1, right: 2, top: -1),
      );
    });
  });

  group('Rect', () {
    test('handles edges, contains, intersect, overlaps, inflate/deflate', () {
      const r = Rect.fromLTWH(height: 5, left: 2, top: 3, width: 10);
      expect(r.right, 12);
      expect(r.bottom, 8);
      expect(r.topLeft, const Offset(2, 3));
      expect(r.bottomRight, const Offset(12, 8));
      expect(r.size, const Size(10, 5));

      expect(r.contains(const Offset(2, 3)), isTrue);
      expect(r.contains(const Offset(11, 7)), isTrue);
      expect(r.contains(const Offset(12, 7)), isFalse);
      expect(r.contains(const Offset(11, 8)), isFalse);

      const other = Rect.fromLTRB(bottom: 10, left: 5, right: 15, top: 4);
      expect(r.overlaps(other), isTrue);
      expect(
        r.intersect(other),
        const Rect.fromLTRB(bottom: 8, left: 5, right: 12, top: 4),
      );
      expect(
        r.intersect(
          const Rect.fromLTWH(height: 5, left: 20, top: 20, width: 5),
        ),
        Rect.zero,
      );

      expect(
        r.deflate(const EdgeInsets.all(1)),
        const Rect.fromLTWH(height: 3, left: 3, top: 4, width: 8),
      );
      expect(
        r.deflate(const EdgeInsets.all(10)),
        const Rect.fromLTWH(height: 0, left: 12, top: 13, width: 0),
      );
      expect(
        r.inflate(const EdgeInsets.all(1)),
        const Rect.fromLTWH(height: 7, left: 1, top: 2, width: 12),
      );
      expect(
        r.translate(1, -2),
        const Rect.fromLTWH(height: 5, left: 3, top: 1, width: 10),
      );
    });
  });

  group('BoxConstraints', () {
    test('tight, loose, tighten, loosen, and flags', () {
      final tight = BoxConstraints.tight(const Size(20, 10));
      expect(tight.isTight, isTrue);
      expect(tight.hasTightWidth, isTrue);
      expect(tight.hasTightHeight, isTrue);
      expect(tight.hasBoundedWidth, isTrue);
      expect(tight.hasBoundedHeight, isTrue);
      expect(tight.biggest, const Size(20, 10));
      expect(tight.smallest, const Size(20, 10));

      final loose = BoxConstraints.loose(const Size(20, 10));
      expect(loose.isTight, isFalse);
      expect(loose.smallest, Size.zero);
      expect(loose.biggest, const Size(20, 10));
      expect(
        loose.tighten(width: 15),
        const BoxConstraints(maxHeight: 10, maxWidth: 15, minWidth: 15),
      );
      expect(
        loose.tighten(width: 99),
        const BoxConstraints(maxHeight: 10, maxWidth: 20, minWidth: 20),
      );
      expect(tight.loosen(), const BoxConstraints(maxHeight: 10, maxWidth: 20));
    });

    test('constrain, deflate, and enforce', () {
      const c = BoxConstraints(
        maxHeight: 20,
        maxWidth: 40,
        minHeight: 5,
        minWidth: 10,
      );
      expect(c.constrain(const Size(5, 25)), const Size(10, 20));
      expect(c.constrain(const Size(25, 10)), const Size(25, 10));

      expect(
        c.deflate(const EdgeInsets.symmetric(horizontal: 4, vertical: 2)),
        const BoxConstraints(
          maxHeight: 16,
          maxWidth: 32,
          minHeight: 1,
          minWidth: 2,
        ),
      );

      // Deflating unbounded stays unbounded.
      const unbounded = BoxConstraints(minWidth: 5);
      expect(
        unbounded.deflate(const EdgeInsets.all(10)),
        const BoxConstraints(),
      );

      const outer = BoxConstraints(maxHeight: 15, maxWidth: 30, minWidth: 15);
      expect(
        c.enforce(outer),
        const BoxConstraints(
          maxHeight: 15,
          maxWidth: 30,
          minHeight: 5,
          minWidth: 15,
        ),
      );
    });
  });
}
