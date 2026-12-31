/// Supported 1D linear barcode symbologies rendered onto thermal receipts.
enum ReceiptBarcodeSymbology {
  /// High-density alphanumeric `Code 128` (Subset B, ASCII `32..126`).
  code128,

  /// Standard 13-digit retail `EAN-13` barcode (accepts 12 payload digits or 13 with check digit).
  ean13,

  /// Compact 8-digit retail `EAN-8` barcode (accepts 7 payload digits or 8 with check digit).
  ean8,
}
