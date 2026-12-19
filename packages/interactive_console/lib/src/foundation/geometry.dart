import 'package:meta/meta.dart';

/// Sentinel integer representing an unbounded dimension in cell coordinates.
///
/// Chosen as `1 << 30` so arithmetic such as adding or subtracting typical
/// terminal dimensions will not overflow 64-bit or 32-bit integers.
const int infinity = 1 << 30;

/// A 2D integer offset in terminal cell coordinates.
@immutable
class const Offset(
  /// The horizontal component in cells.
  final int dx,

  /// The vertical component in cells.
  final int dy,
) {
  /// An offset with zero horizontal and vertical delta.
  static const zero = Offset(0, 0);

  @override
  int get hashCode => Object.hash(dx, dy);

  /// Negates this offset.
  Offset operator -() => Offset(-dx, -dy);

  /// Subtracts [other] from this offset.
  Offset operator -(Offset other) => Offset(dx - other.dx, dy - other.dy);

  /// Adds [other] to this offset.
  Offset operator +(Offset other) => Offset(dx + other.dx, dy + other.dy);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Offset && dx == other.dx && dy == other.dy;

  @override
  String toString() => 'Offset($dx, $dy)';

  /// Returns a new offset translated by [dx] and [dy].
  Offset translate(int dx, int dy) => Offset(this.dx + dx, this.dy + dy);
}

/// A 2D integer size in terminal cell units.
@immutable
class const Size(
  /// The horizontal extent in cells.
  final int width,

  /// The vertical extent in cells.
  final int height,
) {
  /// Creates a size with the given [height] and zero width.
  const Size.fromHeight(int height) : this(0, height);

  /// Creates a size with the given [width] and zero height.
  const Size.fromWidth(int width) : this(width, 0);

  /// Creates a square size with equal [width] and [height].
  const Size.square(int dimension) : this(dimension, dimension);

  /// An unbounded size of `infinity x infinity`.
  static const infinite = Size(infinity, infinity);

  /// An empty size of `0 x 0`.
  static const zero = Size(0, 0);

  @override
  int get hashCode => Object.hash(width, height);

  /// Whether either dimension is less than or equal to zero.
  bool get isEmpty => width <= 0 || height <= 0;

  /// Whether both dimensions are strictly less than [infinity].
  bool get isFinite => width < infinity && height < infinity;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Size && width == other.width && height == other.height;

  @override
  String toString() => 'Size($width, $height)';
}

/// Immutable offsets in each of the four cardinal directions.
@immutable
class const EdgeInsets.only({
  /// The bottom inset in rows.
  final int bottom = 0,

  /// The left inset in columns.
  final int left = 0,

  /// The right inset in columns.
  final int right = 0,

  /// The top inset in rows.
  final int top = 0,
}) {
  /// Creates insets where all four sides are [value].
  const EdgeInsets.all(int value)
    : this.only(bottom: value, left: value, right: value, top: value);

  /// Creates insets from [bottom], [left], [right], and [top].
  const EdgeInsets.fromLTRB({
    required int bottom,
    required int left,
    required int right,
    required int top,
  }) : this.only(bottom: bottom, left: left, right: right, top: top);

  /// Creates symmetrical [horizontal] and [vertical] insets.
  const EdgeInsets.symmetric({int horizontal = 0, int vertical = 0})
    : this.only(
        bottom: vertical,
        left: horizontal,
        right: horizontal,
        top: vertical,
      );

  /// Zero insets on all sides.
  static const zero = EdgeInsets.all(0);

  /// The combined horizontal and vertical extent consumed by these insets.
  Size get collapsedSize => Size(horizontal, vertical);

  @override
  int get hashCode => Object.hash(left, top, right, bottom);

  /// Total horizontal inset (`left + right`).
  int get horizontal => left + right;

  /// Total vertical inset (`top + bottom`).
  int get vertical => top + bottom;

  /// Returns the difference of `this` and [other].
  EdgeInsets operator -(EdgeInsets other) => EdgeInsets.only(
    bottom: bottom - other.bottom,
    left: left - other.left,
    right: right - other.right,
    top: top - other.top,
  );

  /// Returns the sum of `this` and [other].
  EdgeInsets operator +(EdgeInsets other) => EdgeInsets.only(
    bottom: bottom + other.bottom,
    left: left + other.left,
    right: right + other.right,
    top: top + other.top,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EdgeInsets &&
          left == other.left &&
          top == other.top &&
          right == other.right &&
          bottom == other.bottom;

  @override
  String toString() => 'EdgeInsets($left, $top, $right, $bottom)';
}

/// An immutable 2D integer rectangle in terminal cell coordinates.
@immutable
class const Rect.fromLTWH({
  /// The height in rows.
  required final int height,

  /// The left edge column (inclusive).
  required final int left,

  /// The top edge row (inclusive).
  required final int top,

  /// The width in columns.
  required final int width,
}) {
  /// Creates a rectangle from [bottom], [left], [right], and [top] edges.
  const Rect.fromLTRB({
    required int bottom,
    required int left,
    required int right,
    required int top,
  }) : this.fromLTWH(
         height: bottom - top,
         left: left,
         top: top,
         width: right - left,
       );

  /// Creates a rectangle from an [offset] and [size].
  Rect.fromOffsetAndSize(Offset offset, Size size)
    : this.fromLTWH(
        height: size.height,
        left: offset.dx,
        top: offset.dy,
        width: size.width,
      );

  /// An empty rectangle at the origin.
  static const zero = Rect.fromLTWH(height: 0, left: 0, top: 0, width: 0);

  /// The bottom edge row (exclusive).
  int get bottom => top + height;

  /// The bottom-right corner offset.
  Offset get bottomRight => Offset(right, bottom);

  @override
  int get hashCode => Object.hash(left, top, width, height);

  /// Whether this rectangle covers zero or negative area.
  bool get isEmpty => width <= 0 || height <= 0;

  /// The right edge column (exclusive).
  int get right => left + width;

  /// The size of this rectangle.
  Size get size => Size(width, height);

  /// The top-left corner offset.
  Offset get topLeft => Offset(left, top);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Rect &&
          left == other.left &&
          top == other.top &&
          width == other.width &&
          height == other.height;

  /// Whether [offset] lies within this rectangle (`[left, right) x [top, bottom)`).
  bool contains(Offset offset) =>
      offset.dx >= left &&
      offset.dx < right &&
      offset.dy >= top &&
      offset.dy < bottom;

  /// Returns a rectangle shrunk inward by [insets], clamped to non-negative size.
  Rect deflate(EdgeInsets insets) {
    final w = (width - insets.horizontal).clamp(0, width < 0 ? 0 : width);
    final h = (height - insets.vertical).clamp(0, height < 0 ? 0 : height);
    return Rect.fromLTWH(
      height: h,
      left: left + insets.left,
      top: top + insets.top,
      width: w,
    );
  }

  /// Returns a rectangle expanded outward by [insets].
  Rect inflate(EdgeInsets insets) => Rect.fromLTWH(
    height: height + insets.vertical,
    left: left - insets.left,
    top: top - insets.top,
    width: width + insets.horizontal,
  );

  /// Returns the intersection of `this` and [other], or [Rect.zero] if disjoint.
  Rect intersect(Rect other) {
    final l = left > other.left ? left : other.left;
    final t = top > other.top ? top : other.top;
    final r = right < other.right ? right : other.right;
    final b = bottom < other.bottom ? bottom : other.bottom;
    if (r <= l || b <= t) {
      return Rect.zero;
    }
    return Rect.fromLTRB(bottom: b, left: l, right: r, top: t);
  }

  /// Whether `this` and [other] share at least one cell.
  bool overlaps(Rect other) {
    if (isEmpty || other.isEmpty) {
      return false;
    }
    return left < other.right &&
        right > other.left &&
        top < other.bottom &&
        bottom > other.top;
  }

  @override
  String toString() => 'Rect.fromLTWH($left, $top, $width, $height)';

  /// Returns a rectangle translated by [dx] columns and [dy] rows.
  Rect translate(int dx, int dy) => Rect.fromLTWH(
    height: height,
    left: left + dx,
    top: top + dy,
    width: width,
  );
}

/// Immutable layout constraints for box widgets in integer cell units.
@immutable
class const BoxConstraints({
  /// The maximum height in rows, or [infinity] if unbounded.
  final int maxHeight = infinity,

  /// The maximum width in columns, or [infinity] if unbounded.
  final int maxWidth = infinity,

  /// The minimum height in rows.
  final int minHeight = 0,

  /// The minimum width in columns.
  final int minWidth = 0,
}) {
  /// Creates constraints that expand to fill the given [width] and/or [height].
  const BoxConstraints.expand({int? height, int? width})
    : this(
        maxHeight: height ?? infinity,
        maxWidth: width ?? infinity,
        minHeight: height ?? infinity,
        minWidth: width ?? infinity,
      );

  /// Creates constraints that forbid sizes larger than [size].
  BoxConstraints.loose(Size size)
    : this(maxHeight: size.height, maxWidth: size.width);

  /// Creates constraints respected only by the given [size].
  BoxConstraints.tight(Size size)
    : this(
        maxHeight: size.height,
        maxWidth: size.width,
        minHeight: size.height,
        minWidth: size.width,
      );

  /// Creates constraints that require the given [width] and/or [height].
  const BoxConstraints.tightFor({int? height, int? width})
    : this(
        maxHeight: height ?? infinity,
        maxWidth: width ?? infinity,
        minHeight: height ?? 0,
        minWidth: width ?? 0,
      );

  /// The largest size that satisfies these constraints.
  Size get biggest => Size(constrainWidth(), constrainHeight());

  /// Whether there is an upper bound on the height.
  bool get hasBoundedHeight => maxHeight < infinity;

  /// Whether there is an upper bound on the width.
  bool get hasBoundedWidth => maxWidth < infinity;

  /// Whether there is only one valid height.
  bool get hasTightHeight => minHeight >= maxHeight;

  /// Whether there is only one valid width.
  bool get hasTightWidth => minWidth >= maxWidth;

  @override
  int get hashCode => Object.hash(minWidth, maxWidth, minHeight, maxHeight);

  /// Whether the constraints are well-ordered and non-negative.
  bool get isNormalized =>
      minWidth >= 0 &&
      minWidth <= maxWidth &&
      minHeight >= 0 &&
      minHeight <= maxHeight;

  /// Whether both width and height are tightly constrained.
  bool get isTight => hasTightWidth && hasTightHeight;

  /// The smallest size that satisfies these constraints.
  Size get smallest => Size(constrainWidth(0), constrainHeight(0));

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BoxConstraints &&
          minWidth == other.minWidth &&
          maxWidth == other.maxWidth &&
          minHeight == other.minHeight &&
          maxHeight == other.maxHeight;

  /// Returns the [size] clamped to satisfy these constraints.
  Size constrain(Size size) =>
      Size(constrainWidth(size.width), constrainHeight(size.height));

  /// Returns the [height] clamped to satisfy these constraints.
  int constrainHeight([int height = infinity]) {
    if (height < minHeight) {
      return minHeight;
    }
    if (height > maxHeight) {
      return maxHeight;
    }
    return height;
  }

  /// Returns the [width] clamped to satisfy these constraints.
  int constrainWidth([int width = infinity]) {
    if (width < minWidth) {
      return minWidth;
    }
    if (width > maxWidth) {
      return maxWidth;
    }
    return width;
  }

  /// Returns a copy of these constraints with the given fields replaced.
  BoxConstraints copyWith({
    int? maxHeight,
    int? maxWidth,
    int? minHeight,
    int? minWidth,
  }) {
    return BoxConstraints(
      maxHeight: maxHeight ?? this.maxHeight,
      maxWidth: maxWidth ?? this.maxWidth,
      minHeight: minHeight ?? this.minHeight,
      minWidth: minWidth ?? this.minWidth,
    );
  }

  /// Returns new constraints reduced by [edges].
  BoxConstraints deflate(EdgeInsets edges) {
    final horizontal = edges.horizontal;
    final vertical = edges.vertical;
    final deflatedMinWidth = (minWidth - horizontal).clamp(0, infinity);
    final deflatedMaxWidth = hasBoundedWidth
        ? (maxWidth - horizontal).clamp(deflatedMinWidth, infinity)
        : infinity;
    final deflatedMinHeight = (minHeight - vertical).clamp(0, infinity);
    final deflatedMaxHeight = hasBoundedHeight
        ? (maxHeight - vertical).clamp(deflatedMinHeight, infinity)
        : infinity;
    return BoxConstraints(
      maxHeight: deflatedMaxHeight,
      maxWidth: deflatedMaxWidth,
      minHeight: deflatedMinHeight,
      minWidth: deflatedMinWidth,
    );
  }

  /// Returns new constraints that respect both `this` and [constraints].
  BoxConstraints enforce(BoxConstraints constraints) {
    final newMinWidth = minWidth.clamp(
      constraints.minWidth,
      constraints.maxWidth,
    );
    final newMaxWidth = maxWidth.clamp(
      constraints.minWidth,
      constraints.maxWidth,
    );
    final newMinHeight = minHeight.clamp(
      constraints.minHeight,
      constraints.maxHeight,
    );
    final newMaxHeight = maxHeight.clamp(
      constraints.minHeight,
      constraints.maxHeight,
    );
    return BoxConstraints(
      maxHeight: newMaxHeight < newMinHeight ? newMinHeight : newMaxHeight,
      maxWidth: newMaxWidth < newMinWidth ? newMinWidth : newMaxWidth,
      minHeight: newMinHeight,
      minWidth: newMinWidth,
    );
  }

  /// Returns new constraints with minimum bounds removed.
  BoxConstraints loosen() =>
      BoxConstraints(maxHeight: maxHeight, maxWidth: maxWidth);

  /// Returns new constraints tightened to [width] and/or [height], clamped to `this`.
  BoxConstraints tighten({int? height, int? width}) {
    return BoxConstraints(
      maxHeight: height == null
          ? maxHeight
          : height.clamp(minHeight, maxHeight),
      maxWidth: width == null ? maxWidth : width.clamp(minWidth, maxWidth),
      minHeight: height == null
          ? minHeight
          : height.clamp(minHeight, maxHeight),
      minWidth: width == null ? minWidth : width.clamp(minWidth, maxWidth),
    );
  }

  @override
  String toString() {
    if (isTight) {
      return 'BoxConstraints.tight(${smallest.width}x${smallest.height})';
    }
    final w = hasBoundedWidth ? '$minWidth..$maxWidth' : '$minWidth..∞';
    final h = hasBoundedHeight ? '$minHeight..$maxHeight' : '$minHeight..∞';
    return 'BoxConstraints(w=$w, h=$h)';
  }
}
