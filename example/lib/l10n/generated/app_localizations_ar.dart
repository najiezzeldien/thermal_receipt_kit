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
      'محرك الطباعة الحرارية العالمي ثنائي الاتجاه EN/AR/BiDi ومولد ESC/POS المجزأ';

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
  String get paperRollLabel => 'عرض الورق';

  @override
  String get renderModeLabel => 'محاكاة النقاط الحرارية 1-بت';

  @override
  String get ditheringLabel => 'خوارزمية التنقيط';

  @override
  String get cutModeLabel => 'قص الورق';

  @override
  String get simulatePrintButton => 'إرسال أمر طباعة ESC/POS';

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
    return 'الأبعاد: $width × $height بكسل';
  }

  @override
  String telemetryEscPos(String bytes, String bands) {
    return 'حجم ESC/POS: $bytes بايت ($bands شرائح)';
  }

  @override
  String spoolSuccessToast(String bytes, String frames, String transport) {
    return 'تم إرسال $bytes بايت عبر $frames إطار MTU إلى $transport';
  }

  @override
  String get invalidJsonBanner =>
      'صيغة JSON غير صالحة — صحّح الصيغة لتحديث المعاينة الحية.';
}
