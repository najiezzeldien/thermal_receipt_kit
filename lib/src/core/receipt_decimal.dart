import 'package:flutter/foundation.dart';

import 'receipt_rounding_mode.dart';
import 'western_digits_normalizer.dart';

/// Exact base-10 arbitrary-precision decimal backed by [BigInt].
///
/// Prevents IEEE-754 binary floating-point rounding drift (such as
/// `0.1 + 0.2 != 0.3`) across POS line items, discounts, VAT calculations, and
/// grand totals.
@immutable
class ReceiptDecimal implements Comparable<ReceiptDecimal> {
  const ReceiptDecimal._(this._unscaled, this._scale);

  /// Creates an exact decimal from an integer [value].
  ///
  /// Throws an [ArgumentError] on Web JS runtimes if [value] is non-finite.
  factory ReceiptDecimal.fromInt(int value) {
    if (!value.isFinite) {
      throw ArgumentError.value(value, 'value', 'Must be a finite integer.');
    }
    return ReceiptDecimal._(BigInt.from(value), 0);
  }

  /// Creates a decimal from [unscaled] minor units and a non-negative [scale].
  ///
  /// Throws an [ArgumentError] if [scale] is negative.
  factory ReceiptDecimal.fromMinorUnits(BigInt unscaled, {int scale = 2}) {
    if (scale < 0) {
      throw ArgumentError.value(scale, 'scale', 'Scale must be non-negative.');
    }
    return ReceiptDecimal._(unscaled, scale)._trimTrailingZeros();
  }

  /// Zero (`0`).
  static final ReceiptDecimal zero = ReceiptDecimal._(BigInt.zero, 0);

  /// One (`1`).
  static final ReceiptDecimal one = ReceiptDecimal._(BigInt.one, 0);

  final BigInt _unscaled;
  final int _scale;

  /// Unscaled integer representation (`value == unscaled * 10^(-scale)`).
  BigInt get unscaled => _unscaled;

  /// Number of digits to the right of the decimal point.
  int get scale => _scale;

  /// Whether this decimal equals zero.
  bool get isZero => _unscaled == BigInt.zero;

  /// Whether this decimal is strictly less than zero.
  bool get isNegative => _unscaled.isNegative;

  static const int _maxSafeIntegerBits = 53;

  /// Returns this value as an `int` when it is integral and safely
  /// representable across native and Web/WebAssembly runtimes, or `null`
  /// otherwise.
  int? toSafeInt() {
    if (_scale != 0 || _unscaled.bitLength > _maxSafeIntegerBits) return null;
    return _unscaled.toInt();
  }

  /// Parses [input] into an exact [ReceiptDecimal].
  ///
  /// Automatically normalizes Arabic-Indic (`٠-٩`) and Eastern Arabic-Indic
  /// (`۰-۹`) digits and strips grouping commas.
  ///
  /// Throws a [FormatException] if [input] is not a valid base-10 literal.
  static ReceiptDecimal parse(String input) {
    final parsed = tryParse(input);
    if (parsed == null) {
      throw FormatException('Invalid decimal literal', input);
    }
    return parsed;
  }

  /// Attempts to parse [input] into a [ReceiptDecimal], returning `null` if
  /// conversion fails.
  static ReceiptDecimal? tryParse(Object? input) {
    if (input == null) return null;
    if (input is ReceiptDecimal) return input;
    if (input is BigInt) return ReceiptDecimal._(input, 0);
    if (input is num) {
      if (!input.isFinite) return null;
      if (input is int) return ReceiptDecimal.fromInt(input);
      return tryParse(input.toString());
    }

    final normalized = WesternDigitsNormalizer.normalize(input.toString())
        .replaceAll(',', '')
        .replaceAll('\u066C', '')
        .replaceAll('\u066B', '.')
        .trim();
    if (normalized.isEmpty) return null;

    var text = normalized;
    var exponentOffset = 0;
    final expIndex = text.toLowerCase().indexOf('e');
    if (expIndex != -1) {
      final expPart = int.tryParse(text.substring(expIndex + 1));
      if (expPart == null || expPart.abs() > _maxExponentMagnitude) {
        return null;
      }
      exponentOffset = expPart;
      text = text.substring(0, expIndex);
    }

    var negative = false;
    if (text.startsWith('-')) {
      negative = true;
      text = text.substring(1);
    } else if (text.startsWith('+')) {
      text = text.substring(1);
    }
    if (text.isEmpty) return null;

    final parts = text.split('.');
    if (parts.length > 2) return null;

    final intPart = parts[0].isEmpty ? '0' : parts[0];
    final fracPart = parts.length == 2 ? parts[1] : '';
    if (!_digitsOnlyRegex.hasMatch(intPart) ||
        (fracPart.isNotEmpty && !_digitsOnlyRegex.hasMatch(fracPart))) {
      return null;
    }

    var rawBigInt = BigInt.tryParse('$intPart$fracPart');
    if (rawBigInt == null) return null;
    if (negative && rawBigInt != BigInt.zero) {
      rawBigInt = -rawBigInt;
    }

    var effectiveScale = fracPart.length - exponentOffset;
    if (effectiveScale < 0) {
      rawBigInt *= _pow10(-effectiveScale);
      effectiveScale = 0;
    }

    return ReceiptDecimal._(rawBigInt, effectiveScale)._trimTrailingZeros();
  }

  static final RegExp _digitsOnlyRegex = RegExp(r'^\d+$');
  static const int _maxExponentMagnitude = 400;

  static BigInt _pow10(int exponent) => BigInt.from(10).pow(exponent);

  ReceiptDecimal _trimTrailingZeros() {
    if (_unscaled == BigInt.zero) return zero;
    var currentUnscaled = _unscaled;
    var currentScale = _scale;
    final ten = BigInt.from(10);
    while (currentScale > 0 && currentUnscaled % ten == BigInt.zero) {
      currentUnscaled ~/= ten;
      currentScale--;
    }
    return ReceiptDecimal._(currentUnscaled, currentScale);
  }

  /// Adds [other] to this decimal.
  ReceiptDecimal operator +(ReceiptDecimal other) {
    final targetScale = _scale > other._scale ? _scale : other._scale;
    return ReceiptDecimal._(
      _upscale(targetScale) + other._upscale(targetScale),
      targetScale,
    )._trimTrailingZeros();
  }

  /// Subtracts [other] from this decimal.
  ReceiptDecimal operator -(ReceiptDecimal other) {
    final targetScale = _scale > other._scale ? _scale : other._scale;
    return ReceiptDecimal._(
      _upscale(targetScale) - other._upscale(targetScale),
      targetScale,
    )._trimTrailingZeros();
  }

  /// Negates this decimal.
  ReceiptDecimal operator -() =>
      isZero ? zero : ReceiptDecimal._(-_unscaled, _scale);

  /// Multiplies this decimal by [other].
  ReceiptDecimal operator *(ReceiptDecimal other) => ReceiptDecimal._(
    _unscaled * other._unscaled,
    _scale + other._scale,
  )._trimTrailingZeros();

  /// Divides this decimal by [other] quantized to [scale] fractional places
  /// using [roundingMode].
  ///
  /// Throws an [UnsupportedError] when [other] is zero.
  ReceiptDecimal divide(
    ReceiptDecimal other, {
    int scale = 6,
    ReceiptRoundingMode roundingMode = ReceiptRoundingMode.awayFromZero,
  }) {
    if (other.isZero) {
      throw UnsupportedError('Division by zero in ReceiptDecimal.divide.');
    }
    if (scale < 0) {
      throw ArgumentError.value(scale, 'scale', 'Scale must be non-negative.');
    }
    final shift = scale + other._scale - _scale;
    final numerator = shift >= 0 ? _unscaled * _pow10(shift) : _unscaled;
    final denominator = shift >= 0
        ? other._unscaled
        : other._unscaled * _pow10(-shift);
    final quotient = _divideRounded(numerator, denominator, roundingMode);
    return ReceiptDecimal._(quotient, scale)._trimTrailingZeros();
  }

  /// Quantizes this decimal to [decimalDigits] fractional places using
  /// [roundingMode].
  ReceiptDecimal round({
    int decimalDigits = 2,
    ReceiptRoundingMode roundingMode = ReceiptRoundingMode.awayFromZero,
  }) {
    if (decimalDigits < 0) {
      throw ArgumentError.value(
        decimalDigits,
        'decimalDigits',
        'decimalDigits must be non-negative.',
      );
    }
    if (_scale <= decimalDigits) return this;
    final divisor = _pow10(_scale - decimalDigits);
    final roundedUnscaled = _divideRounded(_unscaled, divisor, roundingMode);
    return ReceiptDecimal._(
      roundedUnscaled,
      decimalDigits,
    )._trimTrailingZeros();
  }

  static BigInt _divideRounded(
    BigInt numerator,
    BigInt denominator,
    ReceiptRoundingMode mode,
  ) {
    final negativeResult = numerator.isNegative != denominator.isNegative;
    final absNum = numerator.abs();
    final absDen = denominator.abs();
    var quotient = absNum ~/ absDen;
    final remainder = absNum % absDen;

    if (remainder != BigInt.zero) {
      final comparison = (remainder * BigInt.two).compareTo(absDen);
      final shouldIncrement = switch (mode) {
        ReceiptRoundingMode.downwardTruncation => false,
        ReceiptRoundingMode.awayFromZero => comparison >= 0,
        ReceiptRoundingMode.halfEven =>
          comparison > 0 || (comparison == 0 && quotient.isOdd),
      };
      if (shouldIncrement) {
        quotient += BigInt.one;
      }
    }

    return negativeResult && quotient != BigInt.zero ? -quotient : quotient;
  }

  /// Formats this decimal using standard Western numerals (`0123456789`).
  String format({
    int? decimalDigits,
    ReceiptRoundingMode roundingMode = ReceiptRoundingMode.awayFromZero,
    String thousandSeparator = '',
  }) {
    final targetScale = decimalDigits ?? _scale;
    final quantized = decimalDigits != null
        ? round(decimalDigits: decimalDigits, roundingMode: roundingMode)
        : this;
    final scaledBigInt = quantized._upscale(targetScale);
    final isNeg = scaledBigInt.isNegative;
    final digits = scaledBigInt.abs().toString().padLeft(targetScale + 1, '0');

    final splitIndex = digits.length - targetScale;
    var integerPart = digits.substring(0, splitIndex);
    final fractionalPart = targetScale > 0 ? digits.substring(splitIndex) : '';

    if (thousandSeparator.isNotEmpty && integerPart.length > 3) {
      final buffer = StringBuffer();
      for (var i = 0; i < integerPart.length; i++) {
        if (i > 0 && (integerPart.length - i) % 3 == 0) {
          buffer.write(thousandSeparator);
        }
        buffer.write(integerPart[i]);
      }
      integerPart = buffer.toString();
    }

    final sign = isNeg ? '-' : '';
    return targetScale > 0
        ? '$sign$integerPart.$fractionalPart'
        : '$sign$integerPart';
  }

  /// Converts this decimal to integer minor units at [decimalDigits].
  BigInt toMinorUnits({
    int decimalDigits = 2,
    ReceiptRoundingMode roundingMode = ReceiptRoundingMode.awayFromZero,
  }) => round(
    decimalDigits: decimalDigits,
    roundingMode: roundingMode,
  )._upscale(decimalDigits);

  BigInt _upscale(int targetScale) {
    if (targetScale == _scale) return _unscaled;
    if (targetScale > _scale) {
      return _unscaled * _pow10(targetScale - _scale);
    }
    return _unscaled ~/ _pow10(_scale - targetScale);
  }

  /// Whether this decimal is greater than [other].
  bool operator >(ReceiptDecimal other) => compareTo(other) > 0;

  /// Whether this decimal is greater than or equal to [other].
  bool operator >=(ReceiptDecimal other) => compareTo(other) >= 0;

  /// Whether this decimal is less than [other].
  bool operator <(ReceiptDecimal other) => compareTo(other) < 0;

  /// Whether this decimal is less than or equal to [other].
  bool operator <=(ReceiptDecimal other) => compareTo(other) <= 0;

  @override
  int compareTo(ReceiptDecimal other) {
    final targetScale = _scale > other._scale ? _scale : other._scale;
    return _upscale(targetScale).compareTo(other._upscale(targetScale));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReceiptDecimal && compareTo(other) == 0);

  @override
  int get hashCode {
    final canonical = _trimTrailingZeros();
    return Object.hash(canonical._unscaled, canonical._scale);
  }

  @override
  String toString() => format();
}
