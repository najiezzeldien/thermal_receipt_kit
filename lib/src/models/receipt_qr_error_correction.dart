/// ISO/IEC 18004 Reed-Solomon error correction levels for receipt QR codes.
enum ReceiptQrErrorCorrection {
  /// Level `L` — recovers up to `~7%` damaged codewords (compact matrix).
  low,

  /// Level `M` — recovers up to `~15%` damaged codewords (recommended POS default).
  medium,

  /// Level `Q` — recovers up to `~25%` damaged codewords.
  quartile,

  /// Level `H` — recovers up to `~30%` damaged codewords.
  high,
}
