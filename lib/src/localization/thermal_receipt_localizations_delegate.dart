import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'thermal_receipt_localizations.dart';

/// [LocalizationsDelegate] providing built-in `en` and `ar` bundles for
/// [ThermalReceiptLocalizations].
class ThermalReceiptLocalizationsDelegate
    extends LocalizationsDelegate<ThermalReceiptLocalizations> {
  /// Creates a const delegate instance.
  const ThermalReceiptLocalizationsDelegate();

  /// Shared singleton delegate for `MaterialApp.localizationsDelegates`.
  static const ThermalReceiptLocalizationsDelegate delegate =
      ThermalReceiptLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    final code = locale.languageCode.toLowerCase();
    return code == 'en' || code == 'ar';
  }

  @override
  Future<ThermalReceiptLocalizations> load(Locale locale) =>
      SynchronousFuture<ThermalReceiptLocalizations>(
        locale.languageCode.toLowerCase() == 'ar'
            ? ThermalReceiptLocalizations.ar
            : ThermalReceiptLocalizations.en,
      );

  @override
  bool shouldReload(ThermalReceiptLocalizationsDelegate old) => false;
}
