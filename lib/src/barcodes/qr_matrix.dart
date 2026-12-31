import 'package:flutter/foundation.dart';

/// Immutable square ISO/IEC 18004 QR code module matrix.
@immutable
class QrMatrix {
  /// Creates an immutable QR matrix for [version] (`1..20`) and row-major
  /// [modules] (`1` = dark module, `0` = light module).
  const QrMatrix({
    required this.version,
    required this.size,
    required Uint8List modules,
  }) : _modules = modules; // ignore: prefer_initializing_formals

  /// ISO/IEC 18004 QR version (`1..20`).
  final int version;

  /// Module dimension along each axis (`size == 17 + 4 * version`).
  final int size;

  final Uint8List _modules;

  /// Whether the module at [row] and [col] (`0 <= row, col < size`) is dark.
  bool isDark(int row, int col) {
    if (row < 0 || row >= size || col < 0 || col >= size) return false;
    return _modules[row * size + col] != 0;
  }
}
