import 'package:flutter/foundation.dart';

import 'receipt_barcode_symbology.dart';
import 'receipt_node.dart';
import 'receipt_node_type.dart';
import 'receipt_text_align.dart';

/// Pixel-snapped 1D linear barcode node (`Code 128`, `EAN-13`, or `EAN-8`).
@immutable
class ReceiptBarcodeNode extends ReceiptNode {
  /// Creates a 1D linear barcode node.
  const ReceiptBarcodeNode({
    required this.data,
    this.symbology = ReceiptBarcodeSymbology.code128,
    this.heightPx = 64,
    this.moduleWidthPx = 2,
    this.showText = true,
    this.align = ReceiptTextAlign.center,
  }) : assert(heightPx >= 16, 'heightPx must be at least 16.'),
       assert(moduleWidthPx >= 1, 'moduleWidthPx must be at least 1.');

  /// Deserializes a [ReceiptBarcodeNode] from a JSON map.
  factory ReceiptBarcodeNode.fromJson(Map<String, Object?> json) {
    final symRaw = json['symbology']?.toString();
    final symbology = ReceiptBarcodeSymbology.values.firstWhere(
      (value) => value.name == symRaw,
      orElse: () => ReceiptBarcodeSymbology.code128,
    );
    final alignRaw = json['align']?.toString();
    final align = ReceiptTextAlign.values.firstWhere(
      (value) => value.name == alignRaw,
      orElse: () => ReceiptTextAlign.center,
    );
    final height = (json['heightPx'] as num?)?.toInt() ?? 64;
    final moduleWidth = (json['moduleWidthPx'] as num?)?.toInt() ?? 2;
    return ReceiptBarcodeNode(
      data: json['data']?.toString() ?? '',
      symbology: symbology,
      heightPx: height >= 16 ? height : 64,
      moduleWidthPx: moduleWidth >= 1 ? moduleWidth : 2,
      showText: json['showText'] as bool? ?? true,
      align: align,
    );
  }

  /// Payload string encoded into the barcode bars.
  final String data;

  /// Linear barcode symbology standard.
  final ReceiptBarcodeSymbology symbology;

  /// Bar height in integer thermal pixels.
  final int heightPx;

  /// Preferred narrowest bar module width in integer pixels (auto-clamped if
  /// the encoded symbol exceeds the paper's printable width).
  final int moduleWidthPx;

  /// Whether human-readable Western text is printed beneath the bars.
  final bool showText;

  /// Horizontal alignment of the barcode block on the receipt.
  final ReceiptTextAlign align;

  @override
  ReceiptNodeType get type => ReceiptNodeType.barcode;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type.name,
    'data': data,
    'symbology': symbology.name,
    'heightPx': heightPx,
    'moduleWidthPx': moduleWidthPx,
    'showText': showText,
    'align': align.name,
  };
}
