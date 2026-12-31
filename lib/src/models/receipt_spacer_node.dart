import 'package:flutter/foundation.dart';

import 'receipt_node.dart';
import 'receipt_node_type.dart';

/// Explicit vertical whitespace gap between receipt elements.
@immutable
class ReceiptSpacerNode extends ReceiptNode {
  /// Creates a vertical spacer of [heightPx] pixels.
  const ReceiptSpacerNode(this.heightPx)
    : assert(heightPx >= 0.0, 'heightPx cannot be negative.');

  /// Deserializes a [ReceiptSpacerNode] from a JSON map.
  factory ReceiptSpacerNode.fromJson(Map<String, Object?> json) {
    final height = (json['heightPx'] as num?)?.toDouble() ?? 8.0;
    return ReceiptSpacerNode(height >= 0.0 ? height : 0.0);
  }

  /// Vertical height in pixels.
  final double heightPx;

  @override
  ReceiptNodeType get type => ReceiptNodeType.spacer;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type.name,
    'heightPx': heightPx,
  };
}
