import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:thermal_receipt_kit/thermal_receipt_kit.dart';

import 'demo_receipts.dart';
import 'l10n/generated/app_localizations.dart';

void main() {
  runApp(const ThermalReceiptStudioApp());
}

/// Interactive bilingual (`AR` RTL / `EN` LTR) WebAssembly showcase for
/// `thermal_receipt_kit`.
class ThermalReceiptStudioApp extends StatefulWidget {
  /// Creates the interactive thermal receipt studio application.
  const ThermalReceiptStudioApp({super.key});

  @override
  State<ThermalReceiptStudioApp> createState() =>
      _ThermalReceiptStudioAppState();
}

class _ThermalReceiptStudioAppState extends State<ThermalReceiptStudioApp> {
  Locale _locale = const Locale('en');
  ThemeMode _themeMode = ThemeMode.light;

  void _toggleLocale() {
    setState(() {
      _locale = _locale.languageCode == 'ar'
          ? const Locale('en')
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
      supportedLocales: ExampleLocalizations.supportedLocales,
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
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: seedColor,
        brightness: Brightness.dark,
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

  // Tab 2 interactive tax & currency state:
  int _coffeeQuantity = 2;
  bool _useLydCurrency = false;

  // Tab 4 live JSON playground & hex telemetry state:
  late final TextEditingController _jsonController;
  ReceiptDocument? _customJsonDoc;
  bool _jsonHasError = false;
  ReceiptRenderResult? _latestRenderResult;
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
    final initialDoc = DemoReceipts.buildBidiCafeReceipt(_paperSpec);
    _jsonController = TextEditingController(
      text: initialDoc.toJsonString(pretty: true),
    );
    _customJsonDoc = initialDoc;
    unawaited(_refreshRenderTelemetry());
  }

  @override
  void dispose() {
    _renderToken++;
    _jsonController.dispose();
    super.dispose();
  }

  ReceiptDocument get _activeDocument => switch (_selectedTab) {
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

  Future<void> _refreshRenderTelemetry() async {
    final token = ++_renderToken;
    final result = await const ReceiptCanvasRenderer().render(
      _activeDocument,
      options: EscPosPrintOptions(
        ditheringMode: _ditheringMode,
        cutMode: _cutMode,
        maxBandHeightPx: 128,
      ),
    );
    if (!mounted || token != _renderToken) return;
    setState(() {
      _latestRenderResult = result;
    });
  }

  void _applyJsonEdit() {
    try {
      final parsed = ReceiptDocument.fromJsonString(_jsonController.text);
      setState(() {
        _customJsonDoc = parsed;
        _paperSpec = parsed.paper;
        _jsonHasError = false;
      });
      unawaited(_refreshRenderTelemetry());
    } on Object {
      setState(() {
        _jsonHasError = true;
      });
    }
  }

  void _resetJsonSample() {
    final sample = DemoReceipts.buildBidiCafeReceipt(_paperSpec);
    setState(() {
      _customJsonDoc = sample;
      _jsonController.text = sample.toJsonString(pretty: true);
      _jsonHasError = false;
    });
    unawaited(_refreshRenderTelemetry());
  }

  Future<void> _spoolSimulatedPrintJob() async {
    final loc = ExampleLocalizations.of(context)!;
    final spooler = ThermalReceiptSpooler(
      primaryTransport: _primaryTransport,
      fallbackTransport: _backupTransport,
    );
    final job = await spooler.printDocument(
      _activeDocument,
      options: EscPosPrintOptions(
        ditheringMode: _ditheringMode,
        cutMode: _cutMode,
        maxBandHeightPx: 128,
        transportMtuBytes: 256,
      ),
    );
    if (!mounted) return;
    setState(() {
      _latestRenderResult = job.renderResult;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          loc.spoolSuccessToast(
            WesternDigitsNormalizer.normalize('${job.bytesSent}'),
            WesternDigitsNormalizer.normalize('${job.framesSent}'),
            job.transportId,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = ExampleLocalizations.of(context)!;
    final activeDoc = _activeDocument;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              loc.appTitle,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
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
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: <Widget>[
          _StudioToolbar(
            paperSpec: _paperSpec,
            simulateThermal: _simulateThermal,
            ditheringMode: _ditheringMode,
            cutMode: _cutMode,
            latestResult: _latestRenderResult,
            onPaperChanged: (spec) {
              setState(() => _paperSpec = spec);
              unawaited(_refreshRenderTelemetry());
            },
            onSimulateChanged: (val) => setState(() => _simulateThermal = val),
            onDitheringChanged: (mode) {
              setState(() => _ditheringMode = mode);
              unawaited(_refreshRenderTelemetry());
            },
            onCutChanged: (cut) {
              setState(() => _cutMode = cut);
              unawaited(_refreshRenderTelemetry());
            },
            onSpoolJob: _spoolSimulatedPrintJob,
          ),
          const Divider(height: 1),
          Expanded(
            child: _StudioResponsiveWorkspace(
              selectedTab: _selectedTab,
              activeDocument: activeDoc,
              simulateThermal: _simulateThermal,
              ditheringMode: _ditheringMode,
              coffeeQuantity: _coffeeQuantity,
              useLydCurrency: _useLydCurrency,
              jsonController: _jsonController,
              jsonHasError: _jsonHasError,
              latestResult: _latestRenderResult,
              onQuantityChanged: (nextQty) {
                setState(() => _coffeeQuantity = nextQty);
                unawaited(_refreshRenderTelemetry());
              },
              onCurrencyChanged: (useLyd) {
                setState(() => _useLydCurrency = useLyd);
                unawaited(_refreshRenderTelemetry());
              },
              onApplyJson: _applyJsonEdit,
              onResetJson: _resetJsonSample,
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (idx) {
          setState(() => _selectedTab = idx);
          unawaited(_refreshRenderTelemetry());
        },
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
  }
}

class _StudioToolbar extends StatelessWidget {
  const _StudioToolbar({
    required this.paperSpec,
    required this.simulateThermal,
    required this.ditheringMode,
    required this.cutMode,
    required this.latestResult,
    required this.onPaperChanged,
    required this.onSimulateChanged,
    required this.onDitheringChanged,
    required this.onCutChanged,
    required this.onSpoolJob,
  });

  final PaperRollSpec paperSpec;
  final bool simulateThermal;
  final DitheringMode ditheringMode;
  final PaperCutMode cutMode;
  final ReceiptRenderResult? latestResult;
  final ValueChanged<PaperRollSpec> onPaperChanged;
  final ValueChanged<bool> onSimulateChanged;
  final ValueChanged<DitheringMode> onDitheringChanged;
  final ValueChanged<PaperCutMode> onCutChanged;
  final VoidCallback onSpoolJob;

  @override
  Widget build(BuildContext context) {
    final loc = ExampleLocalizations.of(context)!;
    final res = latestResult;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          SegmentedButton<PaperRollWidth>(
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
            ],
            selected: <PaperRollWidth>{
              paperSpec.width == PaperRollWidth.custom
                  ? PaperRollWidth.mm80
                  : paperSpec.width,
            },
            onSelectionChanged: (selection) {
              final next = switch (selection.first) {
                PaperRollWidth.mm58 => PaperRollSpec.mm58,
                PaperRollWidth.mm72 => PaperRollSpec.mm72,
                _ => PaperRollSpec.mm80,
              };
              onPaperChanged(next);
            },
          ),
          FilterChip(
            label: Text(loc.renderModeLabel),
            selected: simulateThermal,
            onSelected: onSimulateChanged,
          ),
          DropdownButton<DitheringMode>(
            value: ditheringMode,
            underline: const SizedBox.shrink(),
            onChanged: (mode) {
              if (mode != null) onDitheringChanged(mode);
            },
            items: DitheringMode.values
                .map(
                  (m) => DropdownMenuItem<DitheringMode>(
                    value: m,
                    child: Text(m.name),
                  ),
                )
                .toList(growable: false),
          ),
          DropdownButton<PaperCutMode>(
            value: cutMode,
            underline: const SizedBox.shrink(),
            onChanged: (mode) {
              if (mode != null) onCutChanged(mode);
            },
            items: PaperCutMode.values
                .map(
                  (c) => DropdownMenuItem<PaperCutMode>(
                    value: c,
                    child: Text('${loc.cutModeLabel}: ${c.name}'),
                  ),
                )
                .toList(growable: false),
          ),
          FilledButton.icon(
            onPressed: onSpoolJob,
            icon: const Icon(Icons.print_outlined, size: 18),
            label: Text(loc.simulatePrintButton),
          ),
          if (res != null) ...<Widget>[
            Chip(
              visualDensity: VisualDensity.compact,
              label: Text(
                loc.telemetryDimensions(
                  '${res.layoutMetrics.widthPx}',
                  '${res.layoutMetrics.heightPx}',
                ),
              ),
            ),
            Chip(
              visualDensity: VisualDensity.compact,
              label: Text(
                loc.telemetryEscPos(
                  '${res.escPosBytes.length}',
                  '${res.bandCount}',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StudioResponsiveWorkspace extends StatelessWidget {
  const _StudioResponsiveWorkspace({
    required this.selectedTab,
    required this.activeDocument,
    required this.simulateThermal,
    required this.ditheringMode,
    required this.coffeeQuantity,
    required this.useLydCurrency,
    required this.jsonController,
    required this.jsonHasError,
    required this.latestResult,
    required this.onQuantityChanged,
    required this.onCurrencyChanged,
    required this.onApplyJson,
    required this.onResetJson,
  });

  final int selectedTab;
  final ReceiptDocument activeDocument;
  final bool simulateThermal;
  final DitheringMode ditheringMode;
  final int coffeeQuantity;
  final bool useLydCurrency;
  final TextEditingController jsonController;
  final bool jsonHasError;
  final ReceiptRenderResult? latestResult;
  final ValueChanged<int> onQuantityChanged;
  final ValueChanged<bool> onCurrencyChanged;
  final VoidCallback onApplyJson;
  final VoidCallback onResetJson;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final isWide = constraints.maxWidth >= 900;
      final previewPane = SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ThermalReceiptPreview(
          document: activeDocument,
          simulateThermalDithering: simulateThermal,
          ditheringMode: ditheringMode,
          maxDisplayWidth: activeDocument.paper.printableWidthPx <= 400
              ? 320
              : 430,
        ),
      );

      final sideInspector = _SideInspectorPanel(
        selectedTab: selectedTab,
        paperSpec: activeDocument.paper,
        coffeeQuantity: coffeeQuantity,
        useLydCurrency: useLydCurrency,
        jsonController: jsonController,
        jsonHasError: jsonHasError,
        latestResult: latestResult,
        onQuantityChanged: onQuantityChanged,
        onCurrencyChanged: onCurrencyChanged,
        onApplyJson: onApplyJson,
        onResetJson: onResetJson,
      );

      if (isWide) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(flex: 5, child: previewPane),
            const VerticalDivider(width: 1),
            Expanded(flex: 5, child: sideInspector),
          ],
        );
      }

      return ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          ThermalReceiptPreview(
            document: activeDocument,
            simulateThermalDithering: simulateThermal,
            ditheringMode: ditheringMode,
            maxDisplayWidth: activeDocument.paper.printableWidthPx <= 400
                ? 300
                : 400,
          ),
          const SizedBox(height: 16),
          sideInspector,
        ],
      );
    },
  );
}

class _SideInspectorPanel extends StatelessWidget {
  const _SideInspectorPanel({
    required this.selectedTab,
    required this.paperSpec,
    required this.coffeeQuantity,
    required this.useLydCurrency,
    required this.jsonController,
    required this.jsonHasError,
    required this.latestResult,
    required this.onQuantityChanged,
    required this.onCurrencyChanged,
    required this.onApplyJson,
    required this.onResetJson,
  });

  final int selectedTab;
  final PaperRollSpec paperSpec;
  final int coffeeQuantity;
  final bool useLydCurrency;
  final TextEditingController jsonController;
  final bool jsonHasError;
  final ReceiptRenderResult? latestResult;
  final ValueChanged<int> onQuantityChanged;
  final ValueChanged<bool> onCurrencyChanged;
  final VoidCallback onApplyJson;
  final VoidCallback onResetJson;

  @override
  Widget build(BuildContext context) {
    if (selectedTab == 1) {
      return _TlvAndCurrencyPanel(
        paperSpec: paperSpec,
        coffeeQuantity: coffeeQuantity,
        useLydCurrency: useLydCurrency,
        onQuantityChanged: onQuantityChanged,
        onCurrencyChanged: onCurrencyChanged,
      );
    }
    if (selectedTab == 3) {
      return _JsonAndHexPlaygroundPanel(
        jsonController: jsonController,
        jsonHasError: jsonHasError,
        latestResult: latestResult,
        onApplyJson: onApplyJson,
        onResetJson: onResetJson,
      );
    }
    return _EscPosHexSummaryCard(latestResult: latestResult);
  }
}

class _TlvAndCurrencyPanel extends StatelessWidget {
  const _TlvAndCurrencyPanel({
    required this.paperSpec,
    required this.coffeeQuantity,
    required this.useLydCurrency,
    required this.onQuantityChanged,
    required this.onCurrencyChanged,
  });

  final PaperRollSpec paperSpec;
  final int coffeeQuantity;
  final bool useLydCurrency;
  final ValueChanged<int> onQuantityChanged;
  final ValueChanged<bool> onCurrencyChanged;

  @override
  Widget build(BuildContext context) {
    final loc = ExampleLocalizations.of(context)!;
    final bundle = DemoReceipts.buildInteractiveTaxReceipt(
      paper: paperSpec,
      quantity: coffeeQuantity,
      useLyd: useLydCurrency,
    );
    final decodedFields = ReceiptTlvCodec.decodeBase64(bundle.tlvBase64);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                loc.tlvInspectorTitle,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(loc.currencyModeLabel),
                  SegmentedButton<bool>(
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
              Row(
                children: <Widget>[
                  Text(loc.qtyStepperLabel),
                  const SizedBox(width: 12),
                  IconButton.outlined(
                    onPressed: coffeeQuantity > 1
                        ? () => onQuantityChanged(coffeeQuantity - 1)
                        : null,
                    icon: const Icon(Icons.remove),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      '$coffeeQuantity',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton.outlined(
                    onPressed: coffeeQuantity < 50
                        ? () => onQuantityChanged(coffeeQuantity + 1)
                        : null,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              const Divider(height: 24),
              SelectableText(
                bundle.tlvBase64,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
              const SizedBox(height: 12),
              ...decodedFields.map(
                (field) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    radius: 14,
                    child: Text(
                      'T${field.tag}',
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                  title: Text(field.value),
                  trailing: Text(
                    '${field.byteLength} UTF-8 B',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JsonAndHexPlaygroundPanel extends StatelessWidget {
  const _JsonAndHexPlaygroundPanel({
    required this.jsonController,
    required this.jsonHasError,
    required this.latestResult,
    required this.onApplyJson,
    required this.onResetJson,
  });

  final TextEditingController jsonController;
  final bool jsonHasError;
  final ReceiptRenderResult? latestResult;
  final VoidCallback onApplyJson;
  final VoidCallback onResetJson;

  @override
  Widget build(BuildContext context) {
    final loc = ExampleLocalizations.of(context)!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          loc.jsonEditorTitle,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      TextButton(
                        onPressed: onResetJson,
                        child: Text(loc.resetJsonButton),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: onApplyJson,
                        child: Text(loc.applyJsonButton),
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
                      maxLines: 14,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _EscPosHexSummaryCard(latestResult: latestResult),
        ],
      ),
    );
  }
}

class _EscPosHexSummaryCard extends StatelessWidget {
  const _EscPosHexSummaryCard({required this.latestResult});

  final ReceiptRenderResult? latestResult;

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

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                loc.hexInspectorTitle,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Directionality(
                textDirection: TextDirection.ltr,
                child: SelectableText(
                  hexSummary,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
