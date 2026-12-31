# Contributing to `thermal_receipt_kit`

Thank you for your interest in contributing to **`thermal_receipt_kit`**, originally architected and maintained by **Naji Ezzeldien (`@najiezzeldien`)**.

## Core Engineering Standards

1. **One Public Declaration Per File**: Every file under `lib/src/` must expose at most one public `class`, `enum`, `typedef`, or `extension`.
2. **Effective Dart API Documentation**: Every public member must carry `///` Dartdoc comments without Javadoc tags (`@param`, `@return`), so `flutter analyze --fatal-infos` and `dart doc --validate-links` pass with zero warnings.
3. **Zero Native/Third-Party Bloat**: Core features must remain 100% pure Dart/Flutter across all 6 platforms (`Android`, `iOS`, `Web`, `macOS`, `Windows`, `Linux`). Integrate external hardware I/O (`TCP 9100`, `Bluetooth/BLE`, `USB`, `Sunmi`) exclusively through `ThermalPrinterTransport`.
4. **Financial & Numeral Precision**:
   * Never use `double` for monetary arithmetic; use `ReceiptDecimal`.
   * Format all numbers, dates, prices, and counters using standard Western numerals (`0123456789`).
   * Maintain 100% localization parity across `ThermalReceiptLocalizations` (`en` and `ar`) without inline locale ternaries.
5. **Deterministic Thermal Geometry**: Snap barcode bars, QR modules, and raster scanlines to integer dot boundaries to avoid blurred thermal head burns at `203 DPI` and `300 DPI`.

## Pull Request Workflow

1. Fork `https://github.com/najiezzeldien/thermal_receipt_kit` and create a feature branch (`feat/your-feature` or `fix/issue-description`).
2. Add unit or widget tests under `test/` covering your change.
3. Verify locally before opening a Pull Request:
   ```sh
   dart format --output=none --set-exit-if-changed lib test
   flutter analyze --fatal-infos
   flutter test
   ```
4. Use Conventional Commits (`feat(raster): ...`, `fix(escpos): ...`, `docs(readme): ...`).

## Licensing & Attribution

By submitting a Contribution to this repository, you agree that your Contribution is licensed under the **Apache License, Version 2.0** (Section 5 of `LICENSE`), preserving the original copyright and `NOTICE` attribution of Naji Ezzeldien (`@najiezzeldien`).
