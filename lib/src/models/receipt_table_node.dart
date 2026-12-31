import 'dart:ui' show TextDirection;

import 'package:flutter/foundation.dart';

import 'receipt_node.dart';
import 'receipt_node_type.dart';
import 'receipt_table_row.dart';

/// Multi-column receipt table with per-column flex weights and automatic cell
/// wrapping.
@immutable
class ReceiptTableNode extends ReceiptNode {
  /// Creates a multi-column receipt table.
  const ReceiptTableNode({
    required this.rows,
    this.columnFlexes,
    this.direction,
    this.showOuterBorder = false,
  });

  /// Deserializes a [ReceiptTableNode] from a JSON map.
  factory ReceiptTableNode.fromJson(Map<String, Object?> json) {
    final rawRows = json['rows'];
    final rows = rawRows is List
        ? rawRows
              .whereType<Map<Object?, Object?>>()
              .map(
                (item) => ReceiptTableRow.fromJson(
                  item.map((k, v) => MapEntry(k.toString(), v)),
                ),
              )
              .toList(growable: false)
        : const <ReceiptTableRow>[];
    final rawFlexes = json['columnFlexes'];
    final columnFlexes = rawFlexes is List
        ? rawFlexes
              .whereType<num>()
              .map((n) => n.toInt() > 0 ? n.toInt() : 1)
              .toList(growable: false)
        : null;
    final dirRaw = json['direction']?.toString();
    final direction = switch (dirRaw) {
      'ltr' => TextDirection.ltr,
      'rtl' => TextDirection.rtl,
      _ => null,
    };
    return ReceiptTableNode(
      rows: rows,
      columnFlexes: columnFlexes,
      direction: direction,
      showOuterBorder: json['showOuterBorder'] as bool? ?? false,
    );
  }

  /// Ordered header and body rows of the table.
  final List<ReceiptTableRow> rows;

  /// Optional column flex overrides; when `null`, each cell's `flex` is used.
  final List<int>? columnFlexes;

  /// Column ordering direction (`ltr` left-to-right, `rtl` right-to-left).
  final TextDirection? direction;

  /// Whether a crisp 1-pixel frame is drawn around the entire table.
  final bool showOuterBorder;

  @override
  ReceiptNodeType get type => ReceiptNodeType.table;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type.name,
    'rows': rows.map((row) => row.toJson()).toList(growable: false),
    if (columnFlexes != null) 'columnFlexes': columnFlexes,
    if (direction != null) 'direction': direction!.name,
    if (showOuterBorder) 'showOuterBorder': showOuterBorder,
  };
}
