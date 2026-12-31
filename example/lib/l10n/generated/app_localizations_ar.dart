// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class ExampleLocalizationsAr extends ExampleLocalizations {
  ExampleLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'استوديو thermal_receipt_kit';

  @override
  String get appSubtitle =>
      'منصة الطباعة الحرارية العالمية ثنائية الاتجاه EN/AR/BiDi ومولد ESC/POS المجزأ';

  @override
  String get switchLanguageLabel => 'English';

  @override
  String get toggleThemeTooltip => 'تبديل الوضع الفاتح / الداكن';

  @override
  String get tabBidiPos => 'فاتورة BiDi مزدوجة';

  @override
  String get tabTlvInvoice => 'الضريبة وTLV QR';

  @override
  String get tabGlobalUnicode => 'لغات Unicode العالمية';

  @override
  String get tabJsonPlayground => 'ملعب JSON وESC/POS';

  @override
  String get paperRollLabel => 'مقاس الورق';

  @override
  String get renderModeLabel => 'نقاط حرارية 1-بت';

  @override
  String get ditheringLabel => 'التنقيط';

  @override
  String get cutModeLabel => 'القص';

  @override
  String get simulateFailoverLabel => 'محاكاة انقطاع LAN';

  @override
  String get exportPngButton => 'عدسة PNG';

  @override
  String get simulatePrintButton => 'إرسال أمر ESC/POS';

  @override
  String stageBadgeTemplate(
    String mm,
    String width,
    String height,
    String dpi,
  ) {
    return 'ورق $mm • $width × $height نقطة • الدقة $dpi';
  }

  @override
  String get zoomHintLabel =>
      'قرّب حتى 4x لفحص النقاط الحرارية الأحادية ووحدات QR';

  @override
  String get protocolVerifiedTitle =>
      'تشخيص بروتوكول ESC/POS والشرائح الحرارية';

  @override
  String get protocolInitOk => 'تهيئة ESC @ سليمة';

  @override
  String protocolBandsTemplate(String bands, String bytes) {
    return '$bands شرائح GS v 0 ($bytes بايت)';
  }

  @override
  String protocolCutTemplate(String mode) {
    return 'القص: $mode';
  }

  @override
  String get tlvInspectorTitle => 'فاحص حقول UTF-8 TLV QR الحي (Tags 1-5)';

  @override
  String get currencyModeLabel => 'قاعدة العملة';

  @override
  String get qtyStepperLabel => 'كمية القهوة المختصة';

  @override
  String get jsonEditorTitle => 'مخطط ReceiptDocument بصيغة JSON الحي';

  @override
  String get applyJsonButton => 'تطبيق JSON';

  @override
  String get resetJsonButton => 'استعادة النموذج';

  @override
  String get hexInspectorTitle => 'ترويسة وخاتمة أوامر ESC/POS المترجمة (Hex)';

  @override
  String telemetryDimensions(String width, String height) {
    return '$width × $height بكسل';
  }

  @override
  String telemetryEscPos(String bytes, String bands) {
    return '$bytes بايت • $bands شرائح';
  }

  @override
  String spoolSuccessToast(String bytes, String frames, String transport) {
    return 'نجحت الطباعة: $bytes بايت عبر $frames إطار -> $transport';
  }

  @override
  String spoolFailoverToast(String bytes, String frames, String transport) {
    return 'نجح التحويل الاحتياطي: تعطل LAN -> تحويل $bytes بايت ($frames إطار) إلى $transport';
  }

  @override
  String pngDialogTitle(String bytes) {
    return 'لقطة PNG الحرارية المطابقة 1:1 ($bytes بايت)';
  }

  @override
  String get closeButton => 'إغلاق';

  @override
  String get copyButton => 'نسخ';

  @override
  String get copiedToast => 'تم النسخ إلى الحافظة.';

  @override
  String get invalidJsonBanner =>
      'صيغة JSON غير صالحة — صحّح الصيغة لتحديث المعاينة الحية.';
}
