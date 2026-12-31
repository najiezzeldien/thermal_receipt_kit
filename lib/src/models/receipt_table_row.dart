import 'package:flutter/foundation.dart';

import 'receipt_span.dart';

/// Single row inside a multi-column receipt table.
@immutable
class ReceiptTableRow {
  /// Creates a receipt table row containing [cells].
  const ReceiptTableRow({
    required this.cells,
    this.isHeader = false,
    this.inverted = false,
    this.showBottomBorder = false,
    this.verticalPaddingPx = 4.0,
  });

  /// Deserializes a [ReceiptTableRow] from a JSON map.
  factory ReceiptTableRow.fromJson(Map<String, Object?> json) {
    final rawCells = json['cells'];
    final cells = rawCells is List
        ? rawCells
              .whereType<Map<Object?, Object?>>()
              .map(
                (item) => ReceiptSpan.fromJson(
                  item.map((k, v) => MapEntry(k.toString(), v)),
                ),
              )
              .toList(growable: false)
        : const <ReceiptSpan>[];
    return ReceiptTableRow(
      cells: cells,
      isHeader: json['isHeader'] as bool? ?? false,
      inverted: json['inverted'] as bool? ?? false,
      showBottomBorder: json['showBottomBorder'] as bool? ?? false,
      verticalPaddingPx: (json['verticalPaddingPx'] as num?)?.toDouble() ?? 4.0,
    );
  }

  /// Ordered cells matching the table's column layout.
  final List<ReceiptSpan> cells;

  /// Whether this row is a table header row (defaults to bold text).
  final bool isHeader;

  /// Whether this row renders white text over a solid black thermal band.
  final bool inverted;

  /// Whether a crisp 1-pixel rule is drawn beneath this row.
  final bool showBottomBorder;

  /// Top and bottom cell padding in pixels.
  final double verticalPaddingPx;

  /// Serializes this row to a JSON map.
  Map<String, Object?> toJson() => <String, Object?>{
    'cells': cells.map((cell) => cell.toJson()).toList(growable: false),
    if (isHeader) 'isHeader': isHeader,
    if (inverted) 'inverted': inverted,
    if (showBottomBorder) 'showBottomBorder': showBottomBorder,
    'verticalPaddingPx': verticalPaddingPx,
  };
}
