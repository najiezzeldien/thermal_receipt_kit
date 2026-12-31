/// Visual stroke styles for horizontal receipt dividers.
enum ReceiptDividerStyle {
  /// Single crisp continuous horizontal rule.
  solid,

  /// Evenly spaced horizontal dashes (`- - - -`).
  dashed,

  /// Fine pixel-snapped dot leader (`· · · ·`).
  dotted,

  /// Twin parallel horizontal lines used under invoice headers and grand totals.
  doubleLine,
}
