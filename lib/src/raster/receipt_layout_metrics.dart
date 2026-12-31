import 'package:flutter/foundation.dart';

/// Measured pixel geometry produced during the layout pass of a receipt.
@immutable
class ReceiptLayoutMetrics {
  /// Creates immutable layout metrics for a measured receipt canvas.
  const ReceiptLayoutMetrics({
    required this.widthPx,
    required this.heightPx,
    required this.nodeTopOffsetsPx,
  });

  /// Total canvas width in integer thermal pixels (matches `PaperRollSpec.printableWidthPx`).
  final int widthPx;

  /// Total measured canvas height in integer thermal pixels.
  final int heightPx;

  /// Top `Y` offset in pixels for each corresponding `ReceiptNode` in the document.
  final List<double> nodeTopOffsetsPx;
}
