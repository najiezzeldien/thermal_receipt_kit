/// 1-bit monochrome halftoning algorithms converting `RGBA` canvases into crisp
/// thermal head dot bitmaps.
enum DitheringMode {
  /// Direct luminance cutoff (`lum < thresholdLuminance` burns a black dot).
  ///
  /// Fastest mode; ideal for pure typography, barcodes, and QR codes.
  threshold,

  /// High-contrast Bill Atkinson error diffusion (`6/8` error propagation).
  ///
  /// Preserves crisp edges and bright midtones on thermal paper logos without
  /// muddy background speckling.
  atkinson,

  /// Classic Floyd-Steinberg 4-neighbor (`7/16, 3/16, 5/16, 1/16`) halftoning
  /// for photographic grayscale logos and signatures.
  floydSteinberg,

  /// Deterministic `4x4` Bayer ordered matrix halftoning with zero neighbor
  /// error buffers.
  orderedBayer4x4,
}
