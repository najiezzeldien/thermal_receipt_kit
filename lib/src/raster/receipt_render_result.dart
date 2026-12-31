import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import 'monochrome_raster.dart';
import 'receipt_layout_metrics.dart';
import 'rgba_bitmap.dart';

/// Complete output bundle from rendering a receipt onto a `dart:ui` canvas,
/// dithering to 1-bit monochrome, and compiling chunked `ESC/POS` bytes.
@immutable
class ReceiptRenderResult {
  /// Creates an immutable receipt render result bundle.
  const ReceiptRenderResult({
    required this.layoutMetrics,
    required this.rgbaBitmap,
    required this.monochromeRaster,
    required this.escPosBytes,
    required this.bandCount,
  });

  /// Measured pixel width, height, and per-node vertical offsets.
  final ReceiptLayoutMetrics layoutMetrics;

  /// Anti-aliased 8-bit `RGBA` canvas output before 1-bit halftoning.
  final RgbaBitmap rgbaBitmap;

  /// Packed 1-bit monochrome thermal dot bitmap (`1` = burned black dot).
  final MonochromeRaster monochromeRaster;

  /// Ready-to-transmit chunked `ESC/POS` byte stream.
  final Uint8List escPosBytes;

  /// Number of `GS v 0` / feed bands emitted into [escPosBytes].
  final int bandCount;

  /// Encodes either the simulated 1-bit thermal output (when
  /// [simulateThermalDots] is `true`) or the vector [rgbaBitmap] into a
  /// standalone `PNG` byte buffer.
  Future<Uint8List> toPngBytes({bool simulateThermalDots = false}) async {
    final source = simulateThermalDots
        ? monochromeRaster.toRgbaPreviewBitmap()
        : rgbaBitmap;
    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      source.rgbaBytes,
      source.width,
      source.height,
      ui.PixelFormat.rgba8888,
      completer.complete,
    );
    final image = await completer.future;
    try {
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw StateError('Failed to encode rendered receipt to PNG.');
      }
      return byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );
    } finally {
      image.dispose();
    }
  }
}
