import 'package:flutter/widgets.dart';

import '../core/western_digits_normalizer.dart';

/// Bilingual (`en` LTR / `ar` RTL) user-facing localization catalog for
/// `thermal_receipt_kit` preview widgets and accessibility announcements.
@immutable
class ThermalReceiptLocalizations {
  /// Creates a localization catalog with explicit translated labels.
  const ThermalReceiptLocalizations({
    required this.localeName,
    required this.receiptPreviewLabel,
    required this.thermalSimulationBadge,
    required this.vectorPreviewBadge,
    required this.dimensionsTemplate,
    required this.emptyReceiptLabel,
  });

  /// Built-in English (`en`) localization bundle.
  static const ThermalReceiptLocalizations en = ThermalReceiptLocalizations(
    localeName: 'en',
    receiptPreviewLabel: 'Thermal receipt preview',
    thermalSimulationBadge: '1-Bit Thermal Dot Simulation',
    vectorPreviewBadge: 'High-DPI Canvas Preview',
    dimensionsTemplate: '{width} x {height} px',
    emptyReceiptLabel: 'Empty receipt document',
  );

  /// Built-in Arabic (`ar`) localization bundle.
  static const ThermalReceiptLocalizations ar = ThermalReceiptLocalizations(
    localeName: 'ar',
    receiptPreviewLabel: 'معاينة الإيصال الحراري',
    thermalSimulationBadge: 'محاكاة النقاط الحرارية 1-بت',
    vectorPreviewBadge: 'معاينة الرسم الشعاعي',
    dimensionsTemplate: '{width} × {height} بكسل',
    emptyReceiptLabel: 'مستند إيصال فارغ',
  );

  /// Resolves the active [ThermalReceiptLocalizations] from [context], falling
  /// back to [ar] or [en] based on the ambient [Locale].
  static ThermalReceiptLocalizations of(BuildContext context) {
    final provided = Localizations.of<ThermalReceiptLocalizations>(
      context,
      ThermalReceiptLocalizations,
    );
    if (provided != null) return provided;
    final locale = Localizations.maybeLocaleOf(context);
    if (locale != null && locale.languageCode.toLowerCase() == 'ar') {
      return ar;
    }
    return en;
  }

  /// BCP-47 language tag (for example `'en'` or `'ar'`).
  final String localeName;

  /// Screen-reader semantics label describing the receipt preview surface.
  final String receiptPreviewLabel;

  /// Badge text shown when 1-bit monochrome thermal simulation is active.
  final String thermalSimulationBadge;

  /// Badge text shown when direct vector canvas preview is active.
  final String vectorPreviewBadge;

  /// Template formatting pixel dimensions (`{width}`, `{height}`).
  final String dimensionsTemplate;

  /// Placeholder label announced when a receipt document contains zero nodes.
  final String emptyReceiptLabel;

  /// Formats [widthPx] and [heightPx] using standard Western numerals
  /// (`0123456789`).
  String formatDimensions(int widthPx, int heightPx) => dimensionsTemplate
      .replaceAll('{width}', WesternDigitsNormalizer.normalize('$widthPx'))
      .replaceAll('{height}', WesternDigitsNormalizer.normalize('$heightPx'));
}
