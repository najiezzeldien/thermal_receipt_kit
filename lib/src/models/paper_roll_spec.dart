import 'package:flutter/foundation.dart';

import 'paper_roll_width.dart';

/// Physical and pixel geometry of a thermal printer paper roll.
///
/// The printable width is automatically aligned to an 8-pixel byte boundary
/// when encoding `ESC/POS` `GS v 0` raster scanlines.
@immutable
class PaperRollSpec {
  /// Creates a custom paper roll geometry specification.
  const PaperRollSpec.custom({
    required this.printableWidthPx,
    this.width = PaperRollWidth.custom,
    this.dpi = 203,
    this.horizontalMarginPx = 12,
    this.verticalPaddingPx = 16,
  }) : assert(printableWidthPx >= 64, 'printableWidthPx must be at least 64.'),
       assert(dpi > 0, 'dpi must be positive.'),
       assert(
         horizontalMarginPx >= 0,
         'horizontalMarginPx cannot be negative.',
       ),
       assert(verticalPaddingPx >= 0, 'verticalPaddingPx cannot be negative.');

  /// Standard `58 mm` handheld thermal roll (`384 px` at `203 DPI`, `48` bytes/row).
  static const PaperRollSpec mm58 = PaperRollSpec.custom(
    width: PaperRollWidth.mm58,
    printableWidthPx: 384,
    dpi: 203,
    horizontalMarginPx: 10,
    verticalPaddingPx: 14,
  );

  /// Standard `72 mm` thermal roll (`512 px` at `203 DPI`, `64` bytes/row).
  static const PaperRollSpec mm72 = PaperRollSpec.custom(
    width: PaperRollWidth.mm72,
    printableWidthPx: 512,
    dpi: 203,
    horizontalMarginPx: 12,
    verticalPaddingPx: 16,
  );

  /// Standard `80 mm` cashier thermal roll (`576 px` at `203 DPI`, `72` bytes/row).
  static const PaperRollSpec mm80 = PaperRollSpec.custom(
    width: PaperRollWidth.mm80,
    printableWidthPx: 576,
    dpi: 203,
    horizontalMarginPx: 16,
    verticalPaddingPx: 18,
  );

  /// Wide `112 mm` thermal roll (`832 px` at `203 DPI`, `104` bytes/row).
  static const PaperRollSpec mm112 = PaperRollSpec.custom(
    width: PaperRollWidth.mm112,
    printableWidthPx: 832,
    dpi: 203,
    horizontalMarginPx: 20,
    verticalPaddingPx: 20,
  );

  /// High-resolution `58 mm` thermal roll (`576 px` at `300 DPI`, `72` bytes/row).
  static const PaperRollSpec mm58Dpi300 = PaperRollSpec.custom(
    width: PaperRollWidth.mm58,
    printableWidthPx: 576,
    dpi: 300,
    horizontalMarginPx: 14,
    verticalPaddingPx: 18,
  );

  /// High-resolution `80 mm` thermal roll (`832 px` at `300 DPI`, `104` bytes/row).
  static const PaperRollSpec mm80Dpi300 = PaperRollSpec.custom(
    width: PaperRollWidth.mm80,
    printableWidthPx: 832,
    dpi: 300,
    horizontalMarginPx: 20,
    verticalPaddingPx: 22,
  );

  /// Deserializes a [PaperRollSpec] from a JSON map.
  factory PaperRollSpec.fromJson(Map<String, Object?> json) {
    final presetName = json['preset']?.toString();
    final base = switch (presetName) {
      'mm58' => mm58,
      'mm58Dpi300' => mm58Dpi300,
      'mm72' => mm72,
      'mm80' => mm80,
      'mm80Dpi300' => mm80Dpi300,
      'mm112' => mm112,
      _ => null,
    };
    if (base != null &&
        json['printableWidthPx'] == null &&
        json['horizontalMarginPx'] == null &&
        json['verticalPaddingPx'] == null &&
        json['dpi'] == null) {
      return base;
    }
    final widthPx =
        (json['printableWidthPx'] as num?)?.toInt() ??
        base?.printableWidthPx ??
        mm80.printableWidthPx;
    if (widthPx < 64 || widthPx > 4096) {
      throw RangeError.range(widthPx, 64, 4096, 'printableWidthPx');
    }
    final rawDpi = (json['dpi'] as num?)?.toInt() ?? base?.dpi ?? 203;
    final safeDpi = rawDpi.clamp(72, 1200);
    final maxMargin = ((widthPx ~/ 2) - 16).clamp(0, 1024);
    final rawMargin =
        (json['horizontalMarginPx'] as num?)?.toInt() ??
        base?.horizontalMarginPx ??
        16;
    final safeMargin = rawMargin.clamp(0, maxMargin);
    final rawVerticalPad =
        (json['verticalPaddingPx'] as num?)?.toInt() ??
        base?.verticalPaddingPx ??
        18;
    final safeVerticalPad = rawVerticalPad.clamp(0, 512);
    return PaperRollSpec.custom(
      width: base?.width ?? PaperRollWidth.custom,
      printableWidthPx: widthPx,
      dpi: safeDpi,
      horizontalMarginPx: safeMargin,
      verticalPaddingPx: safeVerticalPad,
    );
  }

  /// Semantic paper roll category.
  final PaperRollWidth width;

  /// Total printable head width in dots/pixels (for example `384` or `576`).
  final int printableWidthPx;

  /// Thermal head dot density in dots per inch (typically `203` or `300`).
  final int dpi;

  /// Left and right inner safe margin in pixels.
  final int horizontalMarginPx;

  /// Top and bottom canvas padding in pixels.
  final int verticalPaddingPx;

  /// Inner content width available after subtracting left and right margins.
  int get contentWidthPx {
    final inner = printableWidthPx - (horizontalMarginPx * 2);
    return inner > 32 ? inner : 32;
  }

  /// Number of packed monochrome bytes per horizontal scanline (`ceil(width / 8)`).
  int get bytesPerRow => (printableWidthPx + 7) ~/ 8;

  /// Serializes this paper specification to a JSON map.
  Map<String, Object?> toJson() => <String, Object?>{
    'preset': width.name,
    'printableWidthPx': printableWidthPx,
    'dpi': dpi,
    'horizontalMarginPx': horizontalMarginPx,
    'verticalPaddingPx': verticalPaddingPx,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PaperRollSpec &&
          other.width == width &&
          other.printableWidthPx == printableWidthPx &&
          other.dpi == dpi &&
          other.horizontalMarginPx == horizontalMarginPx &&
          other.verticalPaddingPx == verticalPaddingPx);

  @override
  int get hashCode => Object.hash(
    width,
    printableWidthPx,
    dpi,
    horizontalMarginPx,
    verticalPaddingPx,
  );
}
