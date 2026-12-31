import 'dart:ui' show TextDirection;

import 'package:flutter/foundation.dart';

import 'receipt_node.dart';
import 'receipt_node_type.dart';
import 'receipt_span.dart';
import 'receipt_text_align.dart';

/// Dual-language or tri-column bidirectional row laying out an explicit left
/// (`LTR`), optional center, and right (`RTL`) column on the same horizontal
/// band without codepage or ligature corruption.
@immutable
class ReceiptBiDiRowNode extends ReceiptNode {
  /// Creates a dual-language or tri-column bidirectional row.
  const ReceiptBiDiRowNode({
    required this.left,
    required this.right,
    this.center,
    this.verticalPaddingPx = 2.0,
  });

  /// Creates a dual-language row from plain strings with sensible `LTR` (left),
  /// centered numeric/price, and `RTL` (right) defaults.
  factory ReceiptBiDiRowNode.simple({
    required String leftText,
    required String rightText,
    String? centerText,
    int leftFlex = 4,
    int centerFlex = 2,
    int rightFlex = 4,
    double fontSizeDelta = 0.0,
    bool bold = false,
  }) => ReceiptBiDiRowNode(
    left: ReceiptSpan(
      leftText,
      direction: TextDirection.ltr,
      align: ReceiptTextAlign.start,
      flex: leftFlex,
      fontSizeDelta: fontSizeDelta,
      bold: bold,
    ),
    center: centerText == null
        ? null
        : ReceiptSpan(
            centerText,
            direction: TextDirection.ltr,
            align: ReceiptTextAlign.center,
            flex: centerFlex,
            fontSizeDelta: fontSizeDelta,
            bold: bold,
          ),
    right: ReceiptSpan(
      rightText,
      direction: TextDirection.rtl,
      align: ReceiptTextAlign.start,
      flex: rightFlex,
      fontSizeDelta: fontSizeDelta,
      bold: bold,
    ),
  );

  /// Deserializes a [ReceiptBiDiRowNode] from a JSON map.
  factory ReceiptBiDiRowNode.fromJson(Map<String, Object?> json) {
    final leftRaw = json['left'];
    final centerRaw = json['center'];
    final rightRaw = json['right'];
    final left = leftRaw is Map<Object?, Object?>
        ? ReceiptSpan.fromJson(leftRaw.map((k, v) => MapEntry(k.toString(), v)))
        : ReceiptSpan(leftRaw?.toString() ?? '', direction: TextDirection.ltr);
    final center = centerRaw is Map<Object?, Object?>
        ? ReceiptSpan.fromJson(
            centerRaw.map((k, v) => MapEntry(k.toString(), v)),
          )
        : (centerRaw != null
              ? ReceiptSpan(
                  centerRaw.toString(),
                  direction: TextDirection.ltr,
                  align: ReceiptTextAlign.center,
                )
              : null);
    final right = rightRaw is Map<Object?, Object?>
        ? ReceiptSpan.fromJson(
            rightRaw.map((k, v) => MapEntry(k.toString(), v)),
          )
        : ReceiptSpan(rightRaw?.toString() ?? '', direction: TextDirection.rtl);
    return ReceiptBiDiRowNode(
      left: left,
      center: center,
      right: right,
      verticalPaddingPx: (json['verticalPaddingPx'] as num?)?.toDouble() ?? 2.0,
    );
  }

  /// Left physical column (typically English / `LTR`).
  final ReceiptSpan left;

  /// Optional center column (typically quantity or unit/line price).
  final ReceiptSpan? center;

  /// Right physical column (typically Arabic / `RTL`).
  final ReceiptSpan right;

  /// Top and bottom row padding in pixels.
  final double verticalPaddingPx;

  @override
  ReceiptNodeType get type => ReceiptNodeType.bidiRow;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type.name,
    'left': left.toJson(),
    if (center != null) 'center': center!.toJson(),
    'right': right.toJson(),
    'verticalPaddingPx': verticalPaddingPx,
  };
}
