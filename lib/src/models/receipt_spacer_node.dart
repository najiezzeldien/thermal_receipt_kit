import 'package:flutter/foundation.dart';

import 'receipt_node.dart';
import 'receipt_node_type.dart';

/// Explicit vertical whitespace gap between receipt elements.
@immutable
class ReceiptSpacerNode extends ReceiptNode {
  /// Creates a vertical spacer of [heightPx] pixels (`0.0..maxHeightPx`).
  ///
  /// Throws a [RangeError] if [heightPx] is negative, non-finite, or exceeds
  /// [maxHeightPx].
  factory ReceiptSpacerNode(double heightPx) {
    if (!heightPx.isFinite || heightPx < 0.0 || heightPx > maxHeightPx) {
      throw RangeError(
        'ReceiptSpacerNode.heightPx ($heightPx) must be finite and within '
        '0.0..$maxHeightPx.',
      );
    }
    return ReceiptSpacerNode._(heightPx);
  }

  const ReceiptSpacerNode._(this.heightPx);

  /// Deserializes a [ReceiptSpacerNode] from a JSON map.
  factory ReceiptSpacerNode.fromJson(Map<String, Object?> json) {
    final raw = (json['heightPx'] as num?)?.toDouble() ?? 8.0;
    final safe = raw.isFinite ? raw.clamp(0.0, maxHeightPx) : 8.0;
    return ReceiptSpacerNode._(safe);
  }

  /// Upper bound on a single spacer's height (`4096.0 px`) to prevent unbounded
  /// raster allocations from malformed inputs.
  static const double maxHeightPx = 4096.0;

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
