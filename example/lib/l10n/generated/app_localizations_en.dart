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
      'Codepage-free LTR / RTL / Dual-Language BiDi & chunked ESC/POS engine';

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
  String get renderModeLabel => '1-Bit Thermal Simulation';

  @override
  String get ditheringLabel => 'Halftoning';

  @override
  String get cutModeLabel => 'Cutter';

  @override
  String get simulatePrintButton => 'Spool ESC/POS Job';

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
    return 'Canvas: $width x $height px';
  }

  @override
  String telemetryEscPos(String bytes, String bands) {
    return 'ESC/POS: $bytes B ($bands bands)';
  }

  @override
  String spoolSuccessToast(String bytes, String frames, String transport) {
    return 'Transmitted $bytes bytes across $frames MTU frames via $transport';
  }

  @override
  String get invalidJsonBanner =>
      'Invalid JSON schema — fix syntax to update live preview.';
}
