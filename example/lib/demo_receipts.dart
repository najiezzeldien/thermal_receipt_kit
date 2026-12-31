import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show TextDirection;

import 'package:thermal_receipt_kit/thermal_receipt_kit.dart';

/// Pre-built Clean-Room showcase receipt generators for the interactive studio.
abstract final class DemoReceipts {
  static final Uint8List _cachedEmblem96 = _generateRoasteryEmblemRgba(96);

  /// Returns a smooth radial grayscale coffee-roastery emblem (`RGBA`)
  /// showcasing the visual difference between Threshold, Atkinson,
  /// Floyd-Steinberg, and Ordered Bayer 1-bit thermal halftoning.
  static Uint8List buildRoasteryEmblemRgba({int size = 96}) =>
      size == 96 ? _cachedEmblem96 : _generateRoasteryEmblemRgba(size);

  static Uint8List _generateRoasteryEmblemRgba(int size) {
    final bytes = Uint8List(size * size * 4);
    final center = (size - 1) / 2.0;
    final maxR = center;

    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        final dx = x - center;
        final dy = y - center;
        final dist = math.sqrt((dx * dx) + (dy * dy));
        final idx = ((y * size) + x) * 4;

        if (dist > maxR) {
          bytes[idx] = 255;
          bytes[idx + 1] = 255;
          bytes[idx + 2] = 255;
          bytes[idx + 3] = 0;
          continue;
        }

        final ring = (dist / maxR);
        int shade;
        if (ring > 0.86) {
          shade = 22;
        } else if (ring > 0.78) {
          shade = 245;
        } else {
          // Smooth shaded coffee bean core gradient:
          final beanCurve = (dx + (dy * 0.35)).abs() / (maxR * 0.16);
          if (beanCurve < 1.0 && dist < maxR * 0.52) {
            shade = 240;
          } else {
            shade = (35 + (ring * 190)).round().clamp(20, 235);
          }
        }
        bytes[idx] = shade;
        bytes[idx + 1] = shade;
        bytes[idx + 2] = shade;
        bytes[idx + 3] = 255;
      }
    }
    return bytes;
  }

  /// Tab 1: Dual-Language (`EN + AR` BiDi) Specialty Café POS Receipt.
  static ReceiptDocument buildBidiCafeReceipt(PaperRollSpec paper) {
    final issuedAt = DateTime.utc(2026, 12, 31, 11, 42, 18);
    final item1 = ReceiptDecimal.parse('36.00');
    final item2 = ReceiptDecimal.parse('22.00');
    final item3 = ReceiptDecimal.parse('18.50');
    final subtotal = item1 + item2 + item3;
    final vat = (subtotal * ReceiptDecimal.parse('0.15')).round(
      decimalDigits: 2,
      roundingMode: ReceiptRoundingMode.awayFromZero,
    );
    final total = subtotal + vat;

    return (ReceiptDocumentBuilder(paper: paper)
          ..image(
            width: 96,
            height: 96,
            rgbaBytes: buildRoasteryEmblemRgba(),
            targetWidthPx: 88,
          )
          ..spacer(4)
          ..heading('QAHWA & CO. • قهوة النخبة')
          ..text(
            'Riyadh Olaya Dist. • حي العليا - الرياض',
            align: ReceiptTextAlign.center,
            fontSizeDelta: -2,
          )
          ..text(
            'VAT No: 300123456700003 • الرقم الضريبي',
            align: ReceiptTextAlign.center,
            fontSizeDelta: -2,
          )
          ..spacer(4)
          ..badge('SIMPLIFIED TAX INVOICE | فاتورة ضريبية مبسطة')
          ..keyValue(
            label: 'Order #2048',
            value: ReceiptTimezone.asiaRiyadh.formatTimestamp(issuedAt),
            fontSizeDelta: -3,
          )
          ..divider(style: ReceiptDividerStyle.doubleLine)
          ..bidiRow(
            leftText: 'ITEM (EN)',
            centerText: 'SAR',
            rightText: 'الصنف (عربي)',
            bold: true,
            fontSizeDelta: -2,
          )
          ..divider()
          ..bidiRow(
            leftText: '2x Spanish Latte',
            centerText: item1.format(decimalDigits: 2),
            rightText: '2× سبانيش لاتيه',
            bold: true,
          )
          ..bidiRow(
            leftText: '1x Saffron Milk Cake',
            centerText: item2.format(decimalDigits: 2),
            rightText: '1× كيكة الزعفران',
          )
          ..bidiRow(
            leftText: '1x Ethiopian V60',
            centerText: item3.format(decimalDigits: 2),
            rightText: '1× قهوة مقطرة V60',
          )
          ..divider(style: ReceiptDividerStyle.dashed)
          ..keyValue(
            label: 'Subtotal / المجموع الفرعي',
            value: ReceiptCurrencyPreset.sar.format(subtotal),
          )
          ..keyValue(
            label: 'VAT 15% / ضريبة القيمة المضافة',
            value: ReceiptCurrencyPreset.sar.format(vat),
          )
          ..spacer(2)
          ..keyValue(
            label: 'TOTAL / الإجمالي المستحق',
            value: ReceiptCurrencyPreset.sar.format(total),
            bold: true,
            inverted: true,
            fontSizeDelta: 2,
          )
          ..spacer(8)
          ..tlvInvoiceQr(
            sellerName: 'Qahwa & Co. قهوة النخبة',
            taxNumber: '300123456700003',
            timestampIsoUtc: issuedAt.toIso8601String(),
            totalWithTax: total.format(decimalDigits: 2),
            taxAmount: vat.format(decimalDigits: 2),
            moduleSizePx: 4,
            caption: 'UTF-8 TLV E-Invoice QR (Tags 1-5)',
          )
          ..spacer(6)
          ..barcode(
            'POS-2026-2048',
            symbology: ReceiptBarcodeSymbology.code128,
            heightPx: 50,
          ))
        .build();
  }

  /// Tab 2: Interactive Multi-Currency (`SAR` 2-dec vs `LYD` 3-dec) & TLV QR.
  static ({ReceiptDocument document, String tlvBase64})
  buildInteractiveTaxReceipt({
    required PaperRollSpec paper,
    required int quantity,
    required bool useLyd,
  }) {
    final preset = useLyd
        ? ReceiptCurrencyPreset.lyd
        : ReceiptCurrencyPreset.sar;
    final unitPrice = useLyd
        ? ReceiptDecimal.parse('14.3336')
        : ReceiptDecimal.parse('24.50');
    final qtyDec = ReceiptDecimal.fromInt(quantity);
    final rawSubtotal = unitPrice * qtyDec;
    final subtotal = rawSubtotal.round(
      decimalDigits: preset.decimalDigits,
      roundingMode: preset.roundingMode,
    );
    final taxRate = useLyd
        ? ReceiptDecimal.parse('0.00')
        : ReceiptDecimal.parse('0.15');
    final tax = (subtotal * taxRate).round(
      decimalDigits: preset.decimalDigits,
      roundingMode: preset.roundingMode,
    );
    final grandTotal = subtotal + tax;
    final issuedAt = DateTime.utc(2026, 12, 31, 13, 15, 0);
    final tz = useLyd
        ? ReceiptTimezone.africaTripoli
        : ReceiptTimezone.asiaRiyadh;

    final tlvBase64 = ReceiptTlvCodec.encodeInvoiceQr(
      sellerName: 'Al-Nukhba FinTech POS شركة النخبة',
      taxNumber: '310987654300003',
      timestampIsoUtc: issuedAt.toIso8601String(),
      totalWithTax: grandTotal.format(
        decimalDigits: preset.decimalDigits,
        roundingMode: preset.roundingMode,
      ),
      taxAmount: tax.format(
        decimalDigits: preset.decimalDigits,
        roundingMode: preset.roundingMode,
      ),
    );

    final doc =
        (ReceiptDocumentBuilder(paper: paper)
              ..badge('EXACT DECIMAL & TLV LEDGER')
              ..heading('AL-NUKHBA FINTECH POS')
              ..text(
                '${tz.identifier} • ${tz.formatTimestamp(issuedAt)}',
                align: ReceiptTextAlign.center,
                fontSizeDelta: -3,
              )
              ..divider(style: ReceiptDividerStyle.doubleLine)
              ..table(
                columnFlexes: const <int>[5, 2, 3],
                rows: <ReceiptTableRow>[
                  const ReceiptTableRow(
                    isHeader: true,
                    showBottomBorder: true,
                    cells: <ReceiptSpan>[
                      ReceiptSpan('Item / البيان'),
                      ReceiptSpan('Qty', align: ReceiptTextAlign.center),
                      ReceiptSpan('Total', align: ReceiptTextAlign.end),
                    ],
                  ),
                  ReceiptTableRow(
                    cells: <ReceiptSpan>[
                      const ReceiptSpan(
                        'Specialty Coffee Box\nصندوق قهوة مختصة',
                      ),
                      ReceiptSpan('$quantity', align: ReceiptTextAlign.center),
                      ReceiptSpan(
                        subtotal.format(
                          decimalDigits: preset.decimalDigits,
                          roundingMode: preset.roundingMode,
                        ),
                        align: ReceiptTextAlign.end,
                        bold: true,
                      ),
                    ],
                  ),
                ],
              )
              ..divider(style: ReceiptDividerStyle.dashed)
              ..keyValue(
                label: 'Rounding Mode',
                value: preset.roundingMode.name,
                fontSizeDelta: -3,
              )
              ..keyValue(label: 'Tax / الضريبة', value: preset.format(tax))
              ..keyValue(
                label: 'GRAND TOTAL / الصافي',
                value: preset.format(grandTotal),
                bold: true,
                inverted: true,
              )
              ..spacer(6)
              ..qr(
                tlvBase64,
                moduleSizePx: 4,
                caption: 'ISO/IEC 18004 Matrix • ${preset.code}',
              ))
            .build();

    return (document: doc, tlvBase64: tlvBase64);
  }

  /// Tab 3: Global Unicode Torture Test (Zero Codepages).
  static ReceiptDocument buildGlobalUnicodeReceipt(PaperRollSpec paper) =>
      (ReceiptDocumentBuilder(paper: paper)
            ..badge('100% CODEPAGE-FREE UNICODE')
            ..heading('GLOBAL POS HARFBUZZ ENGINE')
            ..divider(style: ReceiptDividerStyle.doubleLine)
            ..bidiRow(
              leftText: 'English (LTR)',
              centerText: '12.00',
              rightText: 'العربية المتصلة (RTL)',
              bold: true,
            )
            ..keyValue(
              label: '日本語 (Japanese CJK)',
              value: '東京スペシャルティ珈琲 1,500 JPY',
            )
            ..keyValue(label: 'हिन्दी (Devanagari)', value: 'मसाला चाय 180.00')
            ..keyValue(
              label: 'Türkçe (Latin Ext)',
              value: 'Fıstıklı Baklava & Çay 95.00',
            )
            ..keyValue(
              label: 'Кириллица (Cyrillic)',
              value: 'Эспрессо Двойной 240.00',
            )
            ..divider(style: ReceiptDividerStyle.dotted)
            ..text(
              'إيصال عربي كامل المحاذاة من اليمين إلى اليسار بالأرقام القياسية (0123456789)',
              direction: TextDirection.rtl,
              align: ReceiptTextAlign.start,
            )
            ..spacer(6)
            ..barcode(
              '590123412345',
              symbology: ReceiptBarcodeSymbology.ean13,
              heightPx: 52,
            ))
          .build();

  /// Tab 4: Concise human-readable JSON Playground sample (without large binary
  /// image Base64 blobs) so every node property is immediately legible and editable.
  static ReceiptDocument buildJsonPlaygroundReceipt(PaperRollSpec paper) =>
      (ReceiptDocumentBuilder(paper: paper)
            ..badge('JSON-DRIVEN POS TEMPLATE')
            ..heading('QAHWA & CO. • قهوة النخبة')
            ..divider(style: ReceiptDividerStyle.doubleLine)
            ..bidiRow(
              leftText: '2x Flat White',
              centerText: '36.00',
              rightText: '2× فلات وايت',
              bold: true,
            )
            ..bidiRow(
              leftText: '1x Pistachio Croissant',
              centerText: '18.00',
              rightText: '1× كرواسون فستق',
            )
            ..divider(style: ReceiptDividerStyle.dashed)
            ..keyValue(
              label: 'TOTAL / الإجمالي',
              value: '54.00 SAR',
              bold: true,
              inverted: true,
            )
            ..spacer(6)
            ..tlvInvoiceQr(
              sellerName: 'Qahwa & Co. قهوة النخبة',
              taxNumber: '300123456700003',
              timestampIsoUtc: '2026-12-31T12:00:00Z',
              totalWithTax: '54.00',
              taxAmount: '7.04',
              moduleSizePx: 4,
            )
            ..barcode('JSON-2026-88', heightPx: 46))
          .build();
}
