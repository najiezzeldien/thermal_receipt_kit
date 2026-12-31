import 'package:flutter/foundation.dart';

/// Raw 8-bit `RGBA` pixel buffer (`width * height * 4` bytes).
@immutable
class RgbaBitmap {
  /// Creates an `RGBA` pixel buffer validating `rgbaBytes.length == width * height * 4`.
  factory RgbaBitmap({
    required int width,
    required int height,
    required Uint8List rgbaBytes,
  }) {
    if (width <= 0 || height <= 0) {
      throw ArgumentError(
        'RgbaBitmap dimensions must be positive ($width x $height).',
      );
    }
    final expected = width * height * 4;
    if (rgbaBytes.length != expected) {
      throw ArgumentError(
        'Expected $expected RGBA bytes for ${width}x$height, '
        'got ${rgbaBytes.length}.',
      );
    }
    return RgbaBitmap._(width: width, height: height, rgbaBytes: rgbaBytes);
  }

  const RgbaBitmap._({
    required this.width,
    required this.height,
    required this.rgbaBytes,
  });

  /// Creates a solid-white opaque `RGBA` bitmap of [width] by [height] pixels.
  factory RgbaBitmap.white(int width, int height) {
    final bytes = Uint8List(width * height * 4)
      ..fillRange(0, width * height * 4, 255);
    return RgbaBitmap(width: width, height: height, rgbaBytes: bytes);
  }

  /// Bitmap width in pixels.
  final int width;

  /// Bitmap height in pixels.
  final int height;

  /// Interleaved 8-bit `R, G, B, A` byte array.
  final Uint8List rgbaBytes;

  /// Computes the perceived ITU-R BT.601 luminance (`0..255`, where `0` is
  /// black ink and `255` is white thermal paper) at `[x], [y]`, compositing
  /// semi-transparent pixels over opaque white paper.
  int luminanceAt(int x, int y) {
    final idx = ((y * width) + x) * 4;
    final r = rgbaBytes[idx];
    final g = rgbaBytes[idx + 1];
    final b = rgbaBytes[idx + 2];
    final a = rgbaBytes[idx + 3];
    if (a == 0) return 255;
    final rawLum = ((r * 299) + (g * 587) + (b * 114)) ~/ 1000;
    if (a == 255) return rawLum;
    return ((rawLum * a) + (255 * (255 - a))) ~/ 255;
  }
}
