/// Rounding strategies for exact base-10 monetary quantization on receipts.
enum ReceiptRoundingMode {
  /// Standard half-up rounding away from zero (`2.345` rounds to `2.35`).
  ///
  /// Used for 2-decimal tax and retail invoices such as `SAR`, `USD`, and
  /// `EUR`.
  awayFromZero,

  /// Truncates excess fractional digits toward zero (`99.9999` truncates to
  /// `99.999`).
  ///
  /// Used for 3-decimal spendable wallet and ledger balances such as `LYD`.
  downwardTruncation,

  /// Banker's rounding toward the nearest even last digit on exact ties.
  halfEven,
}
