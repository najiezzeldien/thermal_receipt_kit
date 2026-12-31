import 'package:flutter/foundation.dart';

import 'receipt_barcode_node.dart';
import 'receipt_bidi_row_node.dart';
import 'receipt_divider_node.dart';
import 'receipt_image_node.dart';
import 'receipt_key_value_node.dart';
import 'receipt_node_type.dart';
import 'receipt_qr_node.dart';
import 'receipt_spacer_node.dart';
import 'receipt_table_node.dart';
import 'receipt_text_node.dart';

/// Base immutable layout element inside a declarative receipt document.
@immutable
abstract class ReceiptNode {
  /// Creates a receipt layout node.
  const ReceiptNode();

  /// Deserializes a concrete [ReceiptNode] from a JSON map based on its
  /// `'type'` discriminator.
  ///
  /// Throws a [FormatException] when `'type'` is missing or unrecognized.
  factory ReceiptNode.fromJson(Map<String, Object?> json) {
    final rawType = json['type']?.toString();
    return switch (rawType) {
      'text' => ReceiptTextNode.fromJson(json),
      'bidiRow' => ReceiptBiDiRowNode.fromJson(json),
      'keyValue' => ReceiptKeyValueNode.fromJson(json),
      'table' => ReceiptTableNode.fromJson(json),
      'divider' => ReceiptDividerNode.fromJson(json),
      'spacer' => ReceiptSpacerNode.fromJson(json),
      'barcode' => ReceiptBarcodeNode.fromJson(json),
      'qr' => ReceiptQrNode.fromJson(json),
      'image' => ReceiptImageNode.fromJson(json),
      _ => throw FormatException('Unsupported ReceiptNode type: "$rawType".'),
    };
  }

  /// Discriminator kind of this node.
  ReceiptNodeType get type;

  /// Serializes this node to a JSON-compatible map.
  Map<String, Object?> toJson();
}
