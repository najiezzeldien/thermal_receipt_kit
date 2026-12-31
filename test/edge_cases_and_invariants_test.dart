import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thermal_receipt_kit/thermal_receipt_kit.dart';

void main() {
  group('ReceiptDecimal exhaustive invariants', () {
    test(
      'handles null, NaN, Infinity, BigInt, and huge exponent DoS guard',
      () {
        expect(ReceiptDecimal.tryParse(null), isNull);
        expect(ReceiptDecimal.tryParse('   '), isNull);
        expect(ReceiptDecimal.tryParse(double.nan), isNull);
        expect(ReceiptDecimal.tryParse(double.infinity), isNull);
        expect(ReceiptDecimal.tryParse('1.2.3'), isNull);
        expect(ReceiptDecimal.tryParse('1e500'), isNull);
        expect(ReceiptDecimal.tryParse('+0.75'), ReceiptDecimal.parse('.75'));
        expect(
          ReceiptDecimal.tryParse(BigInt.from(42)),
          ReceiptDecimal.fromInt(42),
        );
        final existing = ReceiptDecimal.parse('19.95');
        expect(identical(ReceiptDecimal.tryParse(existing), existing), isTrue);
      },
    );

    test('canonicalizes -0.00 to zero and preserves hashCode equality', () {
      final negZero = ReceiptDecimal.parse('-0.000');
      expect(negZero.isZero, isTrue);
      expect(negZero.isNegative, isFalse);
      expect(-ReceiptDecimal.zero, ReceiptDecimal.zero);

      final a = ReceiptDecimal.parse('12.500');
      final b = ReceiptDecimal.parse('12.5');
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a >= b, isTrue);
      expect(a <= b, isTrue);
      expect(a > ReceiptDecimal.one, isTrue);
    });

    test(
      'guards 53-bit Web/Wasm safe integers and negative scale arguments',
      () {
        final unsafeBig = ReceiptDecimal.tryParse(BigInt.one << 54)!;
        expect(unsafeBig.toSafeInt(), isNull);
        expect(ReceiptDecimal.parse('1.5').toSafeInt(), isNull);
        expect(
          () => ReceiptDecimal.fromMinorUnits(BigInt.one, scale: -1),
          throwsArgumentError,
        );
        expect(
          () => ReceiptDecimal.one.round(decimalDigits: -1),
          throwsArgumentError,
        );
        expect(
          () => ReceiptDecimal.one.divide(ReceiptDecimal.one, scale: -1),
          throwsArgumentError,
        );
      },
    );

    test('formats negative grouped thousands and all currency presets', () {
      final amount = ReceiptDecimal.parse('-1234567.891');
      expect(
        amount.format(decimalDigits: 2, thousandSeparator: ','),
        '-1,234,567.89',
      );
      expect(
        ReceiptCurrencyPreset.usd.format(ReceiptDecimal.parse('9.5')),
        '9.50 USD',
      );
      expect(
        ReceiptCurrencyPreset.eur.format(ReceiptDecimal.parse('9.5')),
        '9.50 EUR',
      );
      expect(
        ReceiptCurrencyPreset.aed.format(ReceiptDecimal.parse('9.5')),
        '9.50 AED',
      );
      expect(
        ReceiptCurrencyPreset.kwd.format(ReceiptDecimal.parse('9.5')),
        '9.500 KWD',
      );
      const prefixPreset = ReceiptCurrencyPreset(
        code: 'USD',
        symbolPositionSuffix: false,
      );
      expect(prefixPreset.format(ReceiptDecimal.parse('15')), 'USD 15.00');
      expect(
        prefixPreset.format(
          ReceiptDecimal.parse('15'),
          includeCurrencyCode: false,
        ),
        '15.00',
      );
    });
  });

  group('ReceiptTimezone & ReceiptTlvField edge cases', () {
    test('formats local timezone wall clock without double shifting', () {
      final sample = DateTime(2026, 7, 4, 9, 5, 3);
      expect(ReceiptTimezone.local.formatDate(sample), '2026-07-04');
      expect(ReceiptTimezone.local.formatTime(sample), '09:05:03');
    });

    test('enforces exclusive value/rawBytes and non-zero TLV tags', () {
      expect(() => ReceiptTlvField(tag: 1), throwsArgumentError);
      expect(
        () => ReceiptTlvField(
          tag: 1,
          value: 'a',
          rawBytes: Uint8List.fromList(const <int>[97]),
        ),
        throwsArgumentError,
      );
      expect(
        () => ReceiptTlvCodec.decodeBytes(
          Uint8List.fromList(const <int>[0, 1, 65]),
        ),
        throwsFormatException,
      );
      final f1 = ReceiptTlvField(tag: 1, value: 'Qahwa');
      final f2 = ReceiptTlvField(tag: 1, value: 'Qahwa');
      expect(f1, f2);
      expect(f1.hashCode, f2.hashCode);
    });
  });

  group('PaperRollSpec, ReceiptStyle & ReceiptNode edge cases', () {
    test(
      'supports mm72, mm112, custom specs, and rejects out-of-range widths',
      () {
        expect(PaperRollSpec.mm72.bytesPerRow, 64);
        expect(PaperRollSpec.mm112.bytesPerRow, 104);
        expect(
          PaperRollSpec.fromJson(const <String, Object?>{'preset': 'mm72'}),
          PaperRollSpec.mm72,
        );
        expect(
          PaperRollSpec.fromJson(const <String, Object?>{'preset': 'mm112'}),
          PaperRollSpec.mm112,
        );
        final custom = PaperRollSpec.fromJson(const <String, Object?>{
          'printableWidthPx': 400,
          'dpi': 300,
          'horizontalMarginPx': 8,
          'verticalPaddingPx': 10,
        });
        expect(custom.width, PaperRollWidth.custom);
        expect(custom.contentWidthPx, 384);
        expect(custom.hashCode, isNot(0));
        expect(
          () => PaperRollSpec.fromJson(const <String, Object?>{
            'printableWidthPx': 16,
          }),
          throwsRangeError,
        );
      },
    );

    test('supports ReceiptStyle.copyWith, Document.copyWith, and shorthand BiDi JSON', () {
      const style = ReceiptStyle();
      final updated = style.copyWith(
        fontFamily: 'Inter',
        baseFontSize: 24,
        defaultDirection: TextDirection.rtl,
        normalizeWesternDigits: false,
      );
      expect(updated.fontFamily, 'Inter');
      expect(updated.baseFontSize, 24);
      expect(updated.defaultDirection, TextDirection.rtl);
      expect(updated.normalizeWesternDigits, isFalse);

      final bidi = ReceiptBiDiRowNode.fromJson(const <String, Object?>{
        'type': 'bidiRow',
        'left': 'Latte',
        'center': '18.00',
        'right': 'لاتيه',
      });
      expect(bidi.left.text, 'Latte');
      expect(bidi.center?.text, '18.00');
      expect(bidi.right.text, 'لاتيه');

      final doc = ReceiptDocument(nodes: <ReceiptNode>[bidi]);
      final switched = doc.copyWith(paper: PaperRollSpec.mm58);
      expect(switched.paper, PaperRollSpec.mm58);
      expect(switched.nodes.length, 1);
    });
  });

  group('Renderer, EscPos & Spooler edge cases', () {
    testWidgets(
      'renders all divider styles, RTL tables, EAN-8, and aligned blocks',
      (tester) async {
        final tinyImg = Uint8List.fromList(List<int>.filled(2 * 2 * 4, 0));
        final doc =
            (ReceiptDocumentBuilder(paper: PaperRollSpec.mm58)
                  ..divider(style: ReceiptDividerStyle.solid)
                  ..divider(style: ReceiptDividerStyle.dashed)
                  ..divider(style: ReceiptDividerStyle.dotted)
                  ..divider(style: ReceiptDividerStyle.doubleLine)
                  ..table(
                    direction: TextDirection.rtl,
                    rows: const <ReceiptTableRow>[
                      ReceiptTableRow(
                        cells: <ReceiptSpan>[
                          ReceiptSpan('قهوة عربية'),
                          ReceiptSpan('25.00', align: ReceiptTextAlign.end),
                        ],
                      ),
                    ],
                  )
                  ..table(rows: const <ReceiptTableRow>[])
                  ..keyValue(
                    label: 'الإجمالي',
                    value: '25.00 SAR',
                    direction: TextDirection.rtl,
                    dottedLeader: true,
                  )
                  ..barcode(
                    '96385074',
                    symbology: ReceiptBarcodeSymbology.ean8,
                    align: ReceiptTextAlign.start,
                    showText: false,
                  )
                  ..qr(
                    'https://github.com/najiezzeldien',
                    align: ReceiptTextAlign.end,
                  )
                  ..image(
                    width: 2,
                    height: 2,
                    rgbaBytes: tinyImg,
                    align: ReceiptTextAlign.end,
                  ))
                .build();

        final result = await tester.runAsync(
          () => const ReceiptCanvasRenderer().render(
            doc,
            options: const EscPosPrintOptions(
              ditheringMode: DitheringMode.orderedBayer4x4,
              cutMode: PaperCutMode.full,
              cashDrawerPin: CashDrawerPin.pin5,
            ),
          ),
        );
        expect(result, isNotNull);
        // Pin 5 kick sequence: 1B 70 01 19 FA
        expect(result!.escPosBytes.sublist(2, 7), const <int>[
          0x1B,
          0x70,
          0x01,
          0x19,
          0xFA,
        ]);
        // Full cut at tail: 1D 56 41 00
        expect(
          result.escPosBytes.sublist(result.escPosBytes.length - 4),
          const <int>[0x1D, 0x56, 0x41, 0x00],
        );
      },
    );

    test(
      'validates MTU splitting edge cases and spooler error propagation',
      () async {
        expect(EscPosEncoder.splitTransportFrames(Uint8List(0)), isEmpty);
        expect(
          () => EscPosEncoder.splitTransportFrames(Uint8List(4), mtuBytes: 0),
          throwsArgumentError,
        );

        final failing = InMemoryPrinterTransport(simulateFailure: true);
        final spooler = ThermalReceiptSpooler(primaryTransport: failing);
        await expectLater(
          () => spooler.printDocument(
            const ReceiptDocument(nodes: <ReceiptNode>[]),
          ),
          throwsStateError,
        );

        final mem = InMemoryPrinterTransport();
        await mem.sendBytes(Uint8List.fromList(const <int>[1, 2, 3]));
        expect(mem.recordedFrames, isNotEmpty);
        mem.clear();
        expect(mem.recordedFrames, isEmpty);
      },
    );

    testWidgets(
      'ThermalReceiptPreview announces empty document in English default without delegate',
      (tester) async {
        await tester.pumpWidget(
          const Directionality(
            textDirection: TextDirection.ltr,
            child: ThermalReceiptPreview(
              document: ReceiptDocument(nodes: <ReceiptNode>[]),
              showSerratedEdges: false,
              elevationShadow: false,
            ),
          ),
        );
        expect(find.bySemanticsLabel('Empty receipt document'), findsOneWidget);
      },
    );

    test('enforces DoS memory bounds on oversized images, spacers, and JSON node lists', () {
      expect(
        () => ReceiptImageNode(
          width: 5000,
          height: 10,
          rgbaBytes: Uint8List(5000 * 10 * 4),
        ),
        throwsRangeError,
      );
      expect(() => ReceiptSpacerNode(double.infinity), throwsRangeError);
      expect(() => ReceiptSpacerNode(9000), throwsRangeError);

      final hugeNodes = List<Map<String, Object?>>.filled(
        ReceiptDocument.maxNodes + 1,
        const <String, Object?>{'type': 'spacer', 'heightPx': 4},
      );
      expect(
        () => ReceiptDocument.fromJson(<String, Object?>{'nodes': hugeNodes}),
        throwsFormatException,
      );

      // Untrusted JSON values for dpi, padding, fontSize, spacing, and maxLines=0 are clamped safely:
      final sanitizedDoc = ReceiptDocument.fromJson(const <String, Object?>{
        'paper': <String, Object?>{
          'printableWidthPx': 384,
          'dpi': -50,
          'horizontalMarginPx': 9999,
          'verticalPaddingPx': 999999999,
        },
        'style': <String, Object?>{
          'baseFontSize': 2,
          'lineHeight': 0.1,
          'columnGapPx': -20,
          'itemSpacingPx': 9999999,
        },
        'nodes': <Map<String, Object?>>[
          <String, Object?>{'type': 'text', 'text': 'Safe', 'maxLines': 0},
        ],
      });
      expect(sanitizedDoc.paper.dpi, 72);
      expect(sanitizedDoc.paper.verticalPaddingPx, 512);
      expect(sanitizedDoc.style.baseFontSize, 10.0);
      expect(sanitizedDoc.style.itemSpacingPx, 256.0);
      final textNode = sanitizedDoc.nodes.single as ReceiptTextNode;
      expect(textNode.maxLines, isNull);
    });

    test('CallbackPrinterTransport resets connection state on mid-stream error so next job reconnects', () async {
      var connectCalls = 0;
      var failWrite = true;
      final transport = CallbackPrinterTransport(
        id: 'tcp-9100',
        displayName: 'TCP 9100',
        onConnect: () async => connectCalls++,
        onSendChunk: (_) async {
          if (failWrite) {
            throw StateError('Broken TCP pipe');
          }
        },
      );

      await expectLater(
        () => transport.sendBytes(Uint8List.fromList(const <int>[0x1B, 0x40])),
        throwsStateError,
      );
      expect(transport.isConnected, isFalse);
      expect(connectCalls, 1);

      failWrite = false;
      final sent = await transport.sendBytes(
        Uint8List.fromList(const <int>[0x1B, 0x40]),
      );
      expect(sent, 1);
      expect(connectCalls, 2);
      expect(transport.isConnected, isTrue);
    });

    testWidgets(
      'ThermalReceiptPreview releases vector images on document switch and reuses precomputedRenderResult',
      (tester) async {
        final logoBytes = Uint8List.fromList(List<int>.filled(4 * 4 * 4, 40));
        final docWithLogo =
            (ReceiptDocumentBuilder(paper: PaperRollSpec.mm58)
                  ..image(width: 4, height: 4, rgbaBytes: logoBytes)
                  ..heading('WITH LOGO'))
                .build();
        final docNoLogo = (ReceiptDocumentBuilder(
          paper: PaperRollSpec.mm58,
        )..heading('NO LOGO')).build();

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: ThermalReceiptPreview(
              document: docWithLogo,
              simulateThermalDithering: false,
            ),
          ),
        );
        await tester.pump();

        // Transition to a document with zero images -> disposes previous vector image cleanly:
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: ThermalReceiptPreview(
              document: docNoLogo,
              simulateThermalDithering: false,
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);

        // Reuse precomputedRenderResult in 1-bit simulation mode:
        final precomputed = await tester.runAsync(
          () => const ReceiptCanvasRenderer().render(docNoLogo),
        );
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: ThermalReceiptPreview(
              document: docNoLogo,
              simulateThermalDithering: true,
              precomputedRenderResult: precomputed,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 20));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'rasterizes ultra-tall >2048px supermarket receipts via bounded GPU tiles and handles malformed barcodes gracefully',
      (tester) async {
        final builder = ReceiptDocumentBuilder(paper: PaperRollSpec.mm58)
          ..heading('SUPERMARKET 100-ITEM AUDIT');
        for (var i = 1; i <= 75; i++) {
          builder.bidiRow(
            leftText: '$i. Organic Milk',
            centerText: '12.50',
            rightText: '$i. حليب عضوي',
          );
        }
        // Append an invalid EAN-13 to verify POS-safe fallback box (strictEncoding: false):
        builder
          ..barcode('123', symbology: ReceiptBarcodeSymbology.ean13)
          ..heading('END OF TALL RECEIPT');

        final tallDoc = builder.build();
        final res = await tester.runAsync(
          () => const ReceiptCanvasRenderer().render(tallDoc),
        );
        expect(res, isNotNull);
        expect(res!.layoutMetrics.heightPx, greaterThan(2200));

        // Verify ESC/POS bit-for-bit reconstruction across tiled output:
        final inspected = EscPosEncoder.inspectStream(
          res.escPosBytes,
          reconstructRaster: true,
        );
        expect(inspected.rasterWidthPx, 384);
        expect(
          inspected.reconstructedRaster!.packedBits,
          res.monochromeRaster.trimTrailingBlankRows().packedBits,
        );

        // Verify strictEncoding: true rethrows FormatException on invalid EAN-13:
        final strictFuture = tester.runAsync(() async {
          Object? caught;
          try {
            await const ReceiptCanvasRenderer(strictEncoding: true)
                .render(tallDoc);
          } on Object catch (e) {
            caught = e;
          }
          return caught;
        });
        expect(await strictFuture, isA<FormatException>());
      },
    );
  });
}
