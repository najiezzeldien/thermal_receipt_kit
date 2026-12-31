# thermal_receipt_kit

[![Pub Version](https://img.shields.io/pub/v/thermal_receipt_kit.svg)](https://pub.dev/packages/thermal_receipt_kit)
[![CI](https://github.com/najiezzeldien/thermal_receipt_kit/actions/workflows/ci.yml/badge.svg)](https://github.com/najiezzeldien/thermal_receipt_kit/actions/workflows/ci.yml)
[![License: Apache-2.0](https://img.shields.io/badge/License-Apache%202.0-teal.svg)](https://opensource.org/licenses/Apache-2.0)
[![Platforms](https://img.shields.io/badge/platforms-Android%20%7C%20iOS%20%7C%20Web%20%7C%20macOS%20%7C%20Windows%20%7C%20Linux-blue)](https://pub.dev/packages/thermal_receipt_kit)
[![Live Studio](https://img.shields.io/badge/Live%20Studio-WebAssembly-0284c7?logo=flutter)](https://najiezzeldien.github.io/thermal_receipt_kit/)
[![Sponsor](https://img.shields.io/badge/Sponsor-%E2%99%A5%20najiezzeldien-ea4aaa?logo=githubsponsors)](https://github.com/sponsors/najiezzeldien)

Codepage-free, multilingual (**English `LTR`**, **Arabic `RTL`**, **Dual-Language `BiDi` on the same line**, and **full global `Unicode`**) thermal POS receipt & tax invoice `dart:ui` canvas renderer, 1-bit monochrome halftoning engine, pure-Dart barcode/QR/TLV generator, and chunked `ESC/POS` raster compiler for Flutter.

Originally architected and maintained by **Naji Ezzeldien ([@najiezzeldien](https://github.com/najiezzeldien))**.

| Dual-language BiDi 80mm POS | 58mm roll & UTF-8 TLV QR | Exact SAR/LYD & TLV inspector |
| :---: | :---: | :---: |
| ![Dual-language BiDi 80mm POS receipt](https://raw.githubusercontent.com/najiezzeldien/thermal_receipt_kit/main/screenshots/01_bidi_pos_80mm.webp) | ![Compact 58mm roll with TLV QR](https://raw.githubusercontent.com/najiezzeldien/thermal_receipt_kit/main/screenshots/02_tlv_qr_barcode_58mm.webp) | ![Exact SAR/LYD and UTF-8 TLV QR inspector](https://raw.githubusercontent.com/najiezzeldien/thermal_receipt_kit/main/screenshots/03_exact_decimal_tlv.webp) |
| **Global Unicode (dark mode)** | **Live JSON & ESC/POS bands** | **Arabic RTL POS workbench** |
| ![Global Unicode rendering in dark mode](https://raw.githubusercontent.com/najiezzeldien/thermal_receipt_kit/main/screenshots/04_global_unicode_dark.webp) | ![Live JSON schema and ESC/POS diagnostics](https://raw.githubusercontent.com/najiezzeldien/thermal_receipt_kit/main/screenshots/05_json_escpos_diagnostics.webp) | ![Arabic RTL POS studio workbench](https://raw.githubusercontent.com/najiezzeldien/thermal_receipt_kit/main/screenshots/06_arabic_rtl_workbench.webp) |

---

## Why `thermal_receipt_kit`?

| Capability | Legacy `ESC/POS` Packages | `thermal_receipt_kit` |
| :--- | :--- | :--- |
| **Multilingual & BiDi Shaping** | Legacy 8-bit `Codepages` (`CP437`/`CP864`) that corrupt Arabic shaping & break mixed lines | **100% Codepage-Free `dart:ui` HarfBuzz Canvas** rendering `EN + Price + AR` on the same line plus CJK, Hindi, Turkish & Cyrillic |
| **Platform & WebAssembly Support** | Often tied to platform-only plugins or native binaries | **100% Pure Dart & Flutter (`0` third-party dependencies)** across `Android`, `iOS`, `Web / WebAssembly`, `macOS`, `Windows`, and `Linux` |
| **Long Receipt Buffer Safety** | Single huge `GS v 0` payload overflows `4 KB–16 KB` Bluetooth/USB printer buffers | **Chunked Horizontal Band Streaming** (`maxBandHeightPx`) + trailing whitespace trimming + BLE MTU frame slicing |
| **Logo & Graphic Sharpness** | Blurry grayscale or muddy thresholding | **4 1-Bit Halftoning Modes**: `threshold`, `atkinson` *(high-contrast POS favorite)*, `floydSteinberg`, and `orderedBayer4x4` |
| **Barcodes, QR & E-Invoicing TLV** | Requires multiple external barcode/QR/image packages | **Built-in Pixel-Snapped Vector Encoders** for `Code128-B`, `EAN-13`, `EAN-8`, `ISO/IEC 18004 QR`, and `UTF-8 TLV Base64` (`Tags 1–9`) |
| **Monetary Precision & Digits** | `double` rounding drift (`0.1 + 0.2 != 0.3`) & inconsistent locale numerals | **Exact `BigInt`-backed `ReceiptDecimal`** (`SAR` 2-dec `awayFromZero`, `LYD` 3-dec `downwardTruncation`, `USD`, `EUR`) + Western numerals (`0123456789`) |
| **Printer Transport Lock-in** | Forces specific Bluetooth/Socket packages | **Zero-Bloat `ThermalPrinterTransport` Adapter + Failover `ThermalReceiptSpooler`** for `TCP 9100`, `BLE/Classic`, `USB`, and `Sunmi` |
| **Live POS Preview** | Blind printing until physical paper comes out | **`ThermalReceiptPreview` Widget** with serrated paper roll chrome & live **1-Bit Thermal Dot Simulation** + `PNG` export |

---

## Installation

Add `thermal_receipt_kit` to your `pubspec.yaml`:

```yaml
dependencies:
  thermal_receipt_kit: ^1.0.0
```

Optionally register `ThermalReceiptLocalizationsDelegate.delegate` in your app for built-in `en` / `ar` accessibility labels on `ThermalReceiptPreview`:

```dart
MaterialApp(
  localizationsDelegates: const [
    ThermalReceiptLocalizationsDelegate.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: const [Locale('en'), Locale('ar')],
  home: const MyPosScreen(),
);
```

---

## Quick Start

### 1. Build a Dual-Language (`EN + AR` BiDi) Tax Receipt

```dart
import 'package:thermal_receipt_kit/thermal_receipt_kit.dart';

ReceiptDocument buildCafeInvoice() {
  final subtotal = ReceiptDecimal.parse('45.00');
  final vat = (subtotal * ReceiptDecimal.parse('0.15')).round(
    decimalDigits: 2,
    roundingMode: ReceiptRoundingMode.awayFromZero,
  );
  final grandTotal = subtotal + vat; // Exact 51.75
  final issuedAtUtc = DateTime.utc(2026, 12, 31, 11, 30);

  return (ReceiptDocumentBuilder(paper: PaperRollSpec.mm80)
        ..badge('TAX INVOICE  |  فاتورة ضريبية')
        ..spacer(6)
        ..heading('ROASTERY & CO.  •  محمصة النخبة')
        ..text(
          'VAT: 300123456700003',
          align: ReceiptTextAlign.center,
        )
        ..text(
          ReceiptTimezone.asiaRiyadh.formatTimestamp(issuedAtUtc),
          align: ReceiptTextAlign.center,
        )
        ..divider(style: ReceiptDividerStyle.doubleLine)
        // True Dual-Language BiDi Row on a single line (EN left | Price center | AR right):
        ..bidiRow(
          leftText: '2x Flat White',
          centerText: '32.00',
          rightText: '2× فلات وايت',
          bold: true,
        )
        ..bidiRow(
          leftText: '1x Pistachio Croissant',
          centerText: '13.00',
          rightText: '1× كرواسون فستق',
        )
        ..divider(style: ReceiptDividerStyle.dashed)
        ..keyValue(
          label: 'Subtotal / المجموع الفرعي',
          value: ReceiptCurrencyPreset.sar.format(subtotal),
        )
        ..keyValue(
          label: 'VAT (15%) / ضريبة القيمة المضافة',
          value: ReceiptCurrencyPreset.sar.format(vat),
        )
        ..divider()
        ..keyValue(
          label: 'TOTAL / الإجمالي',
          value: ReceiptCurrencyPreset.sar.format(grandTotal),
          bold: true,
          fontSizeDelta: 4,
        )
        ..spacer(8)
        // Built-in UTF-8 TLV Base64 E-Invoice QR (Tags 1..5) snapped to integer thermal dots:
        ..tlvInvoiceQr(
          sellerName: 'Roastery & Co. محمصة النخبة',
          taxNumber: '300123456700003',
          timestampIsoUtc: issuedAtUtc.toIso8601String(),
          totalWithTax: grandTotal.format(decimalDigits: 2),
          taxAmount: vat.format(decimalDigits: 2),
          moduleSizePx: 5,
        )
        ..spacer(8)
        ..barcode(
          'INV-2026-00984',
          symbology: ReceiptBarcodeSymbology.code128,
          heightPx: 56,
        ))
      .build();
}
```

### 2. Render to `ESC/POS` Bytes & Stream to Any Thermal Printer

```dart
final renderer = const ReceiptCanvasRenderer();

final result = await renderer.render(
  buildCafeInvoice(),
  options: const EscPosPrintOptions(
    ditheringMode: DitheringMode.atkinson,
    maxBandHeightPx: 128, // Prevents Bluetooth/USB printer buffer overflow
    cutMode: PaperCutMode.partial,
    cashDrawerPin: CashDrawerPin.pin2,
  ),
);

// 1. Raw chunked ESC/POS payload ready for TCP 9100, Bluetooth, USB, or Sunmi:
final escPosBytes = result.escPosBytes;

// 2. Or export crisp 1:1 PNG bytes for sharing / digital archiving:
final pngBytes = await result.toPngBytes();
```

### 3. Plug in TCP 9100, Bluetooth/BLE, USB, or Sunmi via `ThermalPrinterTransport`

```dart
import 'dart:io';
import 'dart:typed_data';
import 'package:thermal_receipt_kit/thermal_receipt_kit.dart';

// Example raw TCP 9100 LAN POS printer adapter:
final lanCashierPrinter = CallbackPrinterTransport(
  id: 'cashier-lan-9100',
  displayName: 'Cashier 80mm LAN Printer',
  onSendChunk: (Uint8List frame) async {
    final socket = await Socket.connect('192.168.1.200', 9100);
    try {
      socket.add(frame);
      await socket.flush();
    } finally {
      await socket.close();
    }
  },
);

// Optional automatic failover spooler (e.g. primary LAN -> backup Bluetooth):
final spooler = ThermalReceiptSpooler(
  primaryTransport: lanCashierPrinter,
  fallbackTransport: backupBluetoothTransport,
);

final job = await spooler.printDocument(buildCafeInvoice());
```

### 4. Live Thermal Paper Roll Preview Widget (`ThermalReceiptPreview`)

Preview the exact receipt inside your Flutter POS UI—including live **1-bit monochrome thermal dot simulation**:

```dart
ThermalReceiptPreview(
  document: buildCafeInvoice(),
  simulateThermalDithering: true,
  ditheringMode: DitheringMode.atkinson,
  showSerratedEdges: true,
)
```

### 5. JSON Schema Serialization (Dynamic Server-Driven Templates)

Every `ReceiptDocument` and `ReceiptNode` round-trips cleanly to and from JSON, enabling server-driven receipt templates or visual JSON receipt builders:

```dart
final jsonString = document.toJsonString(pretty: true);
final hydrated = ReceiptDocument.fromJsonString(jsonString);
```

---

## Standard Paper Roll Profiles

| Preset | Paper Width | Printable Dots (`203 DPI`) | Typical Hardware |
| :--- | :---: | :---: | :--- |
| `PaperRollSpec.mm58` | `58 mm` | `384 px` | Handheld POS (`Sunmi V2`, mobile BLE printers) |
| `PaperRollSpec.mm72` | `72 mm` | `512 px` | Mid-size hospitality & kiosk printers |
| `PaperRollSpec.mm80` | `80 mm` | `576 px` | Desktop cashier & kitchen printers (`Epson TM-T20/T88`, `Bixolon`, `Star`) |
| `PaperRollSpec.mm112` | `112 mm` | `832 px` | Wide logistics, medical & waybill thermal printers |

---

## Running the Interactive WebAssembly Studio

Try the live **Flutter WebAssembly (`--wasm`)** studio directly in your browser without installing anything:

* **Live Interactive Demo**: [najiezzeldien.github.io/thermal_receipt_kit](https://najiezzeldien.github.io/thermal_receipt_kit/)

Or run the bilingual (`AR` RTL / `EN` LTR) studio locally from [`example/`](https://github.com/najiezzeldien/thermal_receipt_kit/tree/main/example):

```sh
cd example
flutter run
```

---

## Sponsors

<p align="center">
  <a href="https://github.com/sponsors/najiezzeldien">
    <img src="https://raw.githubusercontent.com/najiezzeldien/sponsors/main/sponsors.svg" alt="Sponsor Naji Ezzeldien on GitHub Sponsors" />
  </a>
</p>

## Enterprise Support, Custom POS Templates & Consulting

Need commercial receipt template packs, multi-printer kitchen/cashier routing, ZATCA Phase 2 / POS integrations, or Flutter architecture consulting?

* **GitHub Sponsors**: [github.com/sponsors/najiezzeldien](https://github.com/sponsors/najiezzeldien)
* **Official Portfolio & Direct Contact**: [najiezzeldien.github.io/naji_portfolio](https://najiezzeldien.github.io/naji_portfolio/)

---

## Contributing

Community contributions are welcome! Please read [CONTRIBUTING.md](https://github.com/najiezzeldien/thermal_receipt_kit/blob/main/CONTRIBUTING.md) and [CODE_OF_CONDUCT.md](https://github.com/najiezzeldien/thermal_receipt_kit/blob/main/CODE_OF_CONDUCT.md) before submitting a Pull Request to [`github.com/najiezzeldien/thermal_receipt_kit`](https://github.com/najiezzeldien/thermal_receipt_kit).

## License & Attribution

Copyright 2026 **Naji Ezzeldien** (`@najiezzeldien`).

Licensed under the **Apache License, Version 2.0** — free for commercial and open-source use while preserving author copyright and [`NOTICE`](https://github.com/najiezzeldien/thermal_receipt_kit/blob/main/NOTICE) attribution. See [LICENSE](https://github.com/najiezzeldien/thermal_receipt_kit/blob/main/LICENSE) for full terms.
