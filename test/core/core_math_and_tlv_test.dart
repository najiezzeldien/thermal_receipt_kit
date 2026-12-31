import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:thermal_receipt_kit/thermal_receipt_kit.dart';

void main() {
  group('WesternDigitsNormalizer', () {
    test('normalizes Arabic-Indic and Eastern Arabic-Indic digits to 0-9', () {
      expect(
        WesternDigitsNormalizer.normalize('فاتورة ١٢٣٤٥ - ۰۶۷۸۹'),
        'فاتورة 12345 - 06789',
      );
      expect(WesternDigitsNormalizer.normalize('INV-2026'), 'INV-2026');
      expect(WesternDigitsNormalizer.normalize(''), '');
      expect(WesternDigitsNormalizer.padInt(7, 3), '007');
    });
  });

  group('ReceiptDecimal & ReceiptCurrencyPreset', () {
    test('eliminates IEEE-754 floating-point drift (0.1 + 0.2 == 0.3)', () {
      final sum = ReceiptDecimal.parse('0.1') + ReceiptDecimal.parse('0.2');
      expect(sum, ReceiptDecimal.parse('0.3'));
      expect(sum.format(decimalDigits: 2), '0.30');
    });

    test('parses Arabic-Indic literals with localized decimal separators', () {
      final value = ReceiptDecimal.parse('١٬٢٥٠٫٧٥');
      expect(value.format(decimalDigits: 2), '1250.75');
      expect(value.toMinorUnits(decimalDigits: 2), BigInt.from(125075));
    });

    test('applies SAR awayFromZero and LYD downwardTruncation rules', () {
      final rawVat =
          ReceiptDecimal.parse('1250.50') * ReceiptDecimal.parse('0.15');
      expect(rawVat.format(), '187.575');
      expect(ReceiptCurrencyPreset.sar.format(rawVat), '187.58 SAR');

      final walletLyd = ReceiptDecimal.parse('99.9999');
      expect(ReceiptCurrencyPreset.lyd.format(walletLyd), '99.999 LYD');

      final yen = ReceiptDecimal.parse('1499.6');
      expect(ReceiptCurrencyPreset.jpy.format(yen), '1,500 JPY');
    });

    test('supports halfEven rounding, division, negation, and comparisons', () {
      expect(
        ReceiptDecimal.parse(
          '2.345',
        ).format(decimalDigits: 2, roundingMode: ReceiptRoundingMode.halfEven),
        '2.34',
      );
      expect(
        ReceiptDecimal.parse(
          '2.355',
        ).format(decimalDigits: 2, roundingMode: ReceiptRoundingMode.halfEven),
        '2.36',
      );

      final third = ReceiptDecimal.one.divide(
        ReceiptDecimal.fromInt(3),
        scale: 4,
      );
      expect(third.format(), '0.3333');
      expect(
        () => ReceiptDecimal.one.divide(ReceiptDecimal.zero),
        throwsUnsupportedError,
      );

      final neg = -ReceiptDecimal.parse('42.50');
      expect(neg.isNegative, isTrue);
      expect(neg < ReceiptDecimal.zero, isTrue);
      expect(ReceiptDecimal.fromInt(10).toSafeInt(), 10);
      expect(
        ReceiptDecimal.fromMinorUnits(BigInt.from(1250), scale: 2),
        ReceiptDecimal.parse('12.5'),
      );
    });
  });

  group('ReceiptTimezone', () {
    test('converts UTC timestamps to Asia/Riyadh and Africa/Tripoli in Western digits', () {
      final utc = DateTime.utc(2026, 12, 31, 22, 15, 9);
      expect(ReceiptTimezone.utc.formatTimestamp(utc), '2026-12-31 22:15:09');
      expect(
        ReceiptTimezone.asiaRiyadh.formatTimestamp(utc),
        '2027-01-01 01:15:09',
      );
      expect(
        ReceiptTimezone.africaTripoli.formatTimestamp(
          utc,
          includeSeconds: false,
        ),
        '2027-01-01 00:15',
      );
    });
  });

  group('ReceiptTlvCodec', () {
    test('uses UTF-8 byte lengths for Arabic seller names and round-trips Tags 1..9', () {
      const seller = 'محمصة النخبة Roastery';
      final utf8Len = utf8.encode(seller).length;
      expect(utf8Len, greaterThan(seller.length));

      final sig = Uint8List.fromList(const <int>[1, 2, 3, 4, 5]);
      final pubKey = Uint8List.fromList(const <int>[9, 8, 7]);
      final certSig = Uint8List.fromList(const <int>[11, 22]);

      final b64 = ReceiptTlvCodec.encodeInvoiceQr(
        sellerName: seller,
        taxNumber: '٣٠٠١٢٣٤٥٦٧٠٠٠٠٣',
        timestampIsoUtc: '2026-12-31T11:30:00Z',
        totalWithTax: '٥١.٧٥',
        taxAmount: '٦.٧٥',
        xmlHashBase64: 'HASH_B64',
        ecdsaSignatureBytes: sig,
        publicKeyBytes: pubKey,
        certificateSignatureBytes: certSig,
      );

      final decoded = ReceiptTlvCodec.decodeBase64(b64);
      expect(decoded.length, 9);
      expect(decoded[0].tag, 1);
      expect(decoded[0].byteLength, utf8Len);
      expect(decoded[0].value, seller);
      expect(decoded[1].value, '300123456700003');
      expect(decoded[3].value, '51.75');
      expect(decoded[4].value, '6.75');
      expect(decoded[5].value, 'HASH_B64');
      expect(decoded[6].valueBytes, sig);
      expect(decoded[7].valueBytes, pubKey);
      expect(decoded[8].valueBytes, certSig);
    });

    test(
      'rejects invalid tags, >255 byte values, and truncated TLV streams',
      () {
        expect(() => ReceiptTlvField(tag: 0, value: 'x'), throwsRangeError);
        expect(
          () => ReceiptTlvField(tag: 1, value: 'A' * 256),
          throwsRangeError,
        );
        expect(
          () => ReceiptTlvCodec.decodeBytes(Uint8List.fromList(const <int>[1])),
          throwsFormatException,
        );
        expect(
          () => ReceiptTlvCodec.decodeBytes(
            Uint8List.fromList(const <int>[1, 10, 65, 66]),
          ),
          throwsFormatException,
        );
      },
    );
  });
}
