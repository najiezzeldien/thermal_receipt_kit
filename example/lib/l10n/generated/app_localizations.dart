import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of ExampleLocalizations
/// returned by `ExampleLocalizations.of(context)`.
///
/// Applications need to include `ExampleLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: ExampleLocalizations.localizationsDelegates,
///   supportedLocales: ExampleLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the ExampleLocalizations.supportedLocales
/// property.
abstract class ExampleLocalizations {
  ExampleLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static ExampleLocalizations? of(BuildContext context) {
    return Localizations.of<ExampleLocalizations>(
      context,
      ExampleLocalizations,
    );
  }

  static const LocalizationsDelegate<ExampleLocalizations> delegate =
      _ExampleLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'thermal_receipt_kit Studio'**
  String get appTitle;

  /// No description provided for @appSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Codepage-free LTR / RTL / Dual-Language BiDi & chunked ESC/POS workbench'**
  String get appSubtitle;

  /// No description provided for @switchLanguageLabel.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get switchLanguageLabel;

  /// No description provided for @toggleThemeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Toggle light / dark theme'**
  String get toggleThemeTooltip;

  /// No description provided for @tabBidiPos.
  ///
  /// In en, this message translates to:
  /// **'BiDi POS Receipt'**
  String get tabBidiPos;

  /// No description provided for @tabTlvInvoice.
  ///
  /// In en, this message translates to:
  /// **'Tax & TLV QR'**
  String get tabTlvInvoice;

  /// No description provided for @tabGlobalUnicode.
  ///
  /// In en, this message translates to:
  /// **'Global Unicode'**
  String get tabGlobalUnicode;

  /// No description provided for @tabJsonPlayground.
  ///
  /// In en, this message translates to:
  /// **'JSON & ESC/POS'**
  String get tabJsonPlayground;

  /// No description provided for @paperRollLabel.
  ///
  /// In en, this message translates to:
  /// **'Paper Roll'**
  String get paperRollLabel;

  /// No description provided for @renderModeLabel.
  ///
  /// In en, this message translates to:
  /// **'1-Bit Thermal Dots'**
  String get renderModeLabel;

  /// No description provided for @ditheringLabel.
  ///
  /// In en, this message translates to:
  /// **'Halftoning'**
  String get ditheringLabel;

  /// No description provided for @cutModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Cutter'**
  String get cutModeLabel;

  /// No description provided for @simulateFailoverLabel.
  ///
  /// In en, this message translates to:
  /// **'Simulate LAN Failure'**
  String get simulateFailoverLabel;

  /// No description provided for @exportPngButton.
  ///
  /// In en, this message translates to:
  /// **'PNG Loupe'**
  String get exportPngButton;

  /// No description provided for @simulatePrintButton.
  ///
  /// In en, this message translates to:
  /// **'Spool ESC/POS Job'**
  String get simulatePrintButton;

  /// No description provided for @stageBadgeTemplate.
  ///
  /// In en, this message translates to:
  /// **'{mm} • {width} x {height} dots @ {dpi} DPI'**
  String stageBadgeTemplate(String mm, String width, String height, String dpi);

  /// No description provided for @zoomHintLabel.
  ///
  /// In en, this message translates to:
  /// **'Pinch or scroll to zoom 4x into 1-bit thermal dots'**
  String get zoomHintLabel;

  /// No description provided for @protocolVerifiedTitle.
  ///
  /// In en, this message translates to:
  /// **'ESC/POS Protocol & Raster Diagnostics'**
  String get protocolVerifiedTitle;

  /// No description provided for @protocolInitOk.
  ///
  /// In en, this message translates to:
  /// **'ESC @ Init OK'**
  String get protocolInitOk;

  /// No description provided for @protocolBandsTemplate.
  ///
  /// In en, this message translates to:
  /// **'{bands} GS v 0 Bands ({bytes} B)'**
  String protocolBandsTemplate(String bands, String bytes);

  /// No description provided for @protocolCutTemplate.
  ///
  /// In en, this message translates to:
  /// **'Cut: {mode}'**
  String protocolCutTemplate(String mode);

  /// No description provided for @tlvInspectorTitle.
  ///
  /// In en, this message translates to:
  /// **'Live UTF-8 TLV QR Inspector (Tags 1-5)'**
  String get tlvInspectorTitle;

  /// No description provided for @currencyModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Currency Rule'**
  String get currencyModeLabel;

  /// No description provided for @qtyStepperLabel.
  ///
  /// In en, this message translates to:
  /// **'Specialty Coffee Qty'**
  String get qtyStepperLabel;

  /// No description provided for @jsonEditorTitle.
  ///
  /// In en, this message translates to:
  /// **'Live ReceiptDocument JSON Schema'**
  String get jsonEditorTitle;

  /// No description provided for @applyJsonButton.
  ///
  /// In en, this message translates to:
  /// **'Apply JSON'**
  String get applyJsonButton;

  /// No description provided for @resetJsonButton.
  ///
  /// In en, this message translates to:
  /// **'Reset Sample'**
  String get resetJsonButton;

  /// No description provided for @hexInspectorTitle.
  ///
  /// In en, this message translates to:
  /// **'Compiled ESC/POS Command Header & Tail (Hex)'**
  String get hexInspectorTitle;

  /// No description provided for @telemetryDimensions.
  ///
  /// In en, this message translates to:
  /// **'{width} x {height} px'**
  String telemetryDimensions(String width, String height);

  /// No description provided for @telemetryEscPos.
  ///
  /// In en, this message translates to:
  /// **'{bytes} B • {bands} bands'**
  String telemetryEscPos(String bytes, String bands);

  /// No description provided for @spoolSuccessToast.
  ///
  /// In en, this message translates to:
  /// **'Spooler OK: {bytes} B in {frames} frames -> {transport}'**
  String spoolSuccessToast(String bytes, String frames, String transport);

  /// No description provided for @spoolFailoverToast.
  ///
  /// In en, this message translates to:
  /// **'Failover OK: LAN offline -> rerouted {bytes} B ({frames} frames) to {transport}'**
  String spoolFailoverToast(String bytes, String frames, String transport);

  /// No description provided for @pngDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'1:1 Exported PNG Thermal Snapshot ({bytes} B)'**
  String pngDialogTitle(String bytes);

  /// No description provided for @closeButton.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeButton;

  /// No description provided for @copyButton.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copyButton;

  /// No description provided for @copiedToast.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard.'**
  String get copiedToast;

  /// No description provided for @invalidJsonBanner.
  ///
  /// In en, this message translates to:
  /// **'Invalid JSON schema — fix syntax to update live preview.'**
  String get invalidJsonBanner;
}

class _ExampleLocalizationsDelegate
    extends LocalizationsDelegate<ExampleLocalizations> {
  const _ExampleLocalizationsDelegate();

  @override
  Future<ExampleLocalizations> load(Locale locale) {
    return SynchronousFuture<ExampleLocalizations>(
      lookupExampleLocalizations(locale),
    );
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_ExampleLocalizationsDelegate old) => false;
}

ExampleLocalizations lookupExampleLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return ExampleLocalizationsAr();
    case 'en':
      return ExampleLocalizationsEn();
  }

  throw FlutterError(
    'ExampleLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
