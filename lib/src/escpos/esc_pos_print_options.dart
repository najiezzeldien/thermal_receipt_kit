import 'package:flutter/foundation.dart';

import '../raster/dithering_mode.dart';
import 'cash_drawer_pin.dart';
import 'paper_cut_mode.dart';

/// Configuration controlling 1-bit halftoning, `GS v 0` band slicing, paper
/// cutting, cash drawer pulse, and BLE/USB MTU frame pacing.
@immutable
class EscPosPrintOptions {
  /// Creates an `ESC/POS` print job configuration.
  const EscPosPrintOptions({
    this.ditheringMode = DitheringMode.atkinson,
    this.thresholdLuminance = 160,
    this.maxBandHeightPx = 128,
    this.trimTrailingBlankRows = true,
    this.compressBlankBands = false,
    this.feedLinesBeforeCut = 3,
    this.cutMode = PaperCutMode.partial,
    this.cashDrawerPin = CashDrawerPin.none,
    this.beepCount = 0,
    this.transportMtuBytes = 512,
    this.interFrameDelay = Duration.zero,
  }) : assert(
         maxBandHeightPx >= 8 && maxBandHeightPx <= 2048,
         'maxBandHeightPx must be between 8 and 2048.',
       ),
       assert(
         feedLinesBeforeCut >= 0 && feedLinesBeforeCut <= 255,
         'feedLinesBeforeCut must fit in 0..255.',
       ),
       assert(
         beepCount >= 0 && beepCount <= 9,
         'beepCount must be between 0 and 9.',
       ),
       assert(
         transportMtuBytes >= 20,
         'transportMtuBytes must be at least 20.',
       );

  /// Halftoning algorithm applied when converting the `RGBA` canvas to 1-bit.
  final DitheringMode ditheringMode;

  /// Luminance cutoff (`1..254`) separating black ink from white paper.
  final int thresholdLuminance;

  /// Maximum vertical scanlines per `GS v 0` raster command band.
  ///
  /// Slicing long receipts into `128` or `256` scanline chunks prevents
  /// `4 KB–16 KB` internal receive buffer overflows on Bluetooth and USB POS
  /// printers.
  final int maxBandHeightPx;

  /// Whether trailing all-white scanlines at the bottom of the canvas are
  /// stripped before encoding.
  final bool trimTrailingBlankRows;

  /// Whether completely blank interior bands (`<= 255` rows) are replaced with
  /// `ESC J n` dot-feed commands to save BLE bandwidth.
  final bool compressBlankBands;

  /// Extra text-line feeds (`ESC d n`) or cutter feed motion units appended
  /// after the last raster band.
  final int feedLinesBeforeCut;

  /// Paper cutter command emitted at job completion.
  final PaperCutMode cutMode;

  /// Cash drawer pulse emitted before or after printing.
  final CashDrawerPin cashDrawerPin;

  /// Number of built-in buzzer alerts (`0..9` via `ESC B`).
  final int beepCount;

  /// Maximum byte size per transport chunk when streaming over BLE or USB.
  final int transportMtuBytes;

  /// Optional pause inserted between consecutive MTU frames for slow BLE links.
  final Duration interFrameDelay;
}
