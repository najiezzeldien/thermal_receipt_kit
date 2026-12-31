import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thermal_receipt_kit/thermal_receipt_kit.dart';

ReceiptDocument _buildMultilingualSample(PaperRollSpec paper) {
  final checkerLogo = Uint8List(16 * 16 * 4);
  for (var y = 0; y < 16; y++) {
    for (var x = 0; x < 16; x++) {
      final idx = ((y * 16) + x) * 4;
      final dark = ((x ~/ 4) + (y ~/ 4)).isEven;
      final v = dark ? 20 : 245;
      checkerLogo[idx] = v;
      checkerLogo[idx + 1] = v;
      checkerLogo[idx + 2] = v;
      checkerLogo[idx + 3] = 255;
    }
  }

  return (ReceiptDocumentBuilder(paper: paper)
        ..image(
          width: 16,
          height: 16,
          rgbaBytes: checkerLogo,
          targetWidthPx: 48,
        )
        ..badge('TAX INVOICE | فاتورة ضريبية')
        ..heading('ROASTERY • محمصة النخبة')
        ..text('東京 • हिन्दी • Türkçe', align: ReceiptTextAlign.center)
        ..divider(style: ReceiptDividerStyle.doubleLine)
        ..bidiRow(
          leftText: '2x Flat White',
          centerText: '36.00',
          rightText: '٢× فلات وايت',
          bold: true,
        )
        ..divider(style: ReceiptDividerStyle.dashed)
        ..keyValue(
          label: 'TOTAL / الإجمالي',
          value: '36.00 SAR',
          bold: true,
          inverted: true,
        )
        ..tlvInvoiceQr(
          sellerName: 'Roastery محمصة',
          taxNumber: '300123456700003',
          timestampIsoUtc: '2026-12-31T12:00:00Z',
          totalWithTax: '36.00',
          taxAmount: '4.70',
        )
        ..barcode('ORD-2026-99'))
      .build();
}

void main() {
  group('ReceiptCanvasRenderer & ThermalReceiptSpooler', () {
    testWidgets(
      'renders multilingual BiDi canvas, PNG bytes, and ESC/POS on 58mm & 80mm',
      (tester) async {
        const renderer = ReceiptCanvasRenderer();
        for (final spec in <PaperRollSpec>[
          PaperRollSpec.mm58,
          PaperRollSpec.mm80,
        ]) {
          final doc = _buildMultilingualSample(spec);
          final result = await tester.runAsync(() => renderer.render(doc));
          expect(result, isNotNull);
          expect(result!.layoutMetrics.widthPx, spec.printableWidthPx);
          expect(result.layoutMetrics.heightPx, greaterThan(200));
          expect(result.bandCount, greaterThanOrEqualTo(2));
          expect(result.escPosBytes.sublist(0, 2), const <int>[0x1B, 0x40]);

          // Verify actual black pixels were burned onto the 1-bit raster:
          expect(
            result.monochromeRaster.isBandBlank(
              0,
              result.monochromeRaster.height,
            ),
            isFalse,
          );

          final png = await tester.runAsync(
            () => result.toPngBytes(simulateThermalDots: true),
          );
          expect(png, isNotNull);
          // PNG magic signature: 89 50 4E 47 0D 0A 1A 0A
          expect(png!.sublist(0, 8), const <int>[
            0x89,
            0x50,
            0x4E,
            0x47,
            0x0D,
            0x0A,
            0x1A,
            0x0A,
          ]);
        }
      },
    );

    testWidgets('fails over automatically from primary to fallback transport', (
      tester,
    ) async {
      final brokenPrimary = InMemoryPrinterTransport(
        id: 'lan-cashier',
        simulateFailure: true,
      );
      final healthyBackup = InMemoryPrinterTransport(id: 'ble-backup');
      final spooler = ThermalReceiptSpooler(
        primaryTransport: brokenPrimary,
        fallbackTransport: healthyBackup,
        disconnectAfterJob: true,
      );

      final job = await tester.runAsync(
        () => spooler.printDocument(
          _buildMultilingualSample(PaperRollSpec.mm80),
          options: const EscPosPrintOptions(transportMtuBytes: 256),
        ),
      );

      expect(job, isNotNull);
      expect(job!.usedFallback, isTrue);
      expect(job.transportId, 'ble-backup');
      expect(healthyBackup.combinedBytes.length, job.bytesSent);
      expect(healthyBackup.recordedFrames.length, job.framesSent);
      expect(healthyBackup.isConnected, isFalse);
    });

    test(
      'CallbackPrinterTransport connects, streams chunks, and disconnects',
      () async {
        var connectedCount = 0;
        var disconnectedCount = 0;
        final received = <int>[];
        final transport = CallbackPrinterTransport(
          id: 'custom-usb',
          displayName: 'USB POS Printer',
          onConnect: () async => connectedCount++,
          onSendChunk: (frame) async => received.addAll(frame),
          onDisconnect: () async => disconnectedCount++,
        );

        final payload = Uint8List.fromList(
          List<int>.generate(500, (i) => i & 0xFF),
        );
        final frameCount = await transport.sendBytes(payload, mtuBytes: 120);
        expect(connectedCount, 1);
        expect(transport.isConnected, isTrue);
        expect(frameCount, 5);
        expect(received, payload);

        await transport.disconnect();
        expect(disconnectedCount, 1);
        expect(transport.isConnected, isFalse);
      },
    );
  });

  group('ThermalReceiptPreview & ThermalReceiptLocalizations', () {
    testWidgets(
      'renders bilingual EN/AR preview with vector and 1-bit simulation modes',
      (tester) async {
        final doc = _buildMultilingualSample(PaperRollSpec.mm80);

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.rtl,
            child: Localizations(
              locale: const Locale('ar'),
              delegates: const <LocalizationsDelegate<dynamic>>[
                ThermalReceiptLocalizationsDelegate.delegate,
                GlobalWidgetsLocalizations.delegate,
              ],
              child: SizedBox(
                width: 380,
                child: ThermalReceiptPreview(
                  document: doc,
                  simulateThermalDithering: false,
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        final semanticsFinder = find.bySemanticsLabel(
          RegExp(r'^معاينة الإيصال الحراري \(576 × \d+ بكسل\)$'),
        );
        expect(semanticsFinder, findsOneWidget);

        // Switch to 1-bit thermal simulation mode cleanly:
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Localizations(
              locale: const Locale('en'),
              delegates: const <LocalizationsDelegate<dynamic>>[
                ThermalReceiptLocalizationsDelegate.delegate,
                GlobalWidgetsLocalizations.delegate,
              ],
              child: SizedBox(
                width: 380,
                child: ThermalReceiptPreview(
                  document: doc,
                  simulateThermalDithering: true,
                  ditheringMode: DitheringMode.floydSteinberg,
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 20));
        expect(
          find.bySemanticsLabel(
            RegExp(r'^Thermal receipt preview \(576 x \d+ px\)$'),
          ),
          findsOneWidget,
        );
      },
    );
  });
}
