import 'dart:ui' show TextDirection;

import 'package:flutter/foundation.dart';

import 'receipt_text_align.dart';

/// Column or table cell text descriptor with independent [TextDirection], flex
/// weight, alignment, and emphasis.
@immutable
class ReceiptSpan {
  /// Creates a styled column or cell span.
  const ReceiptSpan(
    this.text, {
    this.direction,
    this.align = ReceiptTextAlign.start,
    this.flex = 1,
    this.fontSizeDelta = 0.0,
    this.bold = false,
    this.underline = false,
  }) : assert(flex > 0, 'flex must be positive.');

  /// Deserializes a [ReceiptSpan] from a JSON map.
  factory ReceiptSpan.fromJson(Map<String, Object?> json) {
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
    final flexValue = (json['flex'] as num?)?.toInt() ?? 1;
    return ReceiptSpan(
      json['text']?.toString() ?? '',
      direction: direction,
      align: align,
      flex: flexValue > 0 ? flexValue : 1,
      fontSizeDelta: (json['fontSizeDelta'] as num?)?.toDouble() ?? 0.0,
      bold: json['bold'] as bool? ?? false,
      underline: json['underline'] as bool? ?? false,
    );
  }

  /// Text content of this cell or column.
  final String text;

  /// Explicit text direction (`ltr` or `rtl`), or `null` to auto-detect from
  /// script characters / document default.
  final TextDirection? direction;

  /// Horizontal alignment inside the column slot.
  final ReceiptTextAlign align;

  /// Relative width weight within a multi-column row.
  final int flex;

  /// Additive delta applied to the document's `baseFontSize`.
  final double fontSizeDelta;

  /// Whether this span renders with bold stroke weight.
  final bool bold;

  /// Whether this span draws an underline beneath its glyphs.
  final bool underline;

  /// Serializes this span to a JSON map.
  Map<String, Object?> toJson() => <String, Object?>{
    'text': text,
    if (direction != null) 'direction': direction!.name,
    'align': align.name,
    'flex': flex,
    if (fontSizeDelta != 0.0) 'fontSizeDelta': fontSizeDelta,
    if (bold) 'bold': bold,
    if (underline) 'underline': underline,
  };
}
