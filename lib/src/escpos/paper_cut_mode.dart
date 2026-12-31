/// Automatic cutter actions emitted at the end of an `ESC/POS` print job.
enum PaperCutMode {
  /// Leaves the paper uncut (for tear-bar `58mm` handheld terminals).
  none,

  /// Feeds to the cutter blade and leaves a small center paper tab (`GS V 66 n`).
  partial,

  /// Feeds to the cutter blade and severs the receipt completely (`GS V 65 n`).
  full,
}
