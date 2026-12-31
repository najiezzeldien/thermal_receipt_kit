import 'dart:ui' show TextDirection;

import 'package:flutter/foundation.dart';

import 'receipt_node.dart';
import 'receipt_node_type.dart';
import 'receipt_text_align.dart';

/// Single-block text or inverted banner node with automatic script-aware
/// `LTR`/`RTL` shaping.
@immutable
class ReceiptTextNode extends ReceiptNode {
  /// Creates a text or inverted badge node.
  const ReceiptTextNode(
    this.text, {
    this.direction,
    this.align = ReceiptTextAlign.start,
    this.fontSizeDelta = 0.0,
    this.bold = false,
    this.underline = false,
    this.inverted = false,
    this.maxLines,
    this.verticalPaddingPx = 2.0,
  });

  /// Deserializes a [ReceiptTextNode] from a JSON map.
  factory ReceiptTextNode.fromJson(Map<String, Object?> json) {
    final dirRaw = json['direction']?.toString();
    final direction = switch (dirRaw) {
      'ltr' => TextDirection.ltr,
      'rtl' => TextDirection.rtl,
      _ => null,
    };
    final alignRaw = json['align']?.toString();
    final align = ReceiptTextAlign.values.firstWhere(
      (value) => value.name == alignRaw,
      orElse: () => ReceiptTextAlign.start,
    );
    final rawMaxLines = (json['maxLines'] as num?)?.toInt();
    final safeMaxLines = rawMaxLines != null && rawMaxLines > 0
        ? rawMaxLines
        : null;
    final rawPad = (json['verticalPaddingPx'] as num?)?.toDouble() ?? 2.0;
    final safePad = rawPad.isFinite ? rawPad.clamp(0.0, 256.0) : 2.0;
    return ReceiptTextNode(
      json['text']?.toString() ?? '',
      direction: direction,
      align: align,
      fontSizeDelta: (json['fontSizeDelta'] as num?)?.toDouble() ?? 0.0,
      bold: json['bold'] as bool? ?? false,
      underline: json['underline'] as bool? ?? false,
      inverted: json['inverted'] as bool? ?? false,
      maxLines: safeMaxLines,
      verticalPaddingPx: safePad,
    );
  }

  /// Paragraph text to shape and paint.
  final String text;

  /// Explicit paragraph direction, or `null` to auto-detect from the first
  /// strong directional character.
  final TextDirection? direction;

  /// Horizontal alignment across the printable content width.
  final ReceiptTextAlign align;

  /// Additive pixel delta applied to `ReceiptStyle.baseFontSize`.
  final double fontSizeDelta;

  /// Whether the paragraph renders in bold weight.
  final bool bold;

  /// Whether an underline is drawn under the text.
  final bool underline;

  /// Whether the block renders white glyphs inside a solid black rounded badge.
  final bool inverted;

  /// Optional maximum line count before truncation.
  final int? maxLines;

  /// Top and bottom padding in pixels (expanded automatically when [inverted]).
  final double verticalPaddingPx;

  @override
  ReceiptNodeType get type => ReceiptNodeType.text;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type.name,
    'text': text,
    if (direction != null) 'direction': direction!.name,
    'align': align.name,
    if (fontSizeDelta != 0.0) 'fontSizeDelta': fontSizeDelta,
    if (bold) 'bold': bold,
    if (underline) 'underline': underline,
    if (inverted) 'inverted': inverted,
    if (maxLines != null) 'maxLines': maxLines,
    'verticalPaddingPx': verticalPaddingPx,
  };
}
