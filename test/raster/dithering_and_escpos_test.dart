import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:thermal_receipt_kit/thermal_receipt_kit.dart';

void main() {
  group('MonochromeDitherer & MonochromeRaster', () {
    test('dithers grayscale gradient across all 4 modes and composites alpha over white', () {
      const width = 32;
      const height = 16;
      final bytes = Uint8List(width * height * 4);
      for (var y = 0; y < height; y++) {
        for (var x = 0; x < width; x++) {
          final idx = ((y * width) + x) * 4;
          final shade = (x * 255) ~/ (width - 1);
          bytes[idx] = shade;
          bytes[idx + 1] = shade;
          bytes[idx + 2] = shade;
          bytes[idx + 3] = 255;
        }
      }
      final ramp = RgbaBitmap(width: width, height: height, rgbaBytes: bytes);

      for (final mode in DitheringMode.values) {
        final mono = MonochromeDitherer.dither(ramp, mode: mode);
        expect(mono.width, width);
        expect(mono.height, height);
        expect(mono.bytesPerRow, 4);
        // Leftmost column (shade 0) is always burned black; rightmost (255) is white:
        expect(mono.getBit(0, 0), isTrue);
        expect(mono.getBit(width - 1, height - 1), isFalse);

        final preview = mono.toRgbaPreviewBitmap();
        expect(preview.width, width);
        expect(preview.height, height);
      }

      // Transparent black pixel composites over white paper -> luminance 255 (unburned):
      final transparentBlack = RgbaBitmap(
        width: 8,
        height: 2,
        rgbaBytes: Uint8List(8 * 2 * 4),
      );
      expect(transparentBlack.luminanceAt(0, 0), 255);
      final ditheredTransparent = MonochromeDitherer.dither(transparentBlack);
      expect(ditheredTransparent.isBandBlank(0, 2), isTrue);
    });

    test('trims trailing blank scanlines without removing active ink rows', () {
      final packed = Uint8List(2 * 6); // 16px wide, 6 rows
      packed[2 * 2] = 0x80; // Burn pixel at row 2, x=0
      final raster = MonochromeRaster(width: 16, height: 6, packedBits: packed);
      final trimmed = raster.trimTrailingBlankRows();
      expect(trimmed.height, 3);
      expect(trimmed.getBit(0, 2), isTrue);
    });
  });

  group('EscPosEncoder', () {
    test(
      'emits ESC @, chunked GS v 0 bands, drawer pulse, feed, cut, and buzzer',
      () {
        // 384px wide (48 bytes/row) x 300 rows -> 3 bands at maxBandHeightPx = 128 (128, 128, 44)
        const stride = 48;
        const rows = 300;
        final packed = Uint8List(stride * rows);
        // Mark last row so trimTrailingBlankRows keeps all 300 rows
        packed[(rows - 1) * stride] = 0xFF;

        final raster = MonochromeRaster(
          width: 384,
          height: rows,
          packedBits: packed,
        );

        final encoded = EscPosEncoder.encodeRasterWithMetrics(
          raster,
          options: const EscPosPrintOptions(
            maxBandHeightPx: 128,
            cashDrawerPin: CashDrawerPin.pin2,
            feedLinesBeforeCut: 4,
            cutMode: PaperCutMode.partial,
            beepCount: 2,
          ),
        );

        expect(encoded.bandCount, 3);
        final bytes = encoded.bytes;

        // Starts with ESC @ (1B 40) + ESC p 0 25 250 (1B 70 00 19 FA):
        expect(bytes.sublist(0, 7), const <int>[
          0x1B,
          0x40,
          0x1B,
          0x70,
          0x00,
          0x19,
          0xFA,
        ]);

        // First GS v 0 header at offset 7: 1D 76 30 00 30 00 80 00 (xL=48=0x30, yL=128=0x80)
        expect(bytes.sublist(7, 15), const <int>[
          0x1D,
          0x76,
          0x30,
          0x00,
          0x30,
          0x00,
          0x80,
          0x00,
        ]);

        // Ends with ESC d 4 (1B 64 04) + GS V 66 0 (1D 56 42 00) + ESC B 2 2 (1B 42 02 02):
        expect(bytes.sublist(bytes.length - 11), const <int>[
          0x1B,
          0x64,
          0x04,
          0x1D,
          0x56,
          0x42,
          0x00,
          0x1B,
          0x42,
          0x02,
          0x02,
        ]);

        // Verify BLE MTU frame splitting preserves exact byte sequence:
        final frames = EscPosEncoder.splitTransportFrames(bytes, mtuBytes: 180);
        expect(frames.length, (bytes.length + 179) ~/ 180);
        final reassembled = BytesBuilder();
        for (final f in frames) {
          expect(f.length, lessThanOrEqualTo(180));
          reassembled.add(f);
        }
        expect(reassembled.toBytes(), bytes);
      },
    );

    test('compresses blank interior bands to 3-byte ESC J n when enabled', () {
      const stride = 72; // 576px
      final packed = Uint8List(stride * 200);
      packed[199 * stride] = 0x01; // Ink only on final row
      final raster = MonochromeRaster(
        width: 576,
        height: 200,
        packedBits: packed,
      );

      final uncompressed = EscPosEncoder.encodeRaster(
        raster,
        options: const EscPosPrintOptions(
          maxBandHeightPx: 100,
          compressBlankBands: false,
        ),
      );
      final compressed = EscPosEncoder.encodeRaster(
        raster,
        options: const EscPosPrintOptions(
          maxBandHeightPx: 100,
          compressBlankBands: true,
        ),
      );

      // Saving 100 * 72 + 8 - 3 = 7205 bytes on the blank first 100-row band!
      expect(uncompressed.length - compressed.length, (100 * stride) + 8 - 3);

      // Bit-for-bit ESC/POS round-trip protocol reconstruction proof:
      final inspectedFull = EscPosEncoder.inspectStream(
        uncompressed,
        reconstructRaster: true,
      );
      expect(inspectedFull.hasInitializeCommand, isTrue);
      expect(inspectedFull.rasterBandCount, 2);
      expect(inspectedFull.rasterWidthPx, 576);
      expect(inspectedFull.rasterHeightPx, 200);
      expect(inspectedFull.cutMode, PaperCutMode.partial);
      expect(inspectedFull.reconstructedRaster!.packedBits, raster.packedBits);

      final inspectedCompressed = EscPosEncoder.inspectStream(
        compressed,
        reconstructRaster: true,
      );
      expect(inspectedCompressed.rasterBandCount, 1);
      expect(inspectedCompressed.compressedFeedBandCount, 1);
      expect(inspectedCompressed.rasterHeightPx, 200);
      expect(
        inspectedCompressed.reconstructedRaster!.packedBits,
        raster.packedBits,
      );
    });
  });
}
