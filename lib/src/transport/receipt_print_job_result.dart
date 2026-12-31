import 'package:flutter/foundation.dart';

import '../raster/receipt_render_result.dart';

/// Telemetry snapshot returned after rendering and transmitting a thermal print
/// job.
@immutable
class ReceiptPrintJobResult {
  /// Creates an immutable print job telemetry snapshot.
  const ReceiptPrintJobResult({
    required this.transportId,
    required this.bytesSent,
    required this.framesSent,
    required this.bandCount,
    required this.elapsed,
    required this.usedFallback,
    required this.renderResult,
  });

  /// Identifier of the transport that completed the print job.
  final String transportId;

  /// Total `ESC/POS` bytes transmitted.
  final int bytesSent;

  /// Total MTU frames written to the transport.
  final int framesSent;

  /// Number of `GS v 0` / feed raster bands compiled.
  final int bandCount;

  /// End-to-end render and transmission duration.
  final Duration elapsed;

  /// Whether the spooler failed over from the primary to the fallback transport.
  final bool usedFallback;

  /// Rendered canvas, 1-bit raster, and `ESC/POS` bytes used for this job.
  final ReceiptRenderResult renderResult;
}
