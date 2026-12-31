import 'dart:ui' show TextDirection;

import 'package:flutter/foundation.dart';

/// Typography and spacing defaults applied across a [ReceiptStyle]-configured
/// receipt document.
@immutable
class ReceiptStyle {
  /// Creates a receipt typography and spacing configuration.
  const ReceiptStyle({
    this.fontFamily,
    this.fontFamilyFallback = const <String>[],
    this.baseFontSize = 22.0,
    this.lineHeight = 1.28,
    this.defaultDirection = TextDirection.ltr,
    this.columnGapPx = 10.0,
    this.itemSpacingPx = 6.0,
    this.normalizeWesternDigits = true,
  }) : assert(baseFontSize >= 10.0, 'baseFontSize must be at least 10.0.'),
       assert(lineHeight >= 0.9, 'lineHeight must be at least 0.9.'),
       assert(columnGapPx >= 0.0, 'columnGapPx cannot be negative.'),
       assert(itemSpacingPx >= 0.0, 'itemSpacingPx cannot be negative.');

  /// Deserializes a [ReceiptStyle] from a JSON map.
  factory ReceiptStyle.fromJson(Map<String, Object?> json) {
    final fallbackRaw = json['fontFamilyFallback'];
    final fallback = fallbackRaw is List
        ? fallbackRaw.map((e) => e.toString()).toList(growable: false)
        : const <String>[];
    final dirName = json['defaultDirection']?.toString();
    final rawFontSize = (json['baseFontSize'] as num?)?.toDouble() ?? 22.0;
    final safeFontSize = rawFontSize.isFinite
        ? rawFontSize.clamp(10.0, 72.0)
        : 22.0;
    final rawLineHeight = (json['lineHeight'] as num?)?.toDouble() ?? 1.28;
    final safeLineHeight = rawLineHeight.isFinite
        ? rawLineHeight.clamp(0.9, 3.0)
        : 1.28;
    final rawColGap = (json['columnGapPx'] as num?)?.toDouble() ?? 10.0;
    final safeColGap = rawColGap.isFinite ? rawColGap.clamp(0.0, 128.0) : 10.0;
    final rawItemSpacing = (json['itemSpacingPx'] as num?)?.toDouble() ?? 6.0;
    final safeItemSpacing = rawItemSpacing.isFinite
        ? rawItemSpacing.clamp(0.0, 256.0)
        : 6.0;
    return ReceiptStyle(
      fontFamily: json['fontFamily']?.toString(),
      fontFamilyFallback: fallback,
      baseFontSize: safeFontSize,
      lineHeight: safeLineHeight,
      defaultDirection: dirName == 'rtl'
          ? TextDirection.rtl
          : TextDirection.ltr,
      columnGapPx: safeColGap,
      itemSpacingPx: safeItemSpacing,
      normalizeWesternDigits: json['normalizeWesternDigits'] as bool? ?? true,
    );
  }

  /// Primary font family name (or `null` for the platform/system font).
  final String? fontFamily;

  /// Ordered fallback font families for multilingual scripts (`Arabic`, `CJK`, `Devanagari`).
  final List<String> fontFamilyFallback;

  /// Base font size in pixels at `203 DPI` (`20..24` produces crisp thermal legibility).
  final double baseFontSize;

  /// Line height multiplier relative to the effective font size.
  final double lineHeight;

  /// Default paragraph direction when a node does not specify an explicit direction.
  final TextDirection defaultDirection;

  /// Horizontal pixel gap between columns in BiDi rows and tables.
  final double columnGapPx;

  /// Vertical pixel spacing inserted between consecutive receipt nodes.
  final double itemSpacingPx;

  /// Whether all rendered text automatically normalizes `٠-٩` / `۰-۹` digits to `0123456789`.
  final bool normalizeWesternDigits;

  /// Returns a copy of this style with the given fields replaced.
  ReceiptStyle copyWith({
    String? fontFamily,
    List<String>? fontFamilyFallback,
    double? baseFontSize,
    double? lineHeight,
    TextDirection? defaultDirection,
    double? columnGapPx,
    double? itemSpacingPx,
    bool? normalizeWesternDigits,
  }) => ReceiptStyle(
    fontFamily: fontFamily ?? this.fontFamily,
    fontFamilyFallback: fontFamilyFallback ?? this.fontFamilyFallback,
    baseFontSize: baseFontSize ?? this.baseFontSize,
    lineHeight: lineHeight ?? this.lineHeight,
    defaultDirection: defaultDirection ?? this.defaultDirection,
    columnGapPx: columnGapPx ?? this.columnGapPx,
    itemSpacingPx: itemSpacingPx ?? this.itemSpacingPx,
    normalizeWesternDigits:
        normalizeWesternDigits ?? this.normalizeWesternDigits,
  );

  /// Serializes this style configuration to a JSON map.
  Map<String, Object?> toJson() => <String, Object?>{
    if (fontFamily != null) 'fontFamily': fontFamily,
    if (fontFamilyFallback.isNotEmpty) 'fontFamilyFallback': fontFamilyFallback,
    'baseFontSize': baseFontSize,
    'lineHeight': lineHeight,
    'defaultDirection': defaultDirection.name,
    'columnGapPx': columnGapPx,
    'itemSpacingPx': itemSpacingPx,
    'normalizeWesternDigits': normalizeWesternDigits,
  };
}
