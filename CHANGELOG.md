## 1.0.0

* Initial open-source release of `thermal_receipt_kit` architected by Naji Ezzeldien (`@najiezzeldien`).
* Added codepage-free multilingual (`LTR`, `RTL`, Dual-Language `BiDi`, and full `Unicode`) thermal receipt layout and `dart:ui` canvas renderer (`ReceiptCanvasRenderer`) for `58mm` (`384px`), `72mm` (`512px`), `80mm` (`576px`), `112mm` (`832px`), and custom paper rolls across all 6 platforms (`Android`, `iOS`, `Web/WebAssembly`, `macOS`, `Windows`, `Linux`).
* Added JSON-serializable declarative receipt schema (`ReceiptDocument`, `ReceiptDocumentBuilder`, `ReceiptTextNode`, `ReceiptBiDiRowNode`, `ReceiptKeyValueNode`, `ReceiptTableNode`, `ReceiptDividerNode`, `ReceiptSpacerNode`, `ReceiptBarcodeNode`, `ReceiptQrNode`, and `ReceiptImageNode`).
* Added exact `BigInt`-backed `ReceiptDecimal`, `ReceiptCurrencyPreset` (`SAR`, `LYD`, `USD`, `EUR`, `AED`, `KWD`, `JPY`), `WesternDigitsNormalizer` (`0123456789`), `ReceiptTimezone` (`UTC`, `Asia/Riyadh`, `Africa/Tripoli`, `local`), and `ReceiptTlvCodec` (UTF-8 Tag-Length-Value Base64 encoder/decoder for e-invoicing QR codes).
* Added zero-dependency vector 1D barcode encoder (`Code128-B`, `EAN-13`, `EAN-8`) and ISO/IEC 18004 QR Code matrix encoder (`QrCodeEncoder`) with pixel-snapped thermal dot rendering.
* Added high-speed 1-bit monochrome halftoning engine (`MonochromeDitherer`) supporting `threshold`, `atkinson`, `floydSteinberg`, and `orderedBayer4x4` modes.
* Added chunked `ESC/POS` raster stream compiler (`EscPosEncoder`) with configurable horizontal band slicing (`GS v 0`), trailing whitespace trimming, paper cut (`GS V`), cash drawer kick (`ESC p`), buzzer (`ESC B`), and MTU transport frame splitting.
* Added zero-bloat printer transport abstraction (`ThermalPrinterTransport`, `CallbackPrinterTransport`, `InMemoryPrinterTransport`) with primary/fallback failover spooling (`ThermalReceiptSpooler`).
* Added responsive `ThermalReceiptPreview` widget with serrated roll chrome, live 1-bit thermal dot simulation, and bilingual (`en`/`ar`) `ThermalReceiptLocalizations`.
