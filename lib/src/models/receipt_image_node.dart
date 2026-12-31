import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'receipt_node.dart';
import 'receipt_node_type.dart';
import 'receipt_text_align.dart';

/// Embedded raw RGBA graphic node for store logos, tax stamps, and customer
/// signatures.
@immutable
class ReceiptImageNode extends ReceiptNode {
  /// Creates an image node from 8-bit straight-alpha [rgbaBytes] of length
  /// `width * height * 4`.
  ///
  /// Throws a [RangeError] if [width] or [height] is outside
  /// `1..maxDimensionPx`, or an [ArgumentError] if [rgbaBytes] length does not
  /// match `width * height * 4`.
  factory ReceiptImageNode({
    required int width,
    required int height,
    required Uint8List rgbaBytes,
    int? targetWidthPx,
    ReceiptTextAlign align = ReceiptTextAlign.center,
  }) {
    if (width <= 0 || width > maxDimensionPx) {
      throw RangeError.range(width, 1, maxDimensionPx, 'width');
    }
    if (height <= 0 || height > maxDimensionPx) {
      throw RangeError.range(height, 1, maxDimensionPx, 'height');
    }
    if (targetWidthPx != null &&
        (targetWidthPx <= 0 || targetWidthPx > maxDimensionPx)) {
      throw RangeError.range(targetWidthPx, 1, maxDimensionPx, 'targetWidthPx');
    }
    final expectedLength = width * height * 4;
    if (rgbaBytes.length != expectedLength) {
      throw ArgumentError(
        'Expected $expectedLength RGBA bytes for ${width}x$height image, '
        'got ${rgbaBytes.length}.',
      );
    }
    return ReceiptImageNode._(
      width: width,
      height: height,
      rgbaBytes: rgbaBytes,
      targetWidthPx: targetWidthPx,
      align: align,
    );
  }

  const ReceiptImageNode._({
    required this.width,
    required this.height,
    required this.rgbaBytes,
    required this.targetWidthPx,
    required this.align,
  });

  /// Deserializes a [ReceiptImageNode] from a JSON map containing Base64-encoded
  /// `'rgbaBase64'` pixel bytes.
  factory ReceiptImageNode.fromJson(Map<String, Object?> json) {
    final width = (json['width'] as num?)?.toInt() ?? 0;
    final height = (json['height'] as num?)?.toInt() ?? 0;
    if (width <= 0 || width > maxDimensionPx) {
      throw RangeError.range(width, 1, maxDimensionPx, 'width');
    }
    if (height <= 0 || height > maxDimensionPx) {
      throw RangeError.range(height, 1, maxDimensionPx, 'height');
    }
    final rawBase64 = json['rgbaBase64']?.toString() ?? '';
    final bytes = base64Decode(rawBase64);
    final alignRaw = json['align']?.toString();
    final align = ReceiptTextAlign.values.firstWhere(
      (value) => value.name == alignRaw,
      orElse: () => ReceiptTextAlign.center,
    );
    final targetW = (json['targetWidthPx'] as num?)?.toInt();
    return ReceiptImageNode(
      width: width,
      height: height,
      rgbaBytes: bytes,
      targetWidthPx: targetW?.clamp(1, maxDimensionPx),
      align: align,
    );
  }

  /// Maximum allowed width or height in pixels (`4096`) to prevent untrusted
  /// JSON payloads from exhausting heap or GPU texture memory.
  static const int maxDimensionPx = 4096;

  /// Source pixel width.
  final int width;

  /// Source pixel height.
  final int height;

  /// Raw 8-bit `R, G, B, A` pixel buffer (`width * height * 4` bytes).
  final Uint8List rgbaBytes;

  /// Optional scaled target width in thermal pixels (clamped to content width).
  final int? targetWidthPx;

  /// Horizontal alignment on the receipt roll.
  final ReceiptTextAlign align;

  @override
  ReceiptNodeType get type => ReceiptNodeType.image;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type.name,
    'width': width,
    'height': height,
    'rgbaBase64': base64Encode(rgbaBytes),
    if (targetWidthPx != null) 'targetWidthPx': targetWidthPx,
    'align': align.name,
  };
}
