import 'package:flutter/foundation.dart';

import 'receipt_divider_style.dart';
import 'receipt_node.dart';
import 'receipt_node_type.dart';

/// Crisp pixel-aligned horizontal rule separating receipt sections.
@immutable
class ReceiptDividerNode extends ReceiptNode {
  /// Creates a horizontal divider node.
  const ReceiptDividerNode({
    this.style = ReceiptDividerStyle.solid,
    this.thicknessPx = 2.0,
    this.verticalMarginPx = 6.0,
  }) : assert(thicknessPx > 0.0, 'thicknessPx must be positive.'),
       assert(verticalMarginPx >= 0.0, 'verticalMarginPx cannot be negative.');

  /// Deserializes a [ReceiptDividerNode] from a JSON map.
  factory ReceiptDividerNode.fromJson(Map<String, Object?> json) {
    final styleRaw = json['style']?.toString();
    final style = ReceiptDividerStyle.values.firstWhere(
      (value) => value.name == styleRaw,
      orElse: () => ReceiptDividerStyle.solid,
    );
    final thickness = (json['thicknessPx'] as num?)?.toDouble() ?? 2.0;
    final margin = (json['verticalMarginPx'] as num?)?.toDouble() ?? 6.0;
    return ReceiptDividerNode(
      style: style,
      thicknessPx: thickness > 0.0 ? thickness : 2.0,
      verticalMarginPx: margin >= 0.0 ? margin : 6.0,
    );
  }

  /// Visual pattern of the horizontal rule.
  final ReceiptDividerStyle style;

  /// Stroke thickness in pixels.
  final double thicknessPx;

  /// Whitespace above and below the rule in pixels.
  final double verticalMarginPx;

  @override
  ReceiptNodeType get type => ReceiptNodeType.divider;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type.name,
    'style': style.name,
    'thicknessPx': thicknessPx,
    'verticalMarginPx': verticalMarginPx,
  };
}
