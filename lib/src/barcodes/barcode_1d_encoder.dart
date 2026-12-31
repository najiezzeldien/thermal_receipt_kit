import '../core/western_digits_normalizer.dart';
import '../models/receipt_barcode_symbology.dart';

/// Pure-Dart zero-dependency 1D linear barcode encoder producing exact module
/// bar sequences (`true` = dark bar, `false` = light space).
abstract final class Barcode1dEncoder {
  /// Encodes [data] using [symbology] into a 1D boolean module sequence.
  ///
  /// Throws a [FormatException] when [data] is empty or violates [symbology]'s
  /// character set or length rules.
  static List<bool> encode(String data, ReceiptBarcodeSymbology symbology) =>
      switch (symbology) {
        ReceiptBarcodeSymbology.code128 => encodeCode128B(data),
        ReceiptBarcodeSymbology.ean13 => encodeEan13(data),
        ReceiptBarcodeSymbology.ean8 => encodeEan8(data),
      };

  /// Encodes printable ASCII (`32..126`) [data] using `Code 128` Subset B.
  static List<bool> encodeCode128B(String data) {
    final normalized = WesternDigitsNormalizer.normalize(data);
    if (normalized.isEmpty) {
      throw const FormatException('Code 128 payload cannot be empty.');
    }

    const startCodeB = 104;
    const stopCode = 106;
    final values = <int>[startCodeB];
    var checksum = startCodeB;

    for (var i = 0; i < normalized.length; i++) {
      final ascii = normalized.codeUnitAt(i);
      if (ascii < 32 || ascii > 126) {
        throw FormatException(
          'Code 128-B supports printable ASCII 32..126; '
          'found U+${ascii.toRadixString(16).toUpperCase()} at index $i.',
          normalized,
        );
      }
      final symbolValue = ascii - 32;
      values.add(symbolValue);
      checksum += symbolValue * (i + 1);
    }

    values
      ..add(checksum % 103)
      ..add(stopCode);

    final modules = <bool>[];
    for (final symbol in values) {
      final widths = _code128Widths[symbol];
      var isBar = true;
      for (var i = 0; i < widths.length; i++) {
        final count = widths.codeUnitAt(i) - 0x30;
        for (var k = 0; k < count; k++) {
          modules.add(isBar);
        }
        isBar = !isBar;
      }
    }
    return modules;
  }

  /// Encodes 12 payload digits (or 13 digits including check digit) as `EAN-13`.
  static List<bool> encodeEan13(String data) {
    final digits = _extractDigits(data, 'EAN-13');
    final full13 = switch (digits.length) {
      12 => [...digits, computeEanCheckDigit(digits)],
      13 => _verifyCheckDigit(digits, 'EAN-13'),
      _ => throw FormatException(
        'EAN-13 requires 12 or 13 digits; got ${digits.length}.',
        data,
      ),
    };

    final parityPattern = _ean13FirstDigitParity[full13[0]];
    final modules = <bool>[true, false, true]; // Start guard 101

    for (var i = 0; i < 6; i++) {
      final digit = full13[i + 1];
      final pattern =
          parityPattern.codeUnitAt(i) ==
              0x47 // 'G'
          ? _eanGCodes[digit]
          : _eanLCodes[digit];
      _appendBitString(modules, pattern);
    }

    modules.addAll(const <bool>[
      false,
      true,
      false,
      true,
      false,
    ]); // Center 01010

    for (var i = 7; i < 13; i++) {
      _appendBitString(modules, _eanRCodes[full13[i]]);
    }

    modules.addAll(const <bool>[true, false, true]); // End guard 101
    return modules;
  }

  /// Encodes 7 payload digits (or 8 digits including check digit) as `EAN-8`.
  static List<bool> encodeEan8(String data) {
    final digits = _extractDigits(data, 'EAN-8');
    final full8 = switch (digits.length) {
      7 => [...digits, computeEanCheckDigit(digits)],
      8 => _verifyCheckDigit(digits, 'EAN-8'),
      _ => throw FormatException(
        'EAN-8 requires 7 or 8 digits; got ${digits.length}.',
        data,
      ),
    };

    final modules = <bool>[true, false, true]; // Start guard 101
    for (var i = 0; i < 4; i++) {
      _appendBitString(modules, _eanLCodes[full8[i]]);
    }
    modules.addAll(const <bool>[
      false,
      true,
      false,
      true,
      false,
    ]); // Center 01010
    for (var i = 4; i < 8; i++) {
      _appendBitString(modules, _eanRCodes[full8[i]]);
    }
    modules.addAll(const <bool>[true, false, true]); // End guard 101
    return modules;
  }

  /// Computes the GS1 modulo-10 check digit for 7 (`EAN-8`) or 12 (`EAN-13`)
  /// payload [digits].
  static int computeEanCheckDigit(List<int> digits) {
    var sum = 0;
    var weightThree = true;
    for (var i = digits.length - 1; i >= 0; i--) {
      sum += digits[i] * (weightThree ? 3 : 1);
      weightThree = !weightThree;
    }
    return (10 - (sum % 10)) % 10;
  }

  static List<int> _extractDigits(String raw, String label) {
    final normalized = WesternDigitsNormalizer.normalize(raw.trim());
    final digits = <int>[];
    for (var i = 0; i < normalized.length; i++) {
      final code = normalized.codeUnitAt(i);
      if (code < 0x30 || code > 0x39) {
        throw FormatException('$label accepts digits 0..9 only.', raw);
      }
      digits.add(code - 0x30);
    }
    return digits;
  }

  static List<int> _verifyCheckDigit(List<int> digits, String label) {
    final expected = computeEanCheckDigit(digits.sublist(0, digits.length - 1));
    final actual = digits.last;
    if (expected != actual) {
      throw FormatException(
        '$label check digit mismatch: expected $expected, got $actual.',
      );
    }
    return digits;
  }

  static void _appendBitString(List<bool> target, String bits) {
    for (var i = 0; i < bits.length; i++) {
      target.add(bits.codeUnitAt(i) == 0x31);
    }
  }

  static const List<String> _ean13FirstDigitParity = <String>[
    'LLLLLL',
    'LLGLGG',
    'LLGGLG',
    'LLGGGL',
    'LGLLGG',
    'LGGLLG',
    'LGGGLL',
    'LGLGLG',
    'LGLGGL',
    'LGGLGL',
  ];

  static const List<String> _eanLCodes = <String>[
    '0001101',
    '0011001',
    '0010011',
    '0111101',
    '0100011',
    '0110001',
    '0101111',
    '0111011',
    '0110111',
    '0001011',
  ];

  static const List<String> _eanGCodes = <String>[
    '0100111',
    '0110011',
    '0011011',
    '0100001',
    '0011101',
    '0111001',
    '0000101',
    '0010001',
    '0001001',
    '0010111',
  ];

  static const List<String> _eanRCodes = <String>[
    '1110010',
    '1100110',
    '1101100',
    '1000010',
    '1011100',
    '1001110',
    '1010000',
    '1000100',
    '1001000',
    '1110100',
  ];

  static const List<String> _code128Widths = <String>[
    '212222',
    '222122',
    '222221',
    '121223',
    '121322',
    '131222',
    '122213',
    '122312',
    '132212',
    '221213',
    '221312',
    '231212',
    '112232',
    '122132',
    '122231',
    '113222',
    '123122',
    '123221',
    '223211',
    '221132',
    '221231',
    '213212',
    '223112',
    '312131',
    '311222',
    '321122',
    '321221',
    '312212',
    '322112',
    '322211',
    '212123',
    '212321',
    '232121',
    '111323',
    '131123',
    '131321',
    '112313',
    '132113',
    '132311',
    '211313',
    '231113',
    '231311',
    '112133',
    '112331',
    '132131',
    '113123',
    '113321',
    '133121',
    '313121',
    '211331',
    '231131',
    '213113',
    '213311',
    '213131',
    '311123',
    '311321',
    '331121',
    '312113',
    '312311',
    '332111',
    '314111',
    '221411',
    '431111',
    '111224',
    '111422',
    '121124',
    '121421',
    '141122',
    '141221',
    '112214',
    '112412',
    '122114',
    '122411',
    '142112',
    '142211',
    '241211',
    '221114',
    '413111',
    '241112',
    '134111',
    '111242',
    '121142',
    '121241',
    '114212',
    '124112',
    '124211',
    '411212',
    '421112',
    '421211',
    '212141',
    '214121',
    '412121',
    '111143',
    '111341',
    '131141',
    '114113',
    '114311',
    '411113',
    '411311',
    '113141',
    '114131',
    '311141',
    '411131',
    '211412',
    '211214',
    '211232',
    '2331112',
  ];
}
