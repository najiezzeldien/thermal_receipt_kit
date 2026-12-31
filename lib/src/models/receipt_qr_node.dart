import 'package:flutter/foundation.dart';

import 'receipt_node.dart';
import 'receipt_node_type.dart';
import 'receipt_qr_error_correction.dart';
import 'receipt_text_align.dart';

/// Pixel-snapped ISO/IEC 18004 2D QR code node for URLs, payment links, and
/// UTF-8 TLV Base64 e-invoice payloads.
@immutable
class ReceiptQrNode extends ReceiptNode {
  /// Creates a 2D QR code node.
  const ReceiptQrNode({
    required this.data,
    this.errorCorrection = ReceiptQrErrorCorrection.medium,
    this.moduleSizePx = 5,
    this.quietZoneModules = 2,
    this.align = ReceiptTextAlign.center,
    this.caption,
  }) : assert(moduleSizePx >= 2, 'moduleSizePx must be at least 2.'),
       assert(quietZoneModules >= 0, 'quietZoneModules cannot be negative.');

  /// Deserializes a [ReceiptQrNode] from a JSON map.
  factory ReceiptQrNode.fromJson(Map<String, Object?> json) {
    final eccRaw = json['errorCorrection']?.toString();
    final ecc = ReceiptQrErrorCorrection.values.firstWhere(
      (value) => value.name == eccRaw,
      orElse: () => ReceiptQrErrorCorrection.medium,
    );
    final alignRaw = json['align']?.toString();
    final align = ReceiptTextAlign.values.firstWhere(
      (value) => value.name == alignRaw,
      orElse: () => ReceiptTextAlign.center,
    );
    final modSize = (json['moduleSizePx'] as num?)?.toInt() ?? 5;
    final quiet = (json['quietZoneModules'] as num?)?.toInt() ?? 2;
    return ReceiptQrNode(
      data: json['data']?.toString() ?? '',
      errorCorrection: ecc,
      moduleSizePx: modSize >= 2 ? modSize : 5,
      quietZoneModules: quiet >= 0 ? quiet : 2,
      align: align,
      caption: json['caption']?.toString(),
    );
  }

  /// UTF-8 payload string (such as a verification URL or Base64 TLV string).
  final String data;

  /// Reed-Solomon error correction level.
  final ReceiptQrErrorCorrection errorCorrection;

  /// Preferred integer pixel width/height of each QR dark/light module.
  final int moduleSizePx;

  /// White quiet-zone margin around the QR matrix measured in modules.
  final int quietZoneModules;

  /// Horizontal alignment of the QR code block on the paper roll.
  final ReceiptTextAlign align;

  /// Optional caption rendered centered beneath the QR code.
  final String? caption;

  @override
  ReceiptNodeType get type => ReceiptNodeType.qr;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type.name,
    'data': data,
    'errorCorrection': errorCorrection.name,
    'moduleSizePx': moduleSizePx,
    'quietZoneModules': quietZoneModules,
    'align': align.name,
    if (caption != null) 'caption': caption,
  };
}
