import 'dart:typed_data';

import '../raster/monochrome_raster.dart';
import 'cash_drawer_pin.dart';
import 'esc_pos_print_options.dart';
import 'esc_pos_stream_inspection.dart';
import 'paper_cut_mode.dart';

/// Compiles packed 1-bit [MonochromeRaster] images into standard chunked
/// `ESC/POS` (`ESC @`, `GS v 0`, `ESC d`, `GS V`, `ESC p`, `ESC B`) byte
/// streams and inspects compiled command payloads.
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

  /// Parses and validates an `ESC/POS` command [stream], optionally
  /// reassembling all `GS v 0` and `ESC J` bands back into a 1-bit
  /// [MonochromeRaster] when [reconstructRaster] is `true`.
  ///
  /// Throws a [FormatException] if a command header or raster data block is
  /// truncated.
  static EscPosStreamInspection inspectStream(
    Uint8List stream, {
    bool reconstructRaster = false,
  }) {
    var hasInit = false;
    var drawerPin = CashDrawerPin.none;
    var rasterBands = 0;
    var compressedBands = 0;
    var bytesPerRow = 0;
    var totalRows = 0;
    var feedLines = 0;
    var cutMode = PaperCutMode.none;
    var beepCount = 0;
    final rasterBuilder = reconstructRaster ? BytesBuilder(copy: false) : null;

    var i = 0;
    while (i < stream.length) {
      final cmd = stream[i];
      if (cmd == 0x1B) {
        if (i + 1 >= stream.length) {
          throw FormatException('Truncated ESC sequence at offset $i.');
        }
        final sub = stream[i + 1];
        if (sub == 0x40) {
          // ESC @
          hasInit = true;
          i += 2;
        } else if (sub == 0x70) {
          // ESC p m t1 t2
          if (i + 4 >= stream.length) {
            throw FormatException('Truncated ESC p sequence at offset $i.');
          }
          drawerPin = stream[i + 2] == 0x00
              ? CashDrawerPin.pin2
              : CashDrawerPin.pin5;
          i += 5;
        } else if (sub == 0x4A) {
          // ESC J n
          if (i + 2 >= stream.length) {
            throw FormatException('Truncated ESC J sequence at offset $i.');
          }
          final feedDots = stream[i + 2];
          compressedBands++;
          totalRows += feedDots;
          if (rasterBuilder != null && bytesPerRow > 0 && feedDots > 0) {
            rasterBuilder.add(Uint8List(bytesPerRow * feedDots));
          }
          i += 3;
        } else if (sub == 0x64) {
          // ESC d n
          if (i + 2 >= stream.length) {
            throw FormatException('Truncated ESC d sequence at offset $i.');
          }
          feedLines += stream[i + 2];
          i += 3;
        } else if (sub == 0x42) {
          // ESC B n t
          if (i + 3 >= stream.length) {
            throw FormatException('Truncated ESC B sequence at offset $i.');
          }
          beepCount = stream[i + 2];
          i += 4;
        } else {
          throw FormatException(
            'Unsupported ESC command 0x${sub.toRadixString(16)} at offset $i.',
          );
        }
      } else if (cmd == 0x1D) {
        if (i + 1 >= stream.length) {
          throw FormatException('Truncated GS sequence at offset $i.');
        }
        final sub = stream[i + 1];
        if (sub == 0x76 && i + 2 < stream.length && stream[i + 2] == 0x30) {
          // GS v 0 m xL xH yL yH d1..dk
          if (i + 7 >= stream.length) {
            throw FormatException('Truncated GS v 0 header at offset $i.');
          }
          final bandStride = stream[i + 4] | (stream[i + 5] << 8);
          final bandRows = stream[i + 6] | (stream[i + 7] << 8);
          final dataLen = bandStride * bandRows;
          final dataStart = i + 8;
          if (dataStart + dataLen > stream.length) {
            throw FormatException(
              'Truncated GS v 0 raster data at offset $i '
              '(expected $dataLen bytes).',
            );
          }
          if (bytesPerRow == 0) {
            bytesPerRow = bandStride;
            if (rasterBuilder != null && totalRows > 0) {
              // Backfill any preceding ESC J blank rows now that stride is known.
              rasterBuilder.add(Uint8List(bytesPerRow * totalRows));
            }
          }
          rasterBands++;
          totalRows += bandRows;
          rasterBuilder?.add(
            Uint8List.sublistView(stream, dataStart, dataStart + dataLen),
          );
          i = dataStart + dataLen;
        } else if (sub == 0x56) {
          // GS V m [n]
          if (i + 2 >= stream.length) {
            throw FormatException('Truncated GS V sequence at offset $i.');
          }
          final mode = stream[i + 2];
          if (mode == 0x41 || mode == 0x00 || mode == 0x30) {
            cutMode = PaperCutMode.full;
          } else if (mode == 0x42 || mode == 0x01 || mode == 0x31) {
            cutMode = PaperCutMode.partial;
          }
          i += (mode == 0x41 || mode == 0x42) ? 4 : 3;
        } else {
          throw FormatException(
            'Unsupported GS command 0x${sub.toRadixString(16)} at offset $i.',
          );
        }
      } else {
        throw FormatException(
          'Unexpected byte 0x${cmd.toRadixString(16)} at offset $i.',
        );
      }
    }

    MonochromeRaster? reconstructed;
    if (rasterBuilder != null && bytesPerRow > 0 && totalRows > 0) {
      reconstructed = MonochromeRaster(
        width: bytesPerRow * 8,
        height: totalRows,
        packedBits: rasterBuilder.toBytes(),
      );
    }

    return EscPosStreamInspection(
      totalBytes: stream.length,
      hasInitializeCommand: hasInit,
      cashDrawerPin: drawerPin,
      rasterBandCount: rasterBands,
      compressedFeedBandCount: compressedBands,
      rasterWidthPx: bytesPerRow * 8,
      rasterHeightPx: totalRows,
      feedLines: feedLines,
      cutMode: cutMode,
      beepCount: beepCount,
      reconstructedRaster: reconstructed,
    );
  }
}
