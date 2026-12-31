import 'package:flutter_test/flutter_test.dart';
import 'package:thermal_receipt_kit/thermal_receipt_kit.dart';

void main() {
  group('Barcode1dEncoder', () {
    test('encodes Code 128-B with exact module length 11*(N+2)+13', () {
      const payload = 'INV-2026-01';
      final modules = Barcode1dEncoder.encodeCode128B(payload);
      expect(modules.length, (11 * (payload.length + 2)) + 13);
      expect(modules.first, isTrue);
      expect(modules.last, isTrue);
    });

    test('rejects empty or non-ASCII Code 128-B payloads', () {
      expect(() => Barcode1dEncoder.encodeCode128B(''), throwsFormatException);
      expect(
        () => Barcode1dEncoder.encodeCode128B('فاتورة'),
        throwsFormatException,
      );
    });

    test(
      'encodes EAN-13 (95 modules) and EAN-8 (67 modules) with GS1 check digit',
      () {
        final ean13From12 = Barcode1dEncoder.encodeEan13('590123412345');
        final ean13From13 = Barcode1dEncoder.encodeEan13('5901234123457');
        expect(ean13From12.length, 95);
        expect(ean13From13, ean13From12);

        expect(
          () => Barcode1dEncoder.encodeEan13('5901234123450'),
          throwsFormatException,
        );

        final ean8From7 = Barcode1dEncoder.encodeEan8('٩٦٣٨٥٠٧');
        final ean8From8 = Barcode1dEncoder.encodeEan8('96385074');
        expect(ean8From7.length, 67);
        expect(ean8From8, ean8From7);
      },
    );
  });

  group('QrCodeEncoder', () {
    test(
      'encodes compact URL into Version 1 or 2 with valid 7x7 finder corners',
      () {
        final matrix = QrCodeEncoder.encode(
          'https://pub.dev',
          errorCorrection: ReceiptQrErrorCorrection.low,
        );
        expect(matrix.version, 1);
        expect(matrix.size, 21);

        // Top-left, top-right, and bottom-left 7x7 finder centers must be dark:
        expect(matrix.isDark(3, 3), isTrue);
        expect(matrix.isDark(3, matrix.size - 4), isTrue);
        expect(matrix.isDark(matrix.size - 4, 3), isTrue);
        // Fixed dark module at (size - 8, 8):
        expect(matrix.isDark(matrix.size - 8, 8), isTrue);
      },
    );

    test('scales automatically to multi-block versions for UTF-8 TLV Base64 payloads', () {
      final tlv = ReceiptTlvCodec.encodeInvoiceQr(
        sellerName: 'شركة النخبة للتقنية المتقدمة والمطاعم العالمية المحدودة',
        taxNumber: '300123456700003',
        timestampIsoUtc: '2026-12-31T14:30:00Z',
        totalWithTax: '1426.00',
        taxAmount: '186.00',
        xmlHashBase64: 'c2hhMjU2LWhhc2gtb2YtdWJsLTIuMS14bWwtcGF5bG9hZA==',
      );
      for (final ecc in ReceiptQrErrorCorrection.values) {
        final matrix = QrCodeEncoder.encode(tlv, errorCorrection: ecc);
        expect(matrix.version, greaterThanOrEqualTo(7));
        expect(matrix.size, 17 + (4 * matrix.version));
        expect(matrix.isDark(matrix.size - 8, 8), isTrue);
      }
    });

    test('throws ArgumentError when payload exceeds Version 20 capacity', () {
      expect(
        () => QrCodeEncoder.encode(
          'X' * 1200,
          errorCorrection: ReceiptQrErrorCorrection.high,
        ),
        throwsArgumentError,
      );
    });
  });
}
