import 'dart:ui' show TextDirection;

import 'package:flutter/foundation.dart';

import 'receipt_node.dart';
import 'receipt_node_type.dart';

/// Label-and-value summary row for totals, taxes, discounts, and payment lines.
@immutable
class ReceiptKeyValueNode extends ReceiptNode {
  /// Creates a direction-aware key/value summary row.
  const ReceiptKeyValueNode({
    required this.label,
    required this.value,
    this.direction,
    this.labelFlex = 6,
    this.valueFlex = 4,
    this.fontSizeDelta = 0.0,
    this.bold = false,
    this.inverted = false,
    this.dottedLeader = false,
    this.verticalPaddingPx = 2.0,
  }) : assert(labelFlex > 0, 'labelFlex must be positive.'),
       assert(valueFlex > 0, 'valueFlex must be positive.');

  /// Deserializes a [ReceiptKeyValueNode] from a JSON map.
  factory ReceiptKeyValueNode.fromJson(Map<String, Object?> json) {
    final dirRaw = json['direction']?.toString();
    final direction = switch (dirRaw) {
      'ltr' => TextDirection.ltr,
      'rtl' => TextDirection.rtl,
      _ => null,
    };
    final labelFlex = (json['labelFlex'] as num?)?.toInt() ?? 6;
    final valueFlex = (json['valueFlex'] as num?)?.toInt() ?? 4;
    return ReceiptKeyValueNode(
      label: json['label']?.toString() ?? '',
      value: json['value']?.toString() ?? '',
      direction: direction,
      labelFlex: labelFlex > 0 ? labelFlex : 6,
      valueFlex: valueFlex > 0 ? valueFlex : 4,
      fontSizeDelta: (json['fontSizeDelta'] as num?)?.toDouble() ?? 0.0,
      bold: json['bold'] as bool? ?? false,
      inverted: json['inverted'] as bool? ?? false,
      dottedLeader: json['dottedLeader'] as bool? ?? false,
      verticalPaddingPx: (json['verticalPaddingPx'] as num?)?.toDouble() ?? 2.0,
    );
  }

  /// Descriptive label positioned at the start edge (`left` in `LTR`, `right` in `RTL`).
  final String label;

  /// Formatted value positioned at the opposite end edge.
  final String value;

  /// Explicit row layout direction (`ltr` places label left and value right;
  /// `rtl` places label right and value left).
  final TextDirection? direction;

  /// Relative width weight allocated to [label].
  final int labelFlex;

  /// Relative width weight allocated to [value].
  final int valueFlex;

  /// Additive pixel delta applied to `ReceiptStyle.baseFontSize`.
  final double fontSizeDelta;

  /// Whether both [label] and [value] render in bold weight.
  final bool bold;

  /// Whether the row renders white text over a solid black highlight band.
  final bool inverted;

  /// Whether a fine dotted leader connects single-line [label] and [value].
  final bool dottedLeader;

  /// Top and bottom padding in pixels.
  final double verticalPaddingPx;

  @override
  ReceiptNodeType get type => ReceiptNodeType.keyValue;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type.name,
    'label': label,
    'value': value,
    if (direction != null) 'direction': direction!.name,
    'labelFlex': labelFlex,
    'valueFlex': valueFlex,
    if (fontSizeDelta != 0.0) 'fontSizeDelta': fontSizeDelta,
    if (bold) 'bold': bold,
    if (inverted) 'inverted': inverted,
    if (dottedLeader) 'dottedLeader': dottedLeader,
    'verticalPaddingPx': verticalPaddingPx,
  };
}
