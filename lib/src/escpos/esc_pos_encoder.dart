import 'dart:typed_data';

import '../raster/monochrome_raster.dart';
import 'cash_drawer_pin.dart';
import 'esc_pos_print_options.dart';
import 'paper_cut_mode.dart';

/// Compiles packed 1-bit [MonochromeRaster] images into standard chunked
/// `ESC/POS` (`ESC @`, `GS v 0`, `ESC d`, `GS V`, `ESC p`, `ESC B`) byte
/// streams.
abstract final class EscPosEncoder {
  /// Encodes [raster] into a complete `ESC/POS` command payload and returns
  /// both the encoded bytes and the number of emitted raster/feed bands.
  static ({Uint8List bytes, int bandCount}) encodeRasterWithMetrics(
    MonochromeRaster raster, {
    EscPosPrintOptions options = const EscPosPrintOptions(),
  }) {
    final effectiveRaster = options.trimTrailingBlankRows
        ? raster.trimTrailingBlankRows()
        : raster;

    final builder = BytesBuilder(copy: false)
      // ESC @ — Initialize printer & reset state
      ..addByte(0x1B)
      ..addByte(0x40);

    // Optional cash drawer kick pulse before paper movement
    switch (options.cashDrawerPin) {
      case CashDrawerPin.none:
        break;
      case CashDrawerPin.pin2:
        builder.add(const <int>[0x1B, 0x70, 0x00, 0x19, 0xFA]);
      case CashDrawerPin.pin5:
        builder.add(const <int>[0x1B, 0x70, 0x01, 0x19, 0xFA]);
    }

    final bytesPerRow = effectiveRaster.bytesPerRow;
    final xL = bytesPerRow & 0xFF;
    final xH = (bytesPerRow >> 8) & 0xFF;
    final totalHeight = effectiveRaster.height;
    final bandStep = options.maxBandHeightPx;

    var bandCount = 0;
    for (var startY = 0; startY < totalHeight; startY += bandStep) {
      final remaining = totalHeight - startY;
      final rows = remaining < bandStep ? remaining : bandStep;
      bandCount++;

      if (options.compressBlankBands &&
          rows <= 255 &&
          effectiveRaster.isBandBlank(startY, rows)) {
        // ESC J n — Print and feed paper by n vertical motion units
        builder
          ..addByte(0x1B)
          ..addByte(0x4A)
          ..addByte(rows);
        continue;
      }

      final yL = rows & 0xFF;
      final yH = (rows >> 8) & 0xFF;
      // GS v 0 m xL xH yL yH d1...dk
      builder
        ..addByte(0x1D)
        ..addByte(0x76)
        ..addByte(0x30)
        ..addByte(0x00)
        ..addByte(xL)
        ..addByte(xH)
        ..addByte(yL)
        ..addByte(yH)
        ..add(effectiveRaster.sliceBandBytes(startY, rows));
    }

    if (options.feedLinesBeforeCut > 0) {
      // ESC d n — Print and feed n lines
      builder
        ..addByte(0x1B)
        ..addByte(0x64)
        ..addByte(options.feedLinesBeforeCut & 0xFF);
    }

    switch (options.cutMode) {
      case PaperCutMode.none:
        break;
      case PaperCutMode.full:
        // GS V 65 0 — Function B full cut
        builder.add(const <int>[0x1D, 0x56, 0x41, 0x00]);
      case PaperCutMode.partial:
        // GS V 66 0 — Function B partial cut
        builder.add(const <int>[0x1D, 0x56, 0x42, 0x00]);
    }

    if (options.beepCount > 0) {
      // ESC B n t — Buzzer alert
      builder
        ..addByte(0x1B)
        ..addByte(0x42)
        ..addByte(options.beepCount.clamp(1, 9))
        ..addByte(0x02);
    }

    return (bytes: builder.toBytes(), bandCount: bandCount);
  }

  /// Encodes [raster] into a complete `ESC/POS` byte stream.
  static Uint8List encodeRaster(
    MonochromeRaster raster, {
    EscPosPrintOptions options = const EscPosPrintOptions(),
  }) => encodeRasterWithMetrics(raster, options: options).bytes;

  /// Slices an `ESC/POS` [payload] into zero-copy MTU frames of at most
  /// [mtuBytes] bytes for Bluetooth Classic, BLE GATT, or USB bulk endpoints.
  static List<Uint8List> splitTransportFrames(
    Uint8List payload, {
    int mtuBytes = 512,
  }) {
    if (mtuBytes <= 0) {
      throw ArgumentError.value(mtuBytes, 'mtuBytes', 'Must be positive.');
    }
    if (payload.isEmpty) return const <Uint8List>[];
    final frames = <Uint8List>[];
    for (var offset = 0; offset < payload.length; offset += mtuBytes) {
      final end = offset + mtuBytes < payload.length
          ? offset + mtuBytes
          : payload.length;
      frames.add(Uint8List.sublistView(payload, offset, end));
    }
    return frames;
  }
}
