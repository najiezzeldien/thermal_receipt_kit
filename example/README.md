# `thermal_receipt_kit` Interactive WebAssembly Studio

Interactive bilingual (`AR` RTL / `EN` LTR) POS showcase for **`thermal_receipt_kit`**, demonstrating:

1. **Dual-Language BiDi POS Receipt**: True single-line `English (LTR) + Price + Arabic (RTL)` layout, radial emblem logo halftoning, `SAR` VAT math, UTF-8 TLV QR, and `Code 128-B` barcode.
2. **Tax & UTF-8 TLV QR Inspector**: Live quantity stepper comparing `SAR` (`2` decimals, `awayFromZero`) and `LYD` (`3` decimals, `downwardTruncation`) alongside a real-time decoded `Tags 1..5` TLV byte-length table.
3. **Global Unicode Torture Test**: Simultaneous `English`, `Arabic`, `Japanese`, `Hindi`, `Turkish`, and `Cyrillic` shaping on a single receipt roll with an `EAN-13` retail barcode.
4. **Live JSON Playground & `ESC/POS` Hex Inspector**: Real-time `ReceiptDocument` JSON editor, `58mm`/`72mm`/`80mm` roll switcher, **1-Bit Thermal Dot Simulation** (`Atkinson`, `Threshold`, `Floyd-Steinberg`, `Bayer 4x4`), failover spooler test, and raw `ESC/POS` hex dump viewer.

## Run Locally

```sh
flutter run
```

## Build for WebAssembly (`--wasm`)

```sh
flutter build web --release --wasm
```
