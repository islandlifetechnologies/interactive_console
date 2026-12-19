import 'package:interactive_console/interactive_console.dart';
import 'package:test/test.dart';

class const _Label({required final String text}) extends RenderWidget {
  @override
  int computeIntrinsicHeight(int width, RenderLayoutContext context) => 1;

  @override
  int computeMaxIntrinsicWidth(int height, RenderLayoutContext context) =>
      displayWidth(text);

  @override
  int computeMinIntrinsicWidth(int height, RenderLayoutContext context) =>
      displayWidth(text);

  @override
  Size layout(BoxConstraints constraints, RenderLayoutContext context) {
    return constraints.constrain(Size(displayWidth(text), 1));
  }

  @override
  void paint(PaintContext context) {
    context.canvas.drawText(offset: Offset.zero, text: text);
  }
}

class const _OffsetBox({required final Offset offset, required super.child})
    extends SingleChildRenderWidget {
  @override
  Size layout(BoxConstraints constraints, RenderLayoutContext context) {
    final child = context.child;
    if (child == null) {
      return constraints.smallest;
    }
    final childSize = context.layoutChild(child, constraints.loosen());
    return constraints.constrain(
      Size(childSize.width + offset.dx, childSize.height + offset.dy),
    );
  }

  @override
  void paint(PaintContext context) {
    final child = context.child;
    if (child != null) {
      context.paintChild(child, offset);
    }
  }
}

class const _Pair({required super.children}) extends MultiChildRenderWidget {
  @override
  Size layout(BoxConstraints constraints, RenderLayoutContext context) {
    var x = 0;
    var maxH = 0;
    for (final child in context.children) {
      final s = context.layoutChild(child, constraints.loosen());
      x += s.width;
      if (s.height > maxH) {
        maxH = s.height;
      }
    }
    return constraints.constrain(Size(x, maxH));
  }

  @override
  void paint(PaintContext context) {
    var x = 0;
    for (final child in context.children) {
      context.paintChild(child, Offset(x, 0));
      x += child.size.width;
    }
  }
}

void main() {
  group('RenderWidget protocol', () {
    test('provides width/height during layout-driven build and records line/column', () {
      final owner = BuildOwner();
      late int builtWidth;
      late int builtHeight;
      late BuildContext capturedCtx;

      final root = _OffsetBox(
        offset: const Offset(3, 2),
        child: Builder(
          builder: (context) {
            capturedCtx = context;
            builtWidth = context.width;
            builtHeight = context.height;
            return _Label(text: 'w=$builtWidth');
          },
        ),
      ).createElement();

      root.assignOwner(owner, terminalSize: const Size(40, 10));
      root.mount(null, null);

      final buffer = CellBuffer(height: 10, width: 40);
      final layoutCtx = RenderLayoutContext(
        capabilities: TerminalCapabilities.full,
        element: root,
        terminalSize: const Size(40, 10),
      );
      root.performLayout(BoxConstraints.tight(const Size(40, 10)), layoutCtx);
      root.performPaint(Canvas.fromBuffer(buffer));

      expect(builtWidth, 40);
      expect(builtHeight, 10);
      expect(capturedCtx.column, 3);
      expect(capturedCtx.line, 2);
      expect(buffer.toPlainLines()[2].trimRight(), '   w=40');

      root.unmount();
    });

    test('supports MultiChildRenderWidget layout, paint, and intrinsics', () {
      final owner = BuildOwner();
      final root = const _Pair(
        children: [
          _Label(text: 'AB'),
          _Label(text: 'CDE'),
        ],
      ).createElement();

      root.assignOwner(owner, terminalSize: const Size(20, 5));
      root.mount(null, null);

      final buffer = CellBuffer(height: 5, width: 20);
      final layoutCtx = RenderLayoutContext(
        capabilities: TerminalCapabilities.full,
        element: root,
        terminalSize: const Size(20, 5),
      );
      final size = root.performLayout(
        BoxConstraints.loose(const Size(20, 5)),
        layoutCtx,
      );
      expect(size, const Size(5, 1));
      root.performPaint(Canvas.fromBuffer(buffer));
      expect(buffer.toPlainLines()[0].trimRight(), 'ABCDE');

      root.unmount();
    });
  });
}
