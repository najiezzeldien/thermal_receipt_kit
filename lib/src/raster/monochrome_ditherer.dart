import 'dart:typed_data';

import 'dithering_mode.dart';
import 'monochrome_raster.dart';
import 'rgba_bitmap.dart';

/// Converts 8-bit `RGBA` receipt canvases into packed 1-bit [MonochromeRaster]
/// bitmaps ready for `ESC/POS` raster transmission.
abstract final class MonochromeDitherer {
  /// Converts [source] into a 1-bit [MonochromeRaster] using [mode] and
  /// [thresholdLuminance] (`0..255`, default `160`).
  static MonochromeRaster dither(
    RgbaBitmap source, {
    DitheringMode mode = DitheringMode.atkinson,
    int thresholdLuminance = 160,
  }) {
    final clampedThreshold = thresholdLuminance.clamp(1, 254);
    return switch (mode) {
      DitheringMode.threshold => _threshold(source, clampedThreshold),
      DitheringMode.orderedBayer4x4 => _orderedBayer(source),
      DitheringMode.atkinson => _atkinson(source, clampedThreshold),
      DitheringMode.floydSteinberg => _floydSteinberg(source, clampedThreshold),
    };
  }

  static MonochromeRaster _threshold(RgbaBitmap src, int cutoff) {
    final width = src.width;
    final height = src.height;
    final stride = (width + 7) ~/ 8;
    final out = Uint8List(stride * height);

    for (var y = 0; y < height; y++) {
      final rowByteOffset = y * stride;
      for (var x = 0; x < width; x++) {
        if (src.luminanceAt(x, y) < cutoff) {
          out[rowByteOffset + (x >> 3)] |= 0x80 >> (x & 7);
        }
      }
    }
    return MonochromeRaster(width: width, height: height, packedBits: out);
  }

  static MonochromeRaster _orderedBayer(RgbaBitmap src) {
    const bayer4x4 = <int>[
      15,
      135,
      45,
      165,
      195,
      75,
      225,
      105,
      60,
      180,
      30,
      150,
      240,
      120,
      210,
      90,
    ];
    final width = src.width;
    final height = src.height;
    final stride = (width + 7) ~/ 8;
    final out = Uint8List(stride * height);

    for (var y = 0; y < height; y++) {
      final rowByteOffset = y * stride;
      final bayerRow = (y & 3) << 2;
      for (var x = 0; x < width; x++) {
        final threshold = bayer4x4[bayerRow + (x & 3)];
        if (src.luminanceAt(x, y) < threshold) {
          out[rowByteOffset + (x >> 3)] |= 0x80 >> (x & 7);
        }
      }
    }
    return MonochromeRaster(width: width, height: height, packedBits: out);
  }

  static MonochromeRaster _atkinson(RgbaBitmap src, int cutoff) {
    final width = src.width;
    final height = src.height;
    final stride = (width + 7) ~/ 8;
    final out = Uint8List(stride * height);

    // 3 rolling rows of luminance values avoid allocating a full WxH int buffer.
    var row0 = Int16List(width);
    var row1 = Int16List(width);
    var row2 = Int16List(width);

    void loadRow(Int16List target, int y) {
      if (y >= height) return;
      for (var x = 0; x < width; x++) {
        target[x] = src.luminanceAt(x, y);
      }
    }

    loadRow(row0, 0);
    loadRow(row1, 1);
    loadRow(row2, 2);

    for (var y = 0; y < height; y++) {
      final rowByteOffset = y * stride;
      for (var x = 0; x < width; x++) {
        final oldVal = row0[x].clamp(0, 255);
        final isDark = oldVal < cutoff;
        final newVal = isDark ? 0 : 255;
        if (isDark) {
          out[rowByteOffset + (x >> 3)] |= 0x80 >> (x & 7);
        }
        final errEighth = (oldVal - newVal) >> 3;
        if (errEighth == 0) continue;

        if (x + 1 < width) row0[x + 1] += errEighth;
        if (x + 2 < width) row0[x + 2] += errEighth;
        if (y + 1 < height) {
          if (x > 0) row1[x - 1] += errEighth;
          row1[x] += errEighth;
          if (x + 1 < width) row1[x + 1] += errEighth;
        }
        if (y + 2 < height) {
          row2[x] += errEighth;
        }
      }

      final recycled = row0;
      row0 = row1;
      row1 = row2;
      row2 = recycled;
      loadRow(row2, y + 3);
    }

    return MonochromeRaster(width: width, height: height, packedBits: out);
  }

  static MonochromeRaster _floydSteinberg(RgbaBitmap src, int cutoff) {
    final width = src.width;
    final height = src.height;
    final stride = (width + 7) ~/ 8;
    final out = Uint8List(stride * height);

    var currRow = Int16List(width);
    var nextRow = Int16List(width);

    void loadRow(Int16List target, int y) {
      if (y >= height) return;
      for (var x = 0; x < width; x++) {
        target[x] = src.luminanceAt(x, y);
      }
    }

    loadRow(currRow, 0);
    loadRow(nextRow, 1);

    for (var y = 0; y < height; y++) {
      final rowByteOffset = y * stride;
      for (var x = 0; x < width; x++) {
        final oldVal = currRow[x].clamp(0, 255);
        final isDark = oldVal < cutoff;
        final newVal = isDark ? 0 : 255;
        if (isDark) {
          out[rowByteOffset + (x >> 3)] |= 0x80 >> (x & 7);
        }
        final err = oldVal - newVal;
        if (err == 0) continue;

        if (x + 1 < width) currRow[x + 1] += (err * 7) >> 4;
        if (y + 1 < height) {
          if (x > 0) nextRow[x - 1] += (err * 3) >> 4;
          nextRow[x] += (err * 5) >> 4;
          if (x + 1 < width) nextRow[x + 1] += err >> 4;
        }
      }

      final recycled = currRow;
      currRow = nextRow;
      nextRow = recycled;
      loadRow(nextRow, y + 2);
    }

    return MonochromeRaster(width: width, height: height, packedBits: out);
  }
}
