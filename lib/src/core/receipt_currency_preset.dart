import 'package:flutter/foundation.dart';

import 'receipt_decimal.dart';
import 'receipt_rounding_mode.dart';

/// ISO-4217 currency formatting preset with market-accurate decimal scale and
/// rounding rules for POS receipts and tax invoices.
@immutable
class ReceiptCurrencyPreset {
  /// Creates a currency formatting preset.
  const ReceiptCurrencyPreset({
    required this.code,
    this.decimalDigits = 2,
    this.roundingMode = ReceiptRoundingMode.awayFromZero,
    this.symbolPositionSuffix = true,
  });

  /// Saudi Riyal (`SAR`) — 2 decimals, `awayFromZero` rounding.
  static const ReceiptCurrencyPreset sar = ReceiptCurrencyPreset(
    code: 'SAR',
    decimalDigits: 2,
    roundingMode: ReceiptRoundingMode.awayFromZero,
  );

  /// Libyan Dinar (`LYD`) — 3 decimals, `downwardTruncation` rounding.
  static const ReceiptCurrencyPreset lyd = ReceiptCurrencyPreset(
    code: 'LYD',
    decimalDigits: 3,
    roundingMode: ReceiptRoundingMode.downwardTruncation,
  );

  /// United States Dollar (`USD`) — 2 decimals, `awayFromZero` rounding.
  static const ReceiptCurrencyPreset usd = ReceiptCurrencyPreset(
    code: 'USD',
    decimalDigits: 2,
    roundingMode: ReceiptRoundingMode.awayFromZero,
  );

  /// Euro (`EUR`) — 2 decimals, `awayFromZero` rounding.
  static const ReceiptCurrencyPreset eur = ReceiptCurrencyPreset(
    code: 'EUR',
    decimalDigits: 2,
    roundingMode: ReceiptRoundingMode.awayFromZero,
  );

  /// UAE Dirham (`AED`) — 2 decimals, `awayFromZero` rounding.
  static const ReceiptCurrencyPreset aed = ReceiptCurrencyPreset(
    code: 'AED',
    decimalDigits: 2,
    roundingMode: ReceiptRoundingMode.awayFromZero,
  );

  /// Kuwaiti Dinar (`KWD`) — 3 decimals, `awayFromZero` rounding.
  static const ReceiptCurrencyPreset kwd = ReceiptCurrencyPreset(
    code: 'KWD',
    decimalDigits: 3,
    roundingMode: ReceiptRoundingMode.awayFromZero,
  );

  /// Japanese Yen (`JPY`) — 0 decimals, `awayFromZero` rounding.
  static const ReceiptCurrencyPreset jpy = ReceiptCurrencyPreset(
    code: 'JPY',
    decimalDigits: 0,
    roundingMode: ReceiptRoundingMode.awayFromZero,
  );

  /// Three-letter ISO-4217 currency code (for example `'SAR'`, `'LYD'`, `'USD'`).
  final String code;

  /// Number of fractional digits printed on receipts.
  final int decimalDigits;

  /// Rounding mode applied when quantizing amounts to [decimalDigits].
  final ReceiptRoundingMode roundingMode;

  /// Whether [code] is placed after the formatted Western numeric value.
  final bool symbolPositionSuffix;

  /// Formats [amount] using Western digits (`0123456789`) and this preset's
  /// [decimalDigits] and [roundingMode].
  String format(
    ReceiptDecimal amount, {
    String thousandSeparator = ',',
    bool includeCurrencyCode = true,
  }) {
    final numeric = amount.format(
      decimalDigits: decimalDigits,
      roundingMode: roundingMode,
      thousandSeparator: thousandSeparator,
    );
    if (!includeCurrencyCode || code.isEmpty) return numeric;
    return symbolPositionSuffix ? '$numeric $code' : '$code $numeric';
  }
}
