import 'package:flutter/foundation.dart';

import 'rgba_bitmap.dart';

/// Packed 1-bit-per-pixel monochrome thermal raster (`1` = burned black dot,
/// `0` = unburned white paper, MSB-first per byte).
@immutable
class MonochromeRaster {
  /// Creates a packed 1-bit monochrome raster validating buffer dimensions.
  factory MonochromeRaster({
    required int width,
    required int height,
    required Uint8List packedBits,
  }) {
    if (width <= 0 || height <= 0) {
      throw ArgumentError(
        'MonochromeRaster dimensions must be > 0 ($width x $height).',
      );
    }
    final stride = (width + 7) ~/ 8;
    final expected = stride * height;
    if (packedBits.length != expected) {
      throw ArgumentError(
        'Expected $expected packed bytes for ${width}x$height, '
        'got ${packedBits.length}.',
      );
    }
    return MonochromeRaster._(
      width: width,
      height: height,
      bytesPerRow: stride,
      packedBits: packedBits,
    );
  }

  const MonochromeRaster._({
    required this.width,
    required this.height,
    required this.bytesPerRow,
    required this.packedBits,
  });

  /// Horizontal dot count.
  final int width;

  /// Vertical scanline count.
  final int height;

  /// Packed byte stride per horizontal scanline (`(width + 7) ~/ 8`).
  final int bytesPerRow;

  /// Contiguous MSB-first packed 1-bit scanline bytes (`bytesPerRow * height`).
  final Uint8List packedBits;

  /// Whether the dot at `[x], [y]` is burned black (`true`) or white (`false`).
  bool getBit(int x, int y) {
    if (x < 0 || x >= width || y < 0 || y >= height) return false;
    final byteIndex = (y * bytesPerRow) + (x >> 3);
    final mask = 0x80 >> (x & 7);
    return (packedBits[byteIndex] & mask) != 0;
  }

  /// Whether every scanline in `[startRow, startRow + rowCount)` contains zero
  /// burned black dots.
  bool isBandBlank(int startRow, int rowCount) {
    final startByte = startRow * bytesPerRow;
    final endByte = (startRow + rowCount) * bytesPerRow;
    for (var i = startByte; i < endByte; i++) {
      if (packedBits[i] != 0) return false;
    }
    return true;
  }

  /// Returns a zero-copy view of the packed bytes for `[startRow, startRow + rowCount)`.
  Uint8List sliceBandBytes(int startRow, int rowCount) => Uint8List.sublistView(
    packedBits,
    startRow * bytesPerRow,
    (startRow + rowCount) * bytesPerRow,
  );

  /// Trims trailing all-white bottom scanlines while keeping at least [minRows]
  /// scanlines.
  MonochromeRaster trimTrailingBlankRows({int minRows = 1}) {
    var effectiveHeight = height;
    while (effectiveHeight > minRows && isBandBlank(effectiveHeight - 1, 1)) {
      effectiveHeight--;
    }
    if (effectiveHeight == height) return this;
    return MonochromeRaster(
      width: width,
      height: effectiveHeight,
      packedBits: Uint8List.sublistView(
        packedBits,
        0,
        effectiveHeight * bytesPerRow,
      ),
    );
  }

  /// Expands this 1-bit raster into a high-contrast `RGBA` preview bitmap for
  /// simulating exact thermal head output on screen.
  RgbaBitmap toRgbaPreviewBitmap({
    int paperRed = 253,
    int paperGreen = 252,
    int paperBlue = 248,
    int inkRed = 20,
    int inkGreen = 22,
    int inkBlue = 25,
  }) {
    final out = Uint8List(width * height * 4);
    var dst = 0;
    for (var y = 0; y < height; y++) {
      final rowOffset = y * bytesPerRow;
      for (var x = 0; x < width; x++) {
        final burned =
            (packedBits[rowOffset + (x >> 3)] & (0x80 >> (x & 7))) != 0;
        if (burned) {
          out[dst] = inkRed;
          out[dst + 1] = inkGreen;
          out[dst + 2] = inkBlue;
          out[dst + 3] = 255;
        } else {
          out[dst] = paperRed;
          out[dst + 1] = paperGreen;
          out[dst + 2] = paperBlue;
          out[dst + 3] = 255;
        }
        dst += 4;
      }
    }
    return RgbaBitmap(width: width, height: height, rgbaBytes: out);
  }
}
