/// Discriminator identifying each serializable receipt node kind.
enum ReceiptNodeType {
  /// Single-column text or inverted badge block.
  text,

  /// Dual-language or tri-column bidirectional (`LTR` + `Center` + `RTL`) row.
  bidiRow,

  /// Summary label-and-value pair (such as Subtotal, VAT, or Grand Total).
  keyValue,

  /// Multi-column wrapped data table.
  table,

  /// Horizontal solid, dashed, dotted, or double-line rule.
  divider,

  /// Explicit vertical whitespace gap.
  spacer,

  /// Pixel-snapped 1D linear barcode (`Code 128`, `EAN-13`, `EAN-8`).
  barcode,

  /// Pixel-snapped ISO/IEC 18004 2D QR code (including UTF-8 TLV e-invoice QR).
  qr,

  /// Embedded RGBA logo, stamp, or signature graphic.
  image,
}
