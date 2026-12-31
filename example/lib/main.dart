import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:thermal_receipt_kit/thermal_receipt_kit.dart';

import 'demo_receipts.dart';
import 'l10n/generated/app_localizations.dart';

void main() {
  runApp(const ThermalReceiptStudioApp());
}

/// Flagship bilingual (`EN` LTR default / `AR` RTL) POS & Developer Workbench
/// for `thermal_receipt_kit`.
class ThermalReceiptStudioApp extends StatefulWidget {
  /// Creates the interactive thermal receipt workbench application.
  const ThermalReceiptStudioApp({super.key});

  @override
  State<ThermalReceiptStudioApp> createState() =>
      _ThermalReceiptStudioAppState();
}

class _ThermalReceiptStudioAppState extends State<ThermalReceiptStudioApp> {
  static const Locale _defaultEnglishLocale = Locale('en');

  Locale _locale = _defaultEnglishLocale;
  ThemeMode _themeMode = ThemeMode.light;

  void _toggleLocale() {
    setState(() {
      _locale = _locale.languageCode == 'ar'
          ? _defaultEnglishLocale
          : const Locale('ar');
    });
  }

  void _toggleTheme() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.light
          ? ThemeMode.dark
          : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    const seedColor = Color(0xFF0F766E);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: _locale,
      themeMode: _themeMode,
      supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
      localeResolutionCallback: (locale, _) =>
          locale != null && locale.languageCode.toLowerCase() == 'ar'
          ? const Locale('ar')
          : _defaultEnglishLocale,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        ExampleLocalizations.delegate,
        ThermalReceiptLocalizationsDelegate.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: seedColor,
        brightness: Brightness.light,
        cardTheme: CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: seedColor,
        brightness: Brightness.dark,
        cardTheme: CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFF1E293B)),
          ),
        ),
      ),
      home: _StudioHomeScreen(
        themeMode: _themeMode,
        onToggleLocale: _toggleLocale,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}

class _StudioHomeScreen extends StatefulWidget {
  const _StudioHomeScreen({
    required this.themeMode,
    required this.onToggleLocale,
    required this.onToggleTheme,
  });

  final ThemeMode themeMode;
  final VoidCallback onToggleLocale;
  final VoidCallback onToggleTheme;

  @override
  State<_StudioHomeScreen> createState() => _StudioHomeScreenState();
}

class _StudioHomeScreenState extends State<_StudioHomeScreen> {
  int _selectedTab = 0;
  PaperRollSpec _paperSpec = PaperRollSpec.mm80;
  bool _simulateThermal = true;
  DitheringMode _ditheringMode = DitheringMode.atkinson;
  PaperCutMode _cutMode = PaperCutMode.partial;
  bool _simulateLanOffline = false;

  int _coffeeQuantity = 2;
  bool _useLydCurrency = false;

  late final TextEditingController _jsonController;
  ReceiptDocument? _customJsonDoc;
  late ReceiptDocument _memoizedActiveDocument;
  bool _jsonHasError = false;
  ReceiptRenderResult? _latestRenderResult;
  ReceiptDocument? _latestRenderedDocument;
  DitheringMode? _latestRenderedDithering;
  EscPosStreamInspection? _latestInspection;
  int _renderToken = 0;

  final InMemoryPrinterTransport _primaryTransport = InMemoryPrinterTransport(
    id: 'lan-cashier-9100',
    displayName: 'LAN Cashier 9100',
  );
  final InMemoryPrinterTransport _backupTransport = InMemoryPrinterTransport(
    id: 'ble-handheld-backup',
    displayName: 'BLE Backup',
  );

  @override
  void initState() {
    super.initState();
    final initialBidi = DemoReceipts.buildBidiCafeReceipt(_paperSpec);
    final initialJsonSample = DemoReceipts.buildJsonPlaygroundReceipt(
      _paperSpec,
    );
    _jsonController = TextEditingController(
      text: initialJsonSample.toJsonString(pretty: true),
    );
    _customJsonDoc = initialJsonSample;
    _memoizedActiveDocument = initialBidi;
    unawaited(_refreshRenderTelemetry());
  }

  @override
  void dispose() {
    _renderToken++;
    _jsonController.dispose();
    super.dispose();
  }

  ReceiptDocument _computeActiveDocument() => switch (_selectedTab) {
    0 => DemoReceipts.buildBidiCafeReceipt(_paperSpec),
    1 => DemoReceipts.buildInteractiveTaxReceipt(
      paper: _paperSpec,
      quantity: _coffeeQuantity,
      useLyd: _useLydCurrency,
    ).document,
    2 => DemoReceipts.buildGlobalUnicodeReceipt(_paperSpec),
    _ =>
      (_customJsonDoc ?? DemoReceipts.buildBidiCafeReceipt(_paperSpec))
          .copyWith(paper: _paperSpec),
  };

  void _rebuildDocumentAndTelemetry(VoidCallback stateMutation) {
    setState(() {
      stateMutation();
      _memoizedActiveDocument = _computeActiveDocument();
    });
    unawaited(_refreshRenderTelemetry());
  }

  Future<void> _refreshRenderTelemetry() async {
    final token = ++_renderToken;
    final docSnapshot = _memoizedActiveDocument;
    final ditheringSnapshot = _ditheringMode;
    final result = await const ReceiptCanvasRenderer().render(
      docSnapshot,
      options: EscPosPrintOptions(
        ditheringMode: ditheringSnapshot,
        cutMode: _cutMode,
        maxBandHeightPx: 128,
      ),
    );
    if (!mounted || token != _renderToken) return;
    final inspection = EscPosEncoder.inspectStream(result.escPosBytes);
    setState(() {
      _latestRenderResult = result;
      _latestRenderedDocument = docSnapshot;
      _latestRenderedDithering = ditheringSnapshot;
      _latestInspection = inspection;
    });
  }

  void _selectTab(int idx) {
    if (_selectedTab == idx) return;
    _rebuildDocumentAndTelemetry(() => _selectedTab = idx);
  }

  void _applyJsonEdit() {
    try {
      final parsed = ReceiptDocument.fromJsonString(_jsonController.text);
      _rebuildDocumentAndTelemetry(() {
        _customJsonDoc = parsed;
        _paperSpec = parsed.paper;
        _jsonHasError = false;
      });
    } on Object {
      setState(() {
        _jsonHasError = true;
      });
    }
  }

  void _resetJsonSample() {
    final sample = DemoReceipts.buildJsonPlaygroundReceipt(_paperSpec);
    _rebuildDocumentAndTelemetry(() {
      _customJsonDoc = sample;
      _jsonController.text = sample.toJsonString(pretty: true);
      _jsonHasError = false;
    });
  }

  Future<void> _copyTextToClipboard(String text) async {
    final loc = ExampleLocalizations.of(context)!;
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        content: Text(loc.copiedToast),
      ),
    );
  }

  Future<void> _openPngLoupeDialog() async {
    final result = _latestRenderResult;
    if (result == null) return;
    final pngBytes = await result.toPngBytes(
      simulateThermalDots: _simulateThermal,
    );
    if (!mounted) return;
    final imageProvider = MemoryImage(pngBytes);
    await precacheImage(imageProvider, context);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => _PngLoupeDialog(
        imageProvider: imageProvider,
        byteLength: pngBytes.length,
      ),
    );
  }

  Future<void> _spoolSimulatedPrintJob() async {
    final loc = ExampleLocalizations.of(context)!;
    _primaryTransport.simulateFailure = _simulateLanOffline;
    final spooler = ThermalReceiptSpooler(
      primaryTransport: _primaryTransport,
      fallbackTransport: _backupTransport,
    );
    final job = await spooler.printDocument(
      _memoizedActiveDocument,
      options: EscPosPrintOptions(
        ditheringMode: _ditheringMode,
        cutMode: _cutMode,
        maxBandHeightPx: 128,
        transportMtuBytes: 256,
      ),
    );
    if (!mounted) return;
    final inspection = EscPosEncoder.inspectStream(
      job.renderResult.escPosBytes,
    );
    setState(() {
      _latestRenderResult = job.renderResult;
      _latestRenderedDocument = _memoizedActiveDocument;
      _latestRenderedDithering = _ditheringMode;
      _latestInspection = inspection;
    });
    final bytesLabel = WesternDigitsNormalizer.normalize('${job.bytesSent}');
    final framesLabel = WesternDigitsNormalizer.normalize('${job.framesSent}');
    final message = job.usedFallback
        ? loc.spoolFailoverToast(bytesLabel, framesLabel, job.transportId)
        : loc.spoolSuccessToast(bytesLabel, framesLabel, job.transportId);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(behavior: SnackBarBehavior.floating, content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = ExampleLocalizations.of(context)!;

    return LayoutBuilder(
      builder: (context, outerConstraints) {
        final useDesktopRail = outerConstraints.maxWidth >= 960;

        return Scaffold(
          appBar: AppBar(
            scrolledUnderElevation: 1,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  loc.appTitle,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                    letterSpacing: -0.2,
                  ),
                ),
                if (outerConstraints.maxWidth >= 420)
                  Text(
                    loc.appSubtitle,
                    style: Theme.of(context).textTheme.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
            actions: <Widget>[
              TextButton.icon(
                onPressed: widget.onToggleLocale,
                icon: const Icon(Icons.translate, size: 18),
                label: Text(loc.switchLanguageLabel),
              ),
              IconButton(
                tooltip: loc.toggleThemeTooltip,
                onPressed: widget.onToggleTheme,
                icon: Icon(
                  widget.themeMode == ThemeMode.dark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                ),
              ),
              const SizedBox(width: 6),
            ],
          ),
          body: SafeArea(
            top: false,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (useDesktopRail) ...<Widget>[
                  NavigationRail(
                    selectedIndex: _selectedTab,
                    onDestinationSelected: _selectTab,
                    labelType: NavigationRailLabelType.all,
                    destinations: <NavigationRailDestination>[
                      NavigationRailDestination(
                        icon: const Icon(Icons.receipt_long_outlined),
                        selectedIcon: const Icon(Icons.receipt_long),
                        label: Text(loc.tabBidiPos),
                      ),
                      NavigationRailDestination(
                        icon: const Icon(Icons.qr_code_2_outlined),
                        selectedIcon: const Icon(Icons.qr_code_2),
                        label: Text(loc.tabTlvInvoice),
                      ),
                      NavigationRailDestination(
                        icon: const Icon(Icons.language_outlined),
                        selectedIcon: const Icon(Icons.language),
                        label: Text(loc.tabGlobalUnicode),
                      ),
                      NavigationRailDestination(
                        icon: const Icon(Icons.data_object_outlined),
                        selectedIcon: const Icon(Icons.data_object),
                        label: Text(loc.tabJsonPlayground),
                      ),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                ],
                Expanded(
                  child: Column(
                    children: <Widget>[
                      _StudioWorkbenchControlBar(
                        paperSpec: _paperSpec,
                        simulateThermal: _simulateThermal,
                        ditheringMode: _ditheringMode,
                        simulateLanOffline: _simulateLanOffline,
                        onPaperChanged: (spec) => _rebuildDocumentAndTelemetry(
                          () => _paperSpec = spec,
                        ),
                        onSimulateChanged: (val) =>
                            setState(() => _simulateThermal = val),
                        onDitheringChanged: (mode) {
                          setState(() => _ditheringMode = mode);
                          unawaited(_refreshRenderTelemetry());
                        },
                        onFailoverToggle: (val) =>
                            setState(() => _simulateLanOffline = val),
                        onOpenPngLoupe: _openPngLoupeDialog,
                        onSpoolJob: _spoolSimulatedPrintJob,
                      ),
                      const Divider(height: 1),
                      Expanded(
                        child: _StudioResponsiveWorkspace(
                          selectedTab: _selectedTab,
                          activeDocument: _memoizedActiveDocument,
                          simulateThermal: _simulateThermal,
                          ditheringMode: _ditheringMode,
                          cutMode: _cutMode,
                          coffeeQuantity: _coffeeQuantity,
                          useLydCurrency: _useLydCurrency,
                          jsonController: _jsonController,
                          jsonHasError: _jsonHasError,
                          latestResult: _latestRenderResult,
                          matchingPrecomputedResult:
                              identical(
                                    _latestRenderedDocument,
                                    _memoizedActiveDocument,
                                  ) &&
                                  _latestRenderedDithering == _ditheringMode
                              ? _latestRenderResult
                              : null,
                          latestInspection: _latestInspection,
                          onOpenPngLoupe: _openPngLoupeDialog,
                          onCutChanged: (cut) {
                            setState(() => _cutMode = cut);
                            unawaited(_refreshRenderTelemetry());
                          },
                          onQuantityChanged: (nextQty) =>
                              _rebuildDocumentAndTelemetry(
                                () => _coffeeQuantity = nextQty,
                              ),
                          onCurrencyChanged: (useLyd) =>
                              _rebuildDocumentAndTelemetry(
                                () => _useLydCurrency = useLyd,
                              ),
                          onApplyJson: _applyJsonEdit,
                          onResetJson: _resetJsonSample,
                          onCopyText: _copyTextToClipboard,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: useDesktopRail
              ? null
              : NavigationBar(
                  selectedIndex: _selectedTab,
                  onDestinationSelected: _selectTab,
                  destinations: <NavigationDestination>[
                    NavigationDestination(
                      icon: const Icon(Icons.receipt_long_outlined),
                      selectedIcon: const Icon(Icons.receipt_long),
                      label: loc.tabBidiPos,
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.qr_code_2_outlined),
                      selectedIcon: const Icon(Icons.qr_code_2),
                      label: loc.tabTlvInvoice,
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.language_outlined),
                      selectedIcon: const Icon(Icons.language),
                      label: loc.tabGlobalUnicode,
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.data_object_outlined),
                      selectedIcon: const Icon(Icons.data_object),
                      label: loc.tabJsonPlayground,
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _StudioWorkbenchControlBar extends StatelessWidget {
  const _StudioWorkbenchControlBar({
    required this.paperSpec,
    required this.simulateThermal,
    required this.ditheringMode,
    required this.simulateLanOffline,
    required this.onPaperChanged,
    required this.onSimulateChanged,
    required this.onDitheringChanged,
    required this.onFailoverToggle,
    required this.onOpenPngLoupe,
    required this.onSpoolJob,
  });

  final PaperRollSpec paperSpec;
  final bool simulateThermal;
  final DitheringMode ditheringMode;
  final bool simulateLanOffline;
  final ValueChanged<PaperRollSpec> onPaperChanged;
  final ValueChanged<bool> onSimulateChanged;
  final ValueChanged<DitheringMode> onDitheringChanged;
  final ValueChanged<bool> onFailoverToggle;
  final VoidCallback onOpenPngLoupe;
  final VoidCallback onSpoolJob;

  @override
  Widget build(BuildContext context) {
    final loc = ExampleLocalizations.of(context)!;
    final selectedWidth = paperSpec.width == PaperRollWidth.custom
        ? PaperRollWidth.mm80
        : paperSpec.width;

    return LayoutBuilder(
      builder: (context, barConstraints) {
        final controls = <Widget>[
          SegmentedButton<PaperRollWidth>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              visualDensity: VisualDensity.compact,
            ),
            segments: const <ButtonSegment<PaperRollWidth>>[
              ButtonSegment<PaperRollWidth>(
                value: PaperRollWidth.mm58,
                label: Text('58mm'),
              ),
              ButtonSegment<PaperRollWidth>(
                value: PaperRollWidth.mm72,
                label: Text('72mm'),
              ),
              ButtonSegment<PaperRollWidth>(
                value: PaperRollWidth.mm80,
                label: Text('80mm'),
              ),
              ButtonSegment<PaperRollWidth>(
                value: PaperRollWidth.mm112,
                label: Text('112mm'),
              ),
            ],
            selected: <PaperRollWidth>{selectedWidth},
            onSelectionChanged: (selection) {
              final next = switch (selection.first) {
                PaperRollWidth.mm58 => PaperRollSpec.mm58,
                PaperRollWidth.mm72 => PaperRollSpec.mm72,
                PaperRollWidth.mm112 => PaperRollSpec.mm112,
                _ => PaperRollSpec.mm80,
              };
              onPaperChanged(next);
            },
          ),
          FilterChip(
            visualDensity: VisualDensity.compact,
            label: Text(loc.renderModeLabel),
            selected: simulateThermal,
            onSelected: onSimulateChanged,
          ),
          ...DitheringMode.values.map(
            (mode) => ChoiceChip(
              visualDensity: VisualDensity.compact,
              label: Text(mode.name),
              selected: ditheringMode == mode,
              onSelected: (_) => onDitheringChanged(mode),
            ),
          ),
          FilterChip(
            visualDensity: VisualDensity.compact,
            avatar: Icon(
              simulateLanOffline ? Icons.wifi_off : Icons.wifi,
              size: 16,
            ),
            label: Text(loc.simulateFailoverLabel),
            selected: simulateLanOffline,
            onSelected: onFailoverToggle,
          ),
          OutlinedButton.icon(
            onPressed: onOpenPngLoupe,
            icon: const Icon(Icons.zoom_in, size: 18),
            label: Text(loc.exportPngButton),
          ),
          FilledButton.icon(
            onPressed: onSpoolJob,
            icon: const Icon(Icons.print_outlined, size: 18),
            label: Text(loc.simulatePrintButton),
          ),
        ];

        if (barConstraints.maxWidth >= 680) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: controls,
              ),
            ),
          );
        }

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: controls
                .map(
                  (item) => Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: item,
                  ),
                )
                .toList(growable: false),
          ),
        );
      },
    );
  }
}

class _StudioResponsiveWorkspace extends StatelessWidget {
  const _StudioResponsiveWorkspace({
    required this.selectedTab,
    required this.activeDocument,
    required this.simulateThermal,
    required this.ditheringMode,
    required this.cutMode,
    required this.coffeeQuantity,
    required this.useLydCurrency,
    required this.jsonController,
    required this.jsonHasError,
    required this.latestResult,
    required this.matchingPrecomputedResult,
    required this.latestInspection,
    required this.onOpenPngLoupe,
    required this.onCutChanged,
    required this.onQuantityChanged,
    required this.onCurrencyChanged,
    required this.onApplyJson,
    required this.onResetJson,
    required this.onCopyText,
  });

  final int selectedTab;
  final ReceiptDocument activeDocument;
  final bool simulateThermal;
  final DitheringMode ditheringMode;
  final PaperCutMode cutMode;
  final int coffeeQuantity;
  final bool useLydCurrency;
  final TextEditingController jsonController;
  final bool jsonHasError;
  final ReceiptRenderResult? latestResult;
  final ReceiptRenderResult? matchingPrecomputedResult;
  final EscPosStreamInspection? latestInspection;
  final VoidCallback onOpenPngLoupe;
  final ValueChanged<PaperCutMode> onCutChanged;
  final ValueChanged<int> onQuantityChanged;
  final ValueChanged<bool> onCurrencyChanged;
  final VoidCallback onApplyJson;
  final VoidCallback onResetJson;
  final ValueChanged<String> onCopyText;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final isTwoColumn = constraints.maxWidth >= 820;

      final stage = _ThermalPaperDraftingStage(
        document: activeDocument,
        simulateThermal: simulateThermal,
        ditheringMode: ditheringMode,
        latestResult: latestResult,
        matchingPrecomputedResult: matchingPrecomputedResult,
        scrollable: isTwoColumn,
        onTapPreview: isTwoColumn ? null : onOpenPngLoupe,
      );

      final inspector = _SideInspectorPanel(
        selectedTab: selectedTab,
        paperSpec: activeDocument.paper,
        cutMode: cutMode,
        coffeeQuantity: coffeeQuantity,
        useLydCurrency: useLydCurrency,
        jsonController: jsonController,
        jsonHasError: jsonHasError,
        latestResult: latestResult,
        latestInspection: latestInspection,
        onCutChanged: onCutChanged,
        onQuantityChanged: onQuantityChanged,
        onCurrencyChanged: onCurrencyChanged,
        onApplyJson: onApplyJson,
        onResetJson: onResetJson,
        onCopyText: onCopyText,
      );

      if (isTwoColumn) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(flex: 6, child: stage),
            const VerticalDivider(width: 1),
            Expanded(
              flex: 5,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: inspector,
              ),
            ),
          ],
        );
      }

      return ListView(
        key: ValueKey<int>(selectedTab),
        padding: const EdgeInsets.all(12),
        children: <Widget>[stage, const SizedBox(height: 14), inspector],
      );
    },
  );
}

class _ThermalPaperDraftingStage extends StatelessWidget {
  const _ThermalPaperDraftingStage({
    required this.document,
    required this.simulateThermal,
    required this.ditheringMode,
    required this.latestResult,
    required this.matchingPrecomputedResult,
    required this.scrollable,
    this.onTapPreview,
  });

  final ReceiptDocument document;
  final bool simulateThermal;
  final DitheringMode ditheringMode;
  final ReceiptRenderResult? latestResult;
  final ReceiptRenderResult? matchingPrecomputedResult;
  final bool scrollable;
  final VoidCallback? onTapPreview;

  @override
  Widget build(BuildContext context) {
    final loc = ExampleLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final stageBg = isDark ? const Color(0xFF0B1120) : const Color(0xFFF1F5F9);
    final dotColor = isDark ? const Color(0xFF1E293B) : const Color(0xFFCBD5E1);
    final mmLabel = switch (document.paper.width) {
      PaperRollWidth.mm58 => '58 mm',
      PaperRollWidth.mm72 => '72 mm',
      PaperRollWidth.mm112 => '112 mm',
      _ => '80 mm',
    };
    final heightPx = latestResult?.layoutMetrics.heightPx ?? 0;
    final rollBadge = loc.stageBadgeTemplate(
      '\u2066$mmLabel\u2069',
      '\u2066${document.paper.printableWidthPx}\u2069',
      '\u2066${heightPx > 0 ? '$heightPx' : '...'}\u2069',
      '\u2066${document.paper.dpi}\u2069',
    );

    final previewMaxWidth = switch (document.paper.width) {
      PaperRollWidth.mm58 => 300.0,
      PaperRollWidth.mm72 => 375.0,
      PaperRollWidth.mm112 => 520.0,
      _ => document.paper.printableWidthPx <= 400 ? 310.0 : 420.0,
    };
    final previewWidget = ThermalReceiptPreview(
      document: document,
      simulateThermalDithering: simulateThermal,
      ditheringMode: ditheringMode,
      enableInteractiveZoom: scrollable,
      maxDisplayWidth: previewMaxWidth,
      precomputedRenderResult: matchingPrecomputedResult,
    );

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: Text(
            rollBadge,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (onTapPreview != null)
          GestureDetector(onTap: onTapPreview, child: previewWidget)
        else
          previewWidget,
        const SizedBox(height: 12),
        Text(
          loc.zoomHintLabel,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );

    if (scrollable) {
      return ColoredBox(
        color: stageBg,
        child: CustomPaint(
          painter: _DraftingDotGridPainter(dotColor: dotColor),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: content,
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: ColoredBox(
        color: stageBg,
        child: CustomPaint(
          painter: _DraftingDotGridPainter(dotColor: dotColor),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            child: content,
          ),
        ),
      ),
    );
  }
}

class _DraftingDotGridPainter extends CustomPainter {
  const _DraftingDotGridPainter({required this.dotColor});

  final Color dotColor;

  @override
  void paint(Canvas canvas, Size size) {
    const step = 22.0;
    final paint = Paint()..color = dotColor;
    for (var y = 11.0; y < size.height; y += step) {
      for (var x = 11.0; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.0, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DraftingDotGridPainter oldDelegate) =>
      oldDelegate.dotColor != dotColor;
}

class _SideInspectorPanel extends StatelessWidget {
  const _SideInspectorPanel({
    required this.selectedTab,
    required this.paperSpec,
    required this.cutMode,
    required this.coffeeQuantity,
    required this.useLydCurrency,
    required this.jsonController,
    required this.jsonHasError,
    required this.latestResult,
    required this.latestInspection,
    required this.onCutChanged,
    required this.onQuantityChanged,
    required this.onCurrencyChanged,
    required this.onApplyJson,
    required this.onResetJson,
    required this.onCopyText,
  });

  final int selectedTab;
  final PaperRollSpec paperSpec;
  final PaperCutMode cutMode;
  final int coffeeQuantity;
  final bool useLydCurrency;
  final TextEditingController jsonController;
  final bool jsonHasError;
  final ReceiptRenderResult? latestResult;
  final EscPosStreamInspection? latestInspection;
  final ValueChanged<PaperCutMode> onCutChanged;
  final ValueChanged<int> onQuantityChanged;
  final ValueChanged<bool> onCurrencyChanged;
  final VoidCallback onApplyJson;
  final VoidCallback onResetJson;
  final ValueChanged<String> onCopyText;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      _ProtocolDiagnosticsCard(
        inspection: latestInspection,
        cutMode: cutMode,
        onCutChanged: onCutChanged,
      ),
      const SizedBox(height: 12),
      if (selectedTab == 1) ...<Widget>[
        _TlvAndCurrencyPanel(
          paperSpec: paperSpec,
          coffeeQuantity: coffeeQuantity,
          useLydCurrency: useLydCurrency,
          onQuantityChanged: onQuantityChanged,
          onCurrencyChanged: onCurrencyChanged,
          onCopyText: onCopyText,
        ),
        const SizedBox(height: 12),
      ],
      if (selectedTab == 3) ...<Widget>[
        _JsonPlaygroundCard(
          jsonController: jsonController,
          jsonHasError: jsonHasError,
          onApplyJson: onApplyJson,
          onResetJson: onResetJson,
          onCopyText: onCopyText,
        ),
        const SizedBox(height: 12),
      ],
      _EscPosHexSummaryCard(latestResult: latestResult, onCopyText: onCopyText),
    ],
  );
}

class _ProtocolDiagnosticsCard extends StatelessWidget {
  const _ProtocolDiagnosticsCard({
    required this.inspection,
    required this.cutMode,
    required this.onCutChanged,
  });

  final EscPosStreamInspection? inspection;
  final PaperCutMode cutMode;
  final ValueChanged<PaperCutMode> onCutChanged;

  @override
  Widget build(BuildContext context) {
    final loc = ExampleLocalizations.of(context)!;
    final info = inspection;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              loc.protocolVerifiedTitle,
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            if (info != null)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  Chip(
                    visualDensity: VisualDensity.compact,
                    avatar: const Icon(Icons.check_circle, size: 16),
                    label: Text(loc.protocolInitOk),
                  ),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      loc.protocolBandsTemplate(
                        '${info.rasterBandCount}',
                        '${info.totalBytes}',
                      ),
                    ),
                  ),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      loc.telemetryDimensions(
                        '${info.rasterWidthPx}',
                        '${info.rasterHeightPx}',
                      ),
                    ),
                  ),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(loc.protocolCutTemplate(info.cutMode.name)),
                  ),
                ],
              ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  '${loc.cutModeLabel}:',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                ...PaperCutMode.values.map(
                  (mode) => ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(mode.name),
                    selected: cutMode == mode,
                    onSelected: (_) => onCutChanged(mode),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TlvAndCurrencyPanel extends StatelessWidget {
  const _TlvAndCurrencyPanel({
    required this.paperSpec,
    required this.coffeeQuantity,
    required this.useLydCurrency,
    required this.onQuantityChanged,
    required this.onCurrencyChanged,
    required this.onCopyText,
  });

  final PaperRollSpec paperSpec;
  final int coffeeQuantity;
  final bool useLydCurrency;
  final ValueChanged<int> onQuantityChanged;
  final ValueChanged<bool> onCurrencyChanged;
  final ValueChanged<String> onCopyText;

  @override
  Widget build(BuildContext context) {
    final loc = ExampleLocalizations.of(context)!;
    final bundle = DemoReceipts.buildInteractiveTaxReceipt(
      paper: paperSpec,
      quantity: coffeeQuantity,
      useLyd: useLydCurrency,
    );
    final decodedFields = ReceiptTlvCodec.decodeBase64(bundle.tlvBase64);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    loc.tlvInspectorTitle,
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  tooltip: loc.copyButton,
                  visualDensity: VisualDensity.compact,
                  onPressed: () => onCopyText(bundle.tlvBase64),
                  icon: const Icon(Icons.copy_outlined, size: 17),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(loc.currencyModeLabel),
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  segments: const <ButtonSegment<bool>>[
                    ButtonSegment<bool>(
                      value: false,
                      label: Text('SAR (2-dec)'),
                    ),
                    ButtonSegment<bool>(
                      value: true,
                      label: Text('LYD (3-dec)'),
                    ),
                  ],
                  selected: <bool>{useLydCurrency},
                  onSelectionChanged: (s) => onCurrencyChanged(s.first),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(loc.qtyStepperLabel),
                IconButton.outlined(
                  visualDensity: VisualDensity.compact,
                  onPressed: coffeeQuantity > 1
                      ? () => onQuantityChanged(coffeeQuantity - 1)
                      : null,
                  icon: const Icon(Icons.remove, size: 18),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    '$coffeeQuantity',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ),
                IconButton.outlined(
                  visualDensity: VisualDensity.compact,
                  onPressed: coffeeQuantity < 50
                      ? () => onQuantityChanged(coffeeQuantity + 1)
                      : null,
                  icon: const Icon(Icons.add, size: 18),
                ),
              ],
            ),
            const Divider(height: 24),
            Directionality(
              textDirection: TextDirection.ltr,
              child: SelectableText(
                bundle.tlvBase64,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5),
              ),
            ),
            const SizedBox(height: 8),
            ...decodedFields.map(
              (field) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Directionality(
                  textDirection: TextDirection.ltr,
                  child: CircleAvatar(
                    radius: 13,
                    child: Text(
                      'T${field.tag}',
                      style: const TextStyle(fontSize: 10.5),
                    ),
                  ),
                ),
                title: Text(field.value, overflow: TextOverflow.ellipsis),
                trailing: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    '${field.byteLength} B',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _JsonPlaygroundCard extends StatelessWidget {
  const _JsonPlaygroundCard({
    required this.jsonController,
    required this.jsonHasError,
    required this.onApplyJson,
    required this.onResetJson,
    required this.onCopyText,
  });

  final TextEditingController jsonController;
  final bool jsonHasError;
  final VoidCallback onApplyJson;
  final VoidCallback onResetJson;
  final ValueChanged<String> onCopyText;

  @override
  Widget build(BuildContext context) {
    final loc = ExampleLocalizations.of(context)!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  loc.jsonEditorTitle,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    IconButton(
                      tooltip: loc.copyButton,
                      visualDensity: VisualDensity.compact,
                      onPressed: () => onCopyText(jsonController.text),
                      icon: const Icon(Icons.copy_outlined, size: 17),
                    ),
                    TextButton(
                      onPressed: onResetJson,
                      child: Text(loc.resetJsonButton),
                    ),
                    FilledButton(
                      onPressed: onApplyJson,
                      child: Text(loc.applyJsonButton),
                    ),
                  ],
                ),
              ],
            ),
            if (jsonHasError) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                loc.invalidJsonBanner,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Directionality(
              textDirection: TextDirection.ltr,
              child: TextField(
                controller: jsonController,
                maxLines: 13,
                onTapOutside: (_) => FocusScope.of(context).unfocus(),
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                decoration: const InputDecoration(border: OutlineInputBorder()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EscPosHexSummaryCard extends StatelessWidget {
  const _EscPosHexSummaryCard({
    required this.latestResult,
    required this.onCopyText,
  });

  final ReceiptRenderResult? latestResult;
  final ValueChanged<String> onCopyText;

  static String _formatHexSlice(List<int> bytes) => bytes
      .map((b) => b.toRadixString(16).toUpperCase().padLeft(2, '0'))
      .join(' ');

  @override
  Widget build(BuildContext context) {
    final loc = ExampleLocalizations.of(context)!;
    final res = latestResult;
    if (res == null) {
      return const SizedBox.shrink();
    }

    final payload = res.escPosBytes;
    final headLen = payload.length < 32 ? payload.length : 32;
    final tailStart = payload.length > 16 ? payload.length - 16 : 0;
    final hexSummary =
        'HEAD [0..$headLen]:\n${_formatHexSlice(payload.sublist(0, headLen))}\n\n'
        'TAIL [$tailStart..${payload.length}]:\n${_formatHexSlice(payload.sublist(tailStart))}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    loc.hexInspectorTitle,
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  tooltip: loc.copyButton,
                  visualDensity: VisualDensity.compact,
                  onPressed: () => onCopyText(hexSummary),
                  icon: const Icon(Icons.copy_outlined, size: 17),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Directionality(
              textDirection: TextDirection.ltr,
              child: SelectableText(
                hexSummary,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PngLoupeDialog extends StatelessWidget {
  const _PngLoupeDialog({
    required this.imageProvider,
    required this.byteLength,
  });

  final ImageProvider<Object> imageProvider;
  final int byteLength;

  @override
  Widget build(BuildContext context) {
    final loc = ExampleLocalizations.of(context)!;
    final viewport = MediaQuery.sizeOf(context);
    final dialogWidth = (viewport.width - 48).clamp(200.0, 480.0);
    final dialogHeight = (viewport.height * 0.66).clamp(180.0, 540.0);

    return AlertDialog(
      title: Text(
        loc.pngDialogTitle('$byteLength'),
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
      content: SizedBox(
        width: dialogWidth,
        height: dialogHeight,
        child: InteractiveViewer(
          minScale: 1.0,
          maxScale: 6.0,
          child: Center(
            child: Image(
              image: imageProvider,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
            ),
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(loc.closeButton),
        ),
      ],
    );
  }
}
