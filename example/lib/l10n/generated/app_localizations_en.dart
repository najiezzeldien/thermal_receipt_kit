// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class ExampleLocalizationsEn extends ExampleLocalizations {
  ExampleLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'thermal_receipt_kit Studio';

  @override
  String get appSubtitle =>
      'Codepage-free LTR / RTL / Dual-Language BiDi & chunked ESC/POS workbench';

  @override
  String get switchLanguageLabel => 'العربية';

  @override
  String get toggleThemeTooltip => 'Toggle light / dark theme';

  @override
  String get tabBidiPos => 'BiDi POS Receipt';

  @override
  String get tabTlvInvoice => 'Tax & TLV QR';

  @override
  String get tabGlobalUnicode => 'Global Unicode';

  @override
  String get tabJsonPlayground => 'JSON & ESC/POS';

  @override
  String get paperRollLabel => 'Paper Roll';

  @override
  String get renderModeLabel => '1-Bit Thermal Dots';

  @override
  String get ditheringLabel => 'Halftoning';

  @override
  String get cutModeLabel => 'Cutter';

  @override
  String get simulateFailoverLabel => 'Simulate LAN Failure';

  @override
  String get exportPngButton => 'PNG Loupe';

  @override
  String get simulatePrintButton => 'Spool ESC/POS Job';

  @override
  String stageBadgeTemplate(
    String mm,
    String width,
    String height,
    String dpi,
  ) {
    return '$mm • $width x $height dots @ $dpi DPI';
  }

  @override
  String get zoomHintLabel =>
      'Pinch or scroll to zoom 4x into 1-bit thermal dots';

  @override
  String get protocolVerifiedTitle => 'ESC/POS Protocol & Raster Diagnostics';

  @override
  String get protocolInitOk => 'ESC @ Init OK';

  @override
  String protocolBandsTemplate(String bands, String bytes) {
    return '$bands GS v 0 Bands ($bytes B)';
  }

  @override
  String protocolCutTemplate(String mode) {
    return 'Cut: $mode';
  }

  @override
  String get tlvInspectorTitle => 'Live UTF-8 TLV QR Inspector (Tags 1-5)';

  @override
  String get currencyModeLabel => 'Currency Rule';

  @override
  String get qtyStepperLabel => 'Specialty Coffee Qty';

  @override
  String get jsonEditorTitle => 'Live ReceiptDocument JSON Schema';

  @override
  String get applyJsonButton => 'Apply JSON';

  @override
  String get resetJsonButton => 'Reset Sample';

  @override
  String get hexInspectorTitle =>
      'Compiled ESC/POS Command Header & Tail (Hex)';

  @override
  String telemetryDimensions(String width, String height) {
    return '$width x $height px';
  }

  @override
  String telemetryEscPos(String bytes, String bands) {
    return '$bytes B • $bands bands';
  }

  @override
  String spoolSuccessToast(String bytes, String frames, String transport) {
    return 'Spooler OK: $bytes B in $frames frames -> $transport';
  }

  @override
  String spoolFailoverToast(String bytes, String frames, String transport) {
    return 'Failover OK: LAN offline -> rerouted $bytes B ($frames frames) to $transport';
  }

  @override
  String pngDialogTitle(String bytes) {
    return '1:1 Exported PNG Thermal Snapshot ($bytes B)';
  }

  @override
  String get closeButton => 'Close';

  @override
  String get copyButton => 'Copy';

  @override
  String get copiedToast => 'Copied to clipboard.';

  @override
  String get invalidJsonBanner =>
      'Invalid JSON schema — fix syntax to update live preview.';
}
