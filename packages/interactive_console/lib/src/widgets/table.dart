import 'dart:math' as math;

import '../foundation/geometry.dart';
import '../framework/build_context.dart';
import '../framework/render_widget.dart';
import '../framework/widget.dart';
import '../rendering/border_style.dart';
import '../rendering/char_width.dart';
import '../rendering/text_layout.dart';
import '../rendering/text_style.dart';
import '../theme/theme.dart';

/// How a [Table] sizes itself horizontally.
enum TableSize {
  /// Uses only the width required by the widest cell in each column plus gaps.
  min,

  /// Expands to fill the entire available width.
  max,
}

/// How extra width is distributed across columns when [Table.size] is
/// [TableSize.max].
enum TableSpacing {
  /// Adds an equal number of extra columns to each column (remainder left-to-right).
  same,

  /// Distributes extra width proportionally to each column's content width.
  proportional,
}

/// Lays out tabular string data with uniform column widths.
class const Table({
  /// Optional outer border style.
  final BorderStyle border = BorderStyle.none,

  /// Number of space columns between adjacent columns.
  final int columnGap = 2,

  /// Optional header row rendered above [rows].
  final List<String>? header,

  /// Style applied to [header] cells (defaults to bold theme text).
  final TextStyle? headerStyle,

  super.key,

  /// Data rows to display.
  required final List<List<String>> rows,

  /// Horizontal sizing mode ([TableSize.min] or [TableSize.max]).
  final TableSize size = TableSize.min,

  /// Extra-space distribution when [size] is [TableSize.max].
  final TableSpacing spacing = TableSpacing.same,

  /// Base style applied to data cells.
  final TextStyle? style,
}) extends StatelessWidget {
  /// Computes final column widths given [baseWidths] and [availableWidth].
  static List<int> computeColumnWidths({
    required int availableWidth,
    required List<int> baseWidths,
    required int columnGap,
    required TableSize size,
    required TableSpacing spacing,
  }) {
    final n = baseWidths.length;
    if (n == 0) {
      return const [];
    }

    final totalGap = columnGap * (n - 1);
    final budget = math.max(0, availableWidth - totalGap);
    var totalBase = 0;
    for (final w in baseWidths) {
      totalBase += w;
    }

    // Overflow: shrink proportionally using largest-remainder rounding.
    if (availableWidth < infinity && totalBase > budget) {
      if (totalBase == 0) {
        return List<int>.filled(n, 0);
      }
      final widths = List<int>.generate(
        n,
        (i) => (budget * baseWidths[i]) ~/ totalBase,
      );
      final remainders = List<int>.generate(
        n,
        (i) => (budget * baseWidths[i]) % totalBase,
      );
      var allocated = 0;
      for (final w in widths) {
        allocated += w;
      }
      final rem = budget - allocated;
      final order = List<int>.generate(n, (i) => i)
        ..sort((a, b) => remainders[b].compareTo(remainders[a]));
      for (var i = 0; i < rem && i < order.length; i++) {
        widths[order[i]]++;
      }
      return widths;
    }

    if (size == TableSize.min || availableWidth >= infinity) {
      return List<int>.of(baseWidths);
    }

    // TableSize.max: distribute extra space across columns.
    final extra = math.max(0, budget - totalBase);
    if (extra == 0) {
      return List<int>.of(baseWidths);
    }

    if (spacing == TableSpacing.same || totalBase == 0) {
      final perCol = extra ~/ n;
      final rem = extra % n;
      return List<int>.generate(
        n,
        (i) => baseWidths[i] + perCol + (i < rem ? 1 : 0),
      );
    }

    // TableSpacing.proportional: largest-remainder distribution.
    final extras = List<int>.generate(
      n,
      (i) => (extra * baseWidths[i]) ~/ totalBase,
    );
    final remainders = List<int>.generate(
      n,
      (i) => (extra * baseWidths[i]) % totalBase,
    );
    var distributed = 0;
    for (final e in extras) {
      distributed += e;
    }
    final rem = extra - distributed;
    final order = List<int>.generate(n, (i) => i)
      ..sort((a, b) => remainders[b].compareTo(remainders[a]));
    for (var i = 0; i < rem && i < order.length; i++) {
      extras[order[i]]++;
    }
    return List<int>.generate(n, (i) => baseWidths[i] + extras[i]);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return _RenderTable(
      border: border,
      borderStyle: theme.border,
      columnGap: columnGap,
      header: header,
      headerStyle: headerStyle ?? theme.text.copyWith(bold: true),
      rows: rows,
      size: size,
      spacing: spacing,
      style: style ?? theme.text,
    );
  }
}

class const _RenderTable({
  required final BorderStyle border,
  required final TextStyle borderStyle,
  required final int columnGap,
  required final List<String>? header,
  required final TextStyle headerStyle,
  required final List<List<String>> rows,
  required final TableSize size,
  required final TableSpacing spacing,
  required final TextStyle style,
}) extends RenderWidget {
  int get _columnCount {
    var cols = header?.length ?? 0;
    for (final row in rows) {
      if (row.length > cols) {
        cols = row.length;
      }
    }
    return cols;
  }

  bool get _hasBorder => border != BorderStyle.none;

  int get _rowCount {
    final headerRows = header != null ? (_hasBorder ? 2 : 1) : 0;
    final borderRows = _hasBorder ? 2 : 0;
    return headerRows + rows.length + borderRows;
  }

  @override
  int computeIntrinsicHeight(int width, RenderLayoutContext context) =>
      _rowCount;

  @override
  int computeMaxIntrinsicWidth(int height, RenderLayoutContext context) {
    final cols = _columnCount;
    if (cols == 0) {
      return 0;
    }
    final base = _baseWidths(cols);
    var total = columnGap * (cols - 1);
    for (final w in base) {
      total += w;
    }
    return total + (_hasBorder ? 2 : 0);
  }

  @override
  int computeMinIntrinsicWidth(int height, RenderLayoutContext context) =>
      computeMaxIntrinsicWidth(height, context);

  @override
  Size layout(BoxConstraints constraints, RenderLayoutContext context) {
    final cols = _columnCount;
    if (cols == 0) {
      return constraints.constrain(Size(0, _rowCount));
    }

    final borderCols = _hasBorder ? 2 : 0;
    final maxInnerW = constraints.hasBoundedWidth
        ? math.max(0, constraints.maxWidth - borderCols)
        : infinity;
    final base = _baseWidths(cols);
    final colWidths = Table.computeColumnWidths(
      availableWidth: maxInnerW,
      baseWidths: base,
      columnGap: columnGap,
      size: size,
      spacing: spacing,
    );

    var innerW = cols > 1 ? columnGap * (cols - 1) : 0;
    for (final w in colWidths) {
      innerW += w;
    }
    return constraints.constrain(Size(innerW + borderCols, _rowCount));
  }

  @override
  void paint(PaintContext context) {
    final renderSize = context.element.size;
    final cols = _columnCount;
    if (renderSize.isEmpty || cols == 0) {
      return;
    }

    final effectiveBorder =
        _hasBorder && !context.element.capabilities.supportsUnicode
        ? BorderStyle.ascii
        : border;
    final hasBorder = effectiveBorder != BorderStyle.none;
    final borderCols = hasBorder ? 2 : 0;
    final innerW = math.max(0, renderSize.width - borderCols);
    final colWidths = Table.computeColumnWidths(
      availableWidth: innerW,
      baseWidths: _baseWidths(cols),
      columnGap: columnGap,
      size: size,
      spacing: spacing,
    );

    if (hasBorder && renderSize.width >= 2 && renderSize.height >= 2) {
      context.canvas.drawBox(
        borderStyle: effectiveBorder,
        rect: Rect.fromLTWH(
          height: renderSize.height,
          left: 0,
          top: 0,
          width: renderSize.width,
        ),
        style: borderStyle,
      );
    }

    final startX = hasBorder ? 1 : 0;
    var y = hasBorder ? 1 : 0;

    if (header != null && y < renderSize.height) {
      _paintRow(
        context,
        cells: header!,
        colWidths: colWidths,
        rowStyle: headerStyle,
        startX: startX,
        y: y,
      );
      y++;
      if (hasBorder && y < renderSize.height) {
        final sepChar = context.element.capabilities.supportsUnicode
            ? '─'
            : '-';
        context.canvas.drawText(
          offset: Offset(startX, y),
          style: borderStyle,
          text: sepChar * innerW,
        );
        y++;
      }
    }

    for (final row in rows) {
      if (y >= (hasBorder ? renderSize.height - 1 : renderSize.height)) {
        break;
      }
      _paintRow(
        context,
        cells: row,
        colWidths: colWidths,
        rowStyle: style,
        startX: startX,
        y: y,
      );
      y++;
    }
  }

  List<int> _baseWidths(int colCount) {
    final widths = List<int>.filled(colCount, 0);
    if (header != null) {
      for (var c = 0; c < header!.length; c++) {
        widths[c] = math.max(widths[c], displayWidth(header![c]));
      }
    }
    for (final row in rows) {
      for (var c = 0; c < row.length; c++) {
        widths[c] = math.max(widths[c], displayWidth(row[c]));
      }
    }
    return widths;
  }

  void _paintRow(
    PaintContext context, {
    required List<String> cells,
    required List<int> colWidths,
    required TextStyle rowStyle,
    required int startX,
    required int y,
  }) {
    var x = startX;
    for (var c = 0; c < colWidths.length; c++) {
      final w = colWidths[c];
      final raw = c < cells.length ? cells[c] : '';
      final text = alignText(truncateText(raw, w), w);
      context.canvas.drawText(
        offset: Offset(x, y),
        style: rowStyle,
        text: text,
      );
      x += w;
      if (c < colWidths.length - 1) {
        x += columnGap;
      }
    }
  }
}
