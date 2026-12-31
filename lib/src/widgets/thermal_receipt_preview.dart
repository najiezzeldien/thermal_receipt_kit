import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../escpos/esc_pos_print_options.dart';
import '../localization/thermal_receipt_localizations.dart';
import '../models/receipt_document.dart';
import '../models/receipt_image_node.dart';
import '../raster/dithering_mode.dart';
import '../raster/receipt_canvas_renderer.dart';
import '../raster/receipt_layout_metrics.dart';
import '../raster/receipt_render_result.dart';

/// Responsive POS thermal paper roll preview widget supporting instant vector
/// rendering, memoized layout metrics, and live 1-bit monochrome thermal dot
/// simulation with deterministic GPU image disposal.
class ThermalReceiptPreview extends StatefulWidget {
  /// Creates a responsive thermal receipt preview for [document].
  const ThermalReceiptPreview({
    required this.document,
    super.key,
    this.simulateThermalDithering = false,
    this.ditheringMode = DitheringMode.atkinson,
    this.thresholdLuminance = 160,
    this.showSerratedEdges = true,
    this.maxDisplayWidth = 440.0,
    this.elevationShadow = true,
    this.enableInteractiveZoom = false,
    this.maxZoomScale = 4.0,
    this.renderer = const ReceiptCanvasRenderer(),
    this.precomputedRenderResult,
  });

  /// Declarative receipt document to measure and preview.
  final ReceiptDocument document;

  /// Whether to render the true 1-bit dithered thermal dot output instead of
  /// smooth vector anti-aliasing.
  final bool simulateThermalDithering;

  /// Halftoning mode used when [simulateThermalDithering] is `true`.
  final DitheringMode ditheringMode;

  /// Luminance cutoff (`1..254`) used when [simulateThermalDithering] is `true`.
  final int thresholdLuminance;

  /// Whether serrated tear-bar teeth are clipped at the top and bottom edges of
  /// the simulated thermal paper roll.
  final bool showSerratedEdges;

  /// Maximum logical pixel width of the paper roll card on wide tablet/desktop
  /// viewports.
  final double maxDisplayWidth;

  /// Whether a subtle drop shadow frames the paper roll against the host surface.
  final bool elevationShadow;

  /// Whether pinch-to-zoom and wheel-zoom inspection up to [maxZoomScale] is
  /// enabled around the rendered receipt roll.
  final bool enableInteractiveZoom;

  /// Maximum interactive zoom factor when [enableInteractiveZoom] is `true`.
  final double maxZoomScale;

  /// Renderer used to measure and paint [document].
  final ReceiptCanvasRenderer renderer;

  /// Optional precomputed [ReceiptRenderResult] for [document] matching
  /// [ditheringMode] and [thresholdLuminance].
  ///
  /// When supplied by a host POS screen or workbench that already rendered the
  /// receipt for `ESC/POS` transmission or diagnostics, [ThermalReceiptPreview]
  /// reuses its 1-bit `monochromeRaster` directly without performing a second
  /// canvas rasterization pass.
  final ReceiptRenderResult? precomputedRenderResult;

  @override
  State<ThermalReceiptPreview> createState() => _ThermalReceiptPreviewState();
}

class _ThermalReceiptPreviewState extends State<ThermalReceiptPreview> {
  late ReceiptLayoutMetrics _cachedMetrics;
  ui.Image? _simulatedImage;
  Map<int, ui.Image> _decodedVectorImages = const <int, ui.Image>{};
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _cachedMetrics = widget.renderer.measure(widget.document);
    _refreshAssets();
  }

  @override
  void didUpdateWidget(covariant ThermalReceiptPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    final docOrRendererChanged =
        oldWidget.document != widget.document ||
        oldWidget.renderer != widget.renderer;
    if (docOrRendererChanged) {
      _cachedMetrics = widget.renderer.measure(widget.document);
      _disposeSimulatedImage();
      _disposeVectorImages();
    }
    final simChanged =
        docOrRendererChanged ||
        oldWidget.simulateThermalDithering != widget.simulateThermalDithering ||
        oldWidget.ditheringMode != widget.ditheringMode ||
        oldWidget.thresholdLuminance != widget.thresholdLuminance ||
        (widget.simulateThermalDithering &&
            oldWidget.precomputedRenderResult !=
                widget.precomputedRenderResult &&
            widget.precomputedRenderResult != null);
    if (simChanged) {
      _refreshAssets();
    }
  }

  @override
  void dispose() {
    _generation++;
    _disposeSimulatedImage();
    _disposeVectorImages();
    super.dispose();
  }

  void _disposeSimulatedImage() {
    final existing = _simulatedImage;
    _simulatedImage = null;
    existing?.dispose();
  }

  void _disposeVectorImages() {
    for (final img in _decodedVectorImages.values) {
      img.dispose();
    }
    _decodedVectorImages = const <int, ui.Image>{};
  }

  void _refreshAssets() {
    final currentGen = ++_generation;
    if (widget.simulateThermalDithering) {
      _disposeVectorImages();
      unawaited(_computeThermalSimulation(currentGen));
    } else {
      _disposeSimulatedImage();
      unawaited(_warmVectorImages(currentGen));
    }
  }

  Future<void> _warmVectorImages(int token) async {
    final decoded = <int, ui.Image>{};
    try {
      for (var i = 0; i < widget.document.nodes.length; i++) {
        final node = widget.document.nodes[i];
        if (node is ReceiptImageNode) {
          final completer = Completer<ui.Image>();
          ui.decodeImageFromPixels(
            node.rgbaBytes,
            node.width,
            node.height,
            ui.PixelFormat.rgba8888,
            completer.complete,
          );
          final img = await completer.future;
          if (!mounted || token != _generation) {
            img.dispose();
            for (final prev in decoded.values) {
              prev.dispose();
            }
            return;
          }
          decoded[i] = img;
        }
      }
    } on Object {
      for (final prev in decoded.values) {
        prev.dispose();
      }
      rethrow;
    }
    if (decoded.isEmpty) {
      if (_decodedVectorImages.isNotEmpty) {
        setState(_disposeVectorImages);
      }
      return;
    }
    setState(() {
      _disposeVectorImages();
      _decodedVectorImages = decoded;
    });
  }

  Future<void> _computeThermalSimulation(int token) async {
    final precomputed = widget.precomputedRenderResult;
    final canReusePrecomputed =
        precomputed != null &&
        precomputed.monochromeRaster.width == _cachedMetrics.widthPx &&
        precomputed.monochromeRaster.height == _cachedMetrics.heightPx;
    final result = canReusePrecomputed
        ? precomputed
        : await widget.renderer.render(
            widget.document,
            options: EscPosPrintOptions(
              ditheringMode: widget.ditheringMode,
              thresholdLuminance: widget.thresholdLuminance,
              trimTrailingBlankRows: false,
            ),
          );
    if (!mounted || token != _generation) return;

    final previewBitmap = result.monochromeRaster.toRgbaPreviewBitmap();
    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      previewBitmap.rgbaBytes,
      previewBitmap.width,
      previewBitmap.height,
      ui.PixelFormat.rgba8888,
      completer.complete,
    );
    final decoded = await completer.future;
    if (!mounted || token != _generation) {
      decoded.dispose();
      return;
    }
    setState(() {
      _simulatedImage?.dispose();
      _simulatedImage = decoded;
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = ThermalReceiptLocalizations.of(context);
    final metrics = _cachedMetrics;
    final aspectRatio = metrics.widthPx / metrics.heightPx;
    final semanticsText = widget.document.nodes.isEmpty
        ? loc.emptyReceiptLabel
        : '${loc.receiptPreviewLabel} (${loc.formatDimensions(metrics.widthPx, metrics.heightPx)})';

    return Semantics(
      container: true,
      image: true,
      label: semanticsText,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final boundedMax = constraints.hasBoundedWidth
              ? constraints.maxWidth
              : widget.maxDisplayWidth;
          final rollWidth = boundedMax < widget.maxDisplayWidth
              ? boundedMax
              : widget.maxDisplayWidth;

          final paperCard = Center(
            child: SizedBox(
              width: rollWidth,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  boxShadow: widget.elevationShadow
                      ? const <BoxShadow>[
                          BoxShadow(
                            color: Color(0x24000000),
                            blurRadius: 22,
                            offset: Offset(0, 10),
                          ),
                        ]
                      : const <BoxShadow>[],
                ),
                child: ClipPath(
                  clipper: widget.showSerratedEdges
                      ? const _SerratedReceiptClipper()
                      : null,
                  child: RepaintBoundary(
                    child: AspectRatio(
                      aspectRatio: aspectRatio,
                      child: _ReceiptSurfaceCanvas(
                        document: widget.document,
                        renderer: widget.renderer,
                        intrinsicWidth: metrics.widthPx.toDouble(),
                        intrinsicHeight: metrics.heightPx.toDouble(),
                        simulatedImage: widget.simulateThermalDithering
                            ? _simulatedImage
                            : null,
                        decodedVectorImages: _decodedVectorImages,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );

          if (!widget.enableInteractiveZoom) {
            return paperCard;
          }
          return InteractiveViewer(
            minScale: 1.0,
            maxScale: widget.maxZoomScale,
            child: paperCard,
          );
        },
      ),
    );
  }
}

class _ReceiptSurfaceCanvas extends StatelessWidget {
  const _ReceiptSurfaceCanvas({
    required this.document,
    required this.renderer,
    required this.intrinsicWidth,
    required this.intrinsicHeight,
    required this.simulatedImage,
    required this.decodedVectorImages,
  });

  final ReceiptDocument document;
  final ReceiptCanvasRenderer renderer;
  final double intrinsicWidth;
  final double intrinsicHeight;
  final ui.Image? simulatedImage;
  final Map<int, ui.Image> decodedVectorImages;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _ReceiptRollPainter(
      document: document,
      renderer: renderer,
      intrinsicWidth: intrinsicWidth,
      intrinsicHeight: intrinsicHeight,
      simulatedImage: simulatedImage,
      decodedVectorImages: decodedVectorImages,
    ),
  );
}

class _ReceiptRollPainter extends CustomPainter {
  const _ReceiptRollPainter({
    required this.document,
    required this.renderer,
    required this.intrinsicWidth,
    required this.intrinsicHeight,
    required this.simulatedImage,
    required this.decodedVectorImages,
  });

  static const Color _warmThermalPaper = Color(0xFFFDFCF8);

  final ReceiptDocument document;
  final ReceiptCanvasRenderer renderer;
  final double intrinsicWidth;
  final double intrinsicHeight;
  final ui.Image? simulatedImage;
  final Map<int, ui.Image> decodedVectorImages;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final image = simulatedImage;
    if (image != null) {
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        bounds,
        Paint()..filterQuality = FilterQuality.none,
      );
      return;
    }

    canvas
      ..save()
      ..clipRect(bounds)
      ..drawRect(bounds, Paint()..color = _warmThermalPaper);
    final scaleX = size.width / intrinsicWidth;
    final scaleY = size.height / intrinsicHeight;
    canvas.scale(scaleX, scaleY);
    renderer.paintToCanvas(
      canvas,
      document,
      decodedImages: decodedVectorImages.isEmpty ? null : decodedVectorImages,
      paintPaperBackground: false,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ReceiptRollPainter oldDelegate) =>
      oldDelegate.document != document ||
      oldDelegate.simulatedImage != simulatedImage ||
      oldDelegate.decodedVectorImages != decodedVectorImages ||
      oldDelegate.intrinsicWidth != intrinsicWidth ||
      oldDelegate.intrinsicHeight != intrinsicHeight;
}

class _SerratedReceiptClipper extends CustomClipper<Path> {
  const _SerratedReceiptClipper();

  @override
  Path getClip(Size size) {
    const toothWidth = 10.0;
    const toothDepth = 5.0;
    final path = Path()..moveTo(0, toothDepth);

    final count = (size.width / toothWidth).ceil();
    final step = size.width / (count > 0 ? count : 1);

    for (var i = 0; i < count; i++) {
      final midX = (i + 0.5) * step;
      final endX = (i + 1) * step;
      path
        ..lineTo(midX, 0)
        ..lineTo(endX, toothDepth);
    }

    path.lineTo(size.width, size.height - toothDepth);

    for (var i = count - 1; i >= 0; i--) {
      final midX = (i + 0.5) * step;
      final startX = i * step;
      path
        ..lineTo(midX, size.height)
        ..lineTo(startX, size.height - toothDepth);
    }

    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant _SerratedReceiptClipper oldClipper) => false;
}
