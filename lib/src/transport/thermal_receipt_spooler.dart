import 'dart:typed_data';

import '../escpos/esc_pos_print_options.dart';
import '../models/receipt_document.dart';
import '../raster/receipt_canvas_renderer.dart';
import 'receipt_print_job_result.dart';
import 'thermal_printer_transport.dart';

/// Orchestrates receipt canvas rendering, chunked `ESC/POS` encoding, and
/// automatic failover from a [primaryTransport] to an optional
/// [fallbackTransport].
class ThermalReceiptSpooler {
  /// Creates a print spooler bound to [primaryTransport] and an optional
  /// [fallbackTransport].
  ThermalReceiptSpooler({
    required this.primaryTransport,
    this.fallbackTransport,
    this.renderer = const ReceiptCanvasRenderer(),
    this.disconnectAfterJob = false,
  });

  /// Primary printer endpoint (for example LAN `TCP 9100` cashier printer).
  final ThermalPrinterTransport primaryTransport;

  /// Optional backup printer endpoint (for example Bluetooth handheld printer)
  /// used automatically if [primaryTransport] throws an I/O exception.
  final ThermalPrinterTransport? fallbackTransport;

  /// Canvas layout and rasterization engine.
  final ReceiptCanvasRenderer renderer;

  /// Whether transports are disconnected immediately after each print job.
  final bool disconnectAfterJob;

  /// Renders [document] with [options] and transmits the resulting `ESC/POS`
  /// payload, automatically failing over to [fallbackTransport] if
  /// [primaryTransport] fails.
  Future<ReceiptPrintJobResult> printDocument(
    ReceiptDocument document, {
    EscPosPrintOptions options = const EscPosPrintOptions(),
  }) async {
    final watch = Stopwatch()..start();
    final rendered = await renderer.render(document, options: options);

    try {
      final frames = await _transmit(
        primaryTransport,
        rendered.escPosBytes,
        options,
      );
      watch.stop();
      return ReceiptPrintJobResult(
        transportId: primaryTransport.id,
        bytesSent: rendered.escPosBytes.length,
        framesSent: frames,
        bandCount: rendered.bandCount,
        elapsed: watch.elapsed,
        usedFallback: false,
        renderResult: rendered,
      );
    } on Object {
      final backup = fallbackTransport;
      if (backup == null) rethrow;
      final frames = await _transmit(backup, rendered.escPosBytes, options);
      watch.stop();
      return ReceiptPrintJobResult(
        transportId: backup.id,
        bytesSent: rendered.escPosBytes.length,
        framesSent: frames,
        bandCount: rendered.bandCount,
        elapsed: watch.elapsed,
        usedFallback: true,
        renderResult: rendered,
      );
    }
  }

  Future<int> _transmit(
    ThermalPrinterTransport transport,
    Uint8List bytes,
    EscPosPrintOptions options,
  ) async {
    await transport.connect();
    var succeeded = false;
    try {
      final sentFrames = await transport.sendBytes(
        bytes,
        mtuBytes: options.transportMtuBytes,
        interFrameDelay: options.interFrameDelay,
      );
      succeeded = true;
      return sentFrames;
    } finally {
      if (!succeeded || disconnectAfterJob) {
        try {
          await transport.disconnect();
        } on Object {
          // Preserve primary transmission result or original I/O exception.
        }
      }
    }
  }
}
