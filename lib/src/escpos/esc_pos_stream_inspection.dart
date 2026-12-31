import 'package:flutter/foundation.dart';

import '../raster/monochrome_raster.dart';
import 'cash_drawer_pin.dart';
import 'paper_cut_mode.dart';

/// Diagnostic summary and optional reconstructed bitmap parsed from a compiled
/// `ESC/POS` command byte stream.
@immutable
class EscPosStreamInspection {
  /// Creates an immutable `ESC/POS` stream inspection snapshot.
  const EscPosStreamInspection({
    required this.totalBytes,
    required this.hasInitializeCommand,
    required this.cashDrawerPin,
    required this.rasterBandCount,
    required this.compressedFeedBandCount,
    required this.rasterWidthPx,
    required this.rasterHeightPx,
    required this.feedLines,
    required this.cutMode,
    required this.beepCount,
    this.reconstructedRaster,
  });

  /// Total byte length of the inspected `ESC/POS` payload.
  final int totalBytes;

  /// Whether the stream begins with or contains `ESC @` (`1B 40`).
  final bool hasInitializeCommand;

  /// Detected `ESC p` cash drawer kick pin (`none`, `pin2`, or `pin5`).
  final CashDrawerPin cashDrawerPin;

  /// Number of `GS v 0` (`1D 76 30`) raster image bands decoded.
  final int rasterBandCount;

  /// Number of `ESC J n` (`1B 4A`) compressed blank dot-feed bands decoded.
  final int compressedFeedBandCount;

  /// Decoded horizontal dot width (`bytesPerRow * 8`).
  final int rasterWidthPx;

  /// Total vertical scanlines across all raster and `ESC J` dot-feed bands.
  final int rasterHeightPx;

  /// Total trailing `ESC d n` (`1B 64`) line feeds emitted.
  final int feedLines;

  /// Detected `GS V` (`1D 56`) paper cutter mode (`none`, `partial`, or `full`).
  final PaperCutMode cutMode;

  /// Detected `ESC B` (`1B 42`) buzzer alert count.
  final int beepCount;

  /// Optional 1-bit [MonochromeRaster] reassembled bit-for-bit from all
  /// `GS v 0` and `ESC J` bands in the stream.
  final MonochromeRaster? reconstructedRaster;
}
