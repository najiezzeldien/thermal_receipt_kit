/// Standard thermal paper roll width categories.
enum PaperRollWidth {
  /// Narrow `58 mm` handheld POS paper roll (`384 px` printable at `203 DPI`).
  mm58,

  /// Mid-size `72 mm` hospitality and kiosk paper roll (`512 px` printable at `203 DPI`).
  mm72,

  /// Standard `80 mm` desktop cashier and kitchen paper roll (`576 px` printable at `203 DPI`).
  mm80,

  /// Wide `112 mm` logistics and waybill paper roll (`832 px` printable at `203 DPI`).
  mm112,

  /// Custom user-specified pixel width and DPI configuration.
  custom,
}
