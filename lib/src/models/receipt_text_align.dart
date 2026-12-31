/// Direction-aware horizontal alignment for receipt text blocks and cells.
enum ReceiptTextAlign {
  /// Aligns toward the start edge of the active text direction (`left` in `LTR`, `right` in `RTL`).
  start,

  /// Centers content horizontally within the available width.
  center,

  /// Aligns toward the end edge of the active text direction (`right` in `LTR`, `left` in `RTL`).
  end,
}
