import 'dart:typed_data';
import 'dart:ui' show TextDirection;

import 'package:flutter_test/flutter_test.dart';
import 'package:thermal_receipt_kit/thermal_receipt_kit.dart';

void main() {
  group('ReceiptDocument JSON Serialization', () {
    test(
      'round-trips all 9 ReceiptNode types and paper roll specs cleanly',
      () {
        final tinyLogo = Uint8List.fromList(List<int>.filled(4 * 4 * 4, 32));
        final builder =
            ReceiptDocumentBuilder(
                paper: PaperRollSpec.mm58,
                style: const ReceiptStyle(
                  baseFontSize: 20,
                  lineHeight: 1.25,
                  defaultDirection: TextDirection.rtl,
                  fontFamilyFallback: <String>['Cairo'],
                ),
              )
              ..badge('TAX INVOICE | فاتورة ضريبية')
              ..heading('محمصة النخبة')
              ..text(
                'فرع الرياض - طريق الملك فهد',
                direction: TextDirection.rtl,
                align: ReceiptTextAlign.center,
                underline: true,
              )
              ..image(
                width: 4,
                height: 4,
                rgbaBytes: tinyLogo,
                targetWidthPx: 64,
              )
              ..divider(style: ReceiptDividerStyle.doubleLine)
              ..bidiRow(
                leftText: '2x Flat White',
                centerText: '32.00',
                rightText: '2× فلات وايت',
                bold: true,
              )
              ..table(
                showOuterBorder: true,
                columnFlexes: const <int>[5, 2, 3],
                rows: const <ReceiptTableRow>[
                  ReceiptTableRow(
                    isHeader: true,
                    inverted: true,
                    cells: <ReceiptSpan>[
                      ReceiptSpan('Item'),
                      ReceiptSpan('Qty', align: ReceiptTextAlign.center),
                      ReceiptSpan('Price', align: ReceiptTextAlign.end),
                    ],
                  ),
                  ReceiptTableRow(
                    showBottomBorder: true,
                    cells: <ReceiptSpan>[
                      ReceiptSpan('V60 Ethiopian'),
                      ReceiptSpan('1', align: ReceiptTextAlign.center),
                      ReceiptSpan(
                        '24.00',
                        align: ReceiptTextAlign.end,
                        bold: true,
                      ),
                    ],
                  ),
                ],
              )
              ..spacer(10)
              ..keyValue(
                label: 'Grand Total / الإجمالي',
                value: '56.00 SAR',
                bold: true,
                dottedLeader: true,
              )
              ..tlvInvoiceQr(
                sellerName: 'Roastery',
                taxNumber: '300123456700003',
                timestampIsoUtc: '2026-12-31T12:00:00Z',
                totalWithTax: '56.00',
                taxAmount: '7.30',
                caption: 'Scan to verify e-invoice',
              )
              ..barcode(
                '590123412345',
                symbology: ReceiptBarcodeSymbology.ean13,
                heightPx: 48,
              );

        final original = builder.build();
        final jsonStr = original.toJsonString(pretty: true);
        final hydrated = ReceiptDocument.fromJsonString(jsonStr);

        expect(hydrated.paper, PaperRollSpec.mm58);
        expect(hydrated.paper.bytesPerRow, 48);
        expect(hydrated.style.baseFontSize, 20);
        expect(hydrated.style.defaultDirection, TextDirection.rtl);
        expect(hydrated.nodes.length, original.nodes.length);
        expect(
          hydrated.nodes.map((n) => n.type).toList(),
          original.nodes.map((n) => n.type).toList(),
        );

        final reEncoded = hydrated.toJsonString(pretty: true);
        expect(reEncoded, jsonStr);
      },
    );

    test('validates malformed JSON nodes and mismatched RGBA image sizes', () {
      expect(
        () => ReceiptNode.fromJson(const <String, Object?>{'type': 'unknown'}),
        throwsFormatException,
      );
      expect(
        () => ReceiptDocument.fromJsonString('[1, 2, 3]'),
        throwsFormatException,
      );
      expect(
        () => ReceiptImageNode(width: 4, height: 4, rgbaBytes: Uint8List(10)),
        throwsArgumentError,
      );
    });
  });
}
