import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../barcodes/barcode_1d_encoder.dart';
import '../barcodes/qr_code_encoder.dart';
import '../barcodes/qr_matrix.dart';
import '../core/western_digits_normalizer.dart';
import '../escpos/esc_pos_encoder.dart';
import '../escpos/esc_pos_print_options.dart';
import '../models/receipt_barcode_node.dart';
import '../models/receipt_bidi_row_node.dart';
import '../models/receipt_divider_node.dart';
import '../models/receipt_divider_style.dart';
import '../models/receipt_document.dart';
import '../models/receipt_image_node.dart';
import '../models/receipt_key_value_node.dart';
import '../models/receipt_qr_node.dart';
import '../models/receipt_spacer_node.dart';
import '../models/receipt_span.dart';
import '../models/receipt_style.dart';
import '../models/receipt_table_node.dart';
import '../models/receipt_text_align.dart';
import '../models/receipt_text_node.dart';
import 'monochrome_ditherer.dart';
import 'receipt_layout_metrics.dart';
import 'receipt_render_result.dart';
import 'rgba_bitmap.dart';

/// Multilingual `dart:ui` layout and tiled GPU rasterization engine for thermal
/// receipts and tax invoices.
///
/// Shapes all `Unicode` scripts (`English LTR`, `Arabic RTL`, mixed `BiDi`,
/// `CJK`, `Devanagari`, `Cyrillic`) natively via `dart:ui` HarfBuzz paragraphs
/// without legacy 8-bit printer codepages, deterministically disposes every
/// native [ui.Paragraph], [ui.Picture], and [ui.Image] handle, and rasterizes
/// ultra-tall receipts in bounded `2048 px` GPU tiles so mobile and WebGL
/// texture limits are never exceeded.
class ReceiptCanvasRenderer {
  /// Creates a stateless receipt canvas renderer.
  ///
  /// When [strictEncoding] is `false` (the default POS-safe behavior), invalid
  /// barcode or oversized QR payloads render a bordered fallback SKU box rather
  /// than aborting a paid customer receipt; set [strictEncoding] to `true` to
  /// propagate [FormatException] / [ArgumentError] to the caller.
  const ReceiptCanvasRenderer({this.strictEncoding = false});

  /// Whether malformed barcode or oversized QR node payloads rethrow exceptions
  /// instead of painting a diagnostic fallback box.
  final bool strictEncoding;

  static const ui.Color _paperWhite = ui.Color(0xFFFFFFFF);
  static const ui.Color _inkBlack = ui.Color(0xFF000000);
  static const int _maxGpuTileHeightPx = 2048;

  /// Measures the exact pixel dimensions and per-node vertical offsets of
  /// [document] without allocating a raster image buffer.
  ReceiptLayoutMetrics measure(ReceiptDocument document) =>
      _layoutAndOptionallyPaint(document, canvas: null, decodedImages: null);

  /// Paints [document] synchronously onto an existing [canvas] (such as a
  /// Flutter `CustomPainter` canvas) and returns its [ReceiptLayoutMetrics].
  ///
  /// When [paintPaperBackground] is `true` (default), fills the exact receipt
  /// bounds with opaque white before painting ink strokes.
  ReceiptLayoutMetrics paintToCanvas(
    ui.Canvas canvas,
    ReceiptDocument document, {
    Map<int, ui.Image>? decodedImages,
    bool paintPaperBackground = true,
  }) {
    if (!paintPaperBackground) {
      return _layoutAndOptionallyPaint(
        document,
        canvas: canvas,
        decodedImages: decodedImages,
      );
    }
    final recorder = ui.PictureRecorder();
    final recordingCanvas = ui.Canvas(recorder);
    final metrics = _layoutAndOptionallyPaint(
      document,
      canvas: recordingCanvas,
      decodedImages: decodedImages,
    );
    final picture = recorder.endRecording();
    try {
      canvas
        ..drawRect(
          ui.Rect.fromLTWH(
            0,
            0,
            metrics.widthPx.toDouble(),
            metrics.heightPx.toDouble(),
          ),
          ui.Paint()..color = _paperWhite,
        )
        ..drawPicture(picture);
      return metrics;
    } finally {
      picture.dispose();
    }
  }

  /// Renders [document] in a single layout pass into an anti-aliased 8-bit
  /// [RgbaBitmap] using bounded `2048 px` GPU tiles and returns it alongside
  /// [ReceiptLayoutMetrics].
  Future<({RgbaBitmap bitmap, ReceiptLayoutMetrics metrics})> renderRgba(
    ReceiptDocument document,
  ) async {
    final decodedImages = await _decodeEmbeddedImages(document);
    try {
      final recorder = ui.PictureRecorder();
      final recordingCanvas = ui.Canvas(recorder)
        ..drawColor(_paperWhite, ui.BlendMode.src);
      final metrics = _layoutAndOptionallyPaint(
        document,
        canvas: recordingCanvas,
        decodedImages: decodedImages,
      );
      final picture = recorder.endRecording();
      try {
        final rgbaBytes = await _rasterizePictureTiled(
          picture,
          widthPx: metrics.widthPx,
          heightPx: metrics.heightPx,
        );
        return (
          bitmap: RgbaBitmap(
            width: metrics.widthPx,
            height: metrics.heightPx,
            rgbaBytes: rgbaBytes,
          ),
          metrics: metrics,
        );
      } finally {
        picture.dispose();
      }
    } finally {
      for (final image in decodedImages.values) {
        image.dispose();
      }
    }
  }

  Future<Uint8List> _rasterizePictureTiled(
    ui.Picture picture, {
    required int widthPx,
    required int heightPx,
  }) async {
    if (heightPx <= _maxGpuTileHeightPx) {
      final image = await picture.toImage(widthPx, heightPx);
      try {
        final byteData = await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        if (byteData == null) {
          throw StateError('Failed to extract raw RGBA bytes from ui.Image.');
        }
        if (byteData.offsetInBytes == 0 &&
            byteData.lengthInBytes == byteData.buffer.lengthInBytes) {
          return byteData.buffer.asUint8List();
        }
        return Uint8List.fromList(
          byteData.buffer.asUint8List(
            byteData.offsetInBytes,
            byteData.lengthInBytes,
          ),
        );
      } finally {
        image.dispose();
      }
    }

    final rowByteStride = widthPx * 4;
    final fullRgba = Uint8List(rowByteStride * heightPx);
    for (var startY = 0; startY < heightPx; startY += _maxGpuTileHeightPx) {
      final remaining = heightPx - startY;
      final tileHeight = remaining < _maxGpuTileHeightPx
          ? remaining
          : _maxGpuTileHeightPx;

      final tileRecorder = ui.PictureRecorder();
      ui.Canvas(
          tileRecorder,
          ui.Rect.fromLTWH(0, 0, widthPx.toDouble(), tileHeight.toDouble()),
        )
        ..drawColor(_paperWhite, ui.BlendMode.src)
        ..translate(0, -startY.toDouble())
        ..drawPicture(picture);
      final tilePicture = tileRecorder.endRecording();
      try {
        final tileImage = await tilePicture.toImage(widthPx, tileHeight);
        try {
          final byteData = await tileImage.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          );
          if (byteData == null) {
            throw StateError('Failed to extract tile RGBA bytes at y=$startY.');
          }
          final slice = byteData.buffer.asUint8List(
            byteData.offsetInBytes,
            byteData.lengthInBytes,
          );
          fullRgba.setRange(
            startY * rowByteStride,
            (startY + tileHeight) * rowByteStride,
            slice,
          );
        } finally {
          tileImage.dispose();
        }
      } finally {
        tilePicture.dispose();
      }
    }
    return fullRgba;
  }

  /// Renders [document] end-to-end into an [RgbaBitmap], a 1-bit
  /// `MonochromeRaster`, and a chunked `ESC/POS` command stream configured by
  /// [options].
  Future<ReceiptRenderResult> render(
    ReceiptDocument document, {
    EscPosPrintOptions options = const EscPosPrintOptions(),
  }) async {
    final rendered = await renderRgba(document);
    final monochrome = MonochromeDitherer.dither(
      rendered.bitmap,
      mode: options.ditheringMode,
      thresholdLuminance: options.thresholdLuminance,
    );
    final escPos = EscPosEncoder.encodeRasterWithMetrics(
      monochrome,
      options: options,
    );
    return ReceiptRenderResult(
      layoutMetrics: rendered.metrics,
      rgbaBitmap: rendered.bitmap,
      monochromeRaster: monochrome,
      escPosBytes: escPos.bytes,
      bandCount: escPos.bandCount,
    );
  }

  Future<Map<int, ui.Image>> _decodeEmbeddedImages(
    ReceiptDocument document,
  ) async {
    final result = <int, ui.Image>{};
    try {
      for (var i = 0; i < document.nodes.length; i++) {
        final node = document.nodes[i];
        if (node is ReceiptImageNode) {
          final completer = Completer<ui.Image>();
          ui.decodeImageFromPixels(
            node.rgbaBytes,
            node.width,
            node.height,
            ui.PixelFormat.rgba8888,
            completer.complete,
          );
          result[i] = await completer.future;
        }
      }
      return result;
    } on Object {
      for (final image in result.values) {
        image.dispose();
      }
      rethrow;
    }
  }

  ReceiptLayoutMetrics _layoutAndOptionallyPaint(
    ReceiptDocument document, {
    required ui.Canvas? canvas,
    required Map<int, ui.Image>? decodedImages,
  }) {
    final paper = document.paper;
    final style = document.style;
    final totalWidth = paper.printableWidthPx;
    final marginX = paper.horizontalMarginPx.toDouble();
    final contentWidth = paper.contentWidthPx.toDouble();

    var cursorY = paper.verticalPaddingPx.toDouble();
    final nodeOffsets = <double>[];

    for (var index = 0; index < document.nodes.length; index++) {
      if (index > 0) {
        cursorY += style.itemSpacingPx;
      }
      cursorY = cursorY.ceilToDouble();
      nodeOffsets.add(cursorY);

      final node = document.nodes[index];
      if (node is ReceiptTextNode) {
        cursorY += _renderTextNode(
          node,
          style: style,
          leftX: marginX,
          topY: cursorY,
          maxWidth: contentWidth,
          canvas: canvas,
        );
      } else if (node is ReceiptBiDiRowNode) {
        cursorY += _renderBiDiRowNode(
          node,
          style: style,
          leftX: marginX,
          topY: cursorY,
          maxWidth: contentWidth,
          canvas: canvas,
        );
      } else if (node is ReceiptKeyValueNode) {
        cursorY += _renderKeyValueNode(
          node,
          style: style,
          leftX: marginX,
          topY: cursorY,
          maxWidth: contentWidth,
          canvas: canvas,
        );
      } else if (node is ReceiptTableNode) {
        cursorY += _renderTableNode(
          node,
          style: style,
          leftX: marginX,
          topY: cursorY,
          maxWidth: contentWidth,
          canvas: canvas,
        );
      } else if (node is ReceiptDividerNode) {
        cursorY += _renderDividerNode(
          node,
          leftX: marginX,
          topY: cursorY,
          maxWidth: contentWidth,
          canvas: canvas,
        );
      } else if (node is ReceiptSpacerNode) {
        cursorY += node.heightPx;
      } else if (node is ReceiptBarcodeNode) {
        cursorY += _renderBarcodeNode(
          node,
          style: style,
          leftX: marginX,
          topY: cursorY,
          maxWidth: contentWidth,
          canvas: canvas,
        );
      } else if (node is ReceiptQrNode) {
        cursorY += _renderQrNode(
          node,
          style: style,
          leftX: marginX,
          topY: cursorY,
          maxWidth: contentWidth,
          canvas: canvas,
        );
      } else if (node is ReceiptImageNode) {
        cursorY += _renderImageNode(
          node,
          decodedImage: decodedImages?[index],
          leftX: marginX,
          topY: cursorY,
          maxWidth: contentWidth,
          canvas: canvas,
        );
      }
    }

    final finalHeight = (cursorY + paper.verticalPaddingPx).ceil();
    return ReceiptLayoutMetrics(
      widthPx: totalWidth,
      heightPx: finalHeight > 16 ? finalHeight : 16,
      nodeTopOffsetsPx: List<double>.unmodifiable(nodeOffsets),
    );
  }

  double _renderTextNode(
    ReceiptTextNode node, {
    required ReceiptStyle style,
    required double leftX,
    required double topY,
    required double maxWidth,
    required ui.Canvas? canvas,
  }) {
    final safeVerticalPad = node.verticalPaddingPx.isFinite
        ? node.verticalPaddingPx.clamp(0.0, 256.0)
        : 2.0;
    final horizontalPad = node.inverted ? 10.0 : 0.0;
    final verticalPad = node.inverted
        ? (safeVerticalPad < 6.0 ? 6.0 : safeVerticalPad)
        : safeVerticalPad;
    final innerWidth = (maxWidth - (horizontalPad * 2)).clamp(16.0, maxWidth);
    final dir = _resolveDirection(
      node.text,
      node.direction,
      style.defaultDirection,
    );
    final paragraph = _buildParagraph(
      text: node.text,
      style: style,
      direction: dir,
      align: node.align,
      maxWidth: innerWidth,
      fontSizeDelta: node.fontSizeDelta,
      bold: node.bold,
      underline: node.underline,
      color: node.inverted ? _paperWhite : _inkBlack,
      maxLines: node.maxLines,
    );
    try {
      final totalHeight = (paragraph.height + (verticalPad * 2)).ceilToDouble();
      if (canvas != null) {
        if (node.inverted) {
          canvas.drawRRect(
            ui.RRect.fromRectAndRadius(
              ui.Rect.fromLTWH(leftX, topY, maxWidth, totalHeight),
              const ui.Radius.circular(4),
            ),
            ui.Paint()..color = _inkBlack,
          );
        }
        canvas.drawParagraph(
          paragraph,
          ui.Offset(leftX + horizontalPad, topY + verticalPad),
        );
      }
      return totalHeight;
    } finally {
      paragraph.dispose();
    }
  }

  double _renderBiDiRowNode(
    ReceiptBiDiRowNode node, {
    required ReceiptStyle style,
    required double leftX,
    required double topY,
    required double maxWidth,
    required ui.Canvas? canvas,
  }) {
    final safePad = node.verticalPaddingPx.isFinite
        ? node.verticalPaddingPx.clamp(0.0, 256.0)
        : 2.0;
    final columns = <ReceiptSpan>[node.left, ?node.center, node.right];
    final gap = style.columnGapPx;
    final totalGap = gap * (columns.length - 1);
    final usableWidth = (maxWidth - totalGap).clamp(24.0, maxWidth);
    final totalFlex = columns.fold<int>(0, (sum, col) => sum + col.flex);

    final paragraphs = <ui.Paragraph>[];
    final colWidths = <double>[];
    var maxColHeight = 0.0;

    try {
      for (var i = 0; i < columns.length; i++) {
        final col = columns[i];
        final colWidth = ((usableWidth * col.flex) / totalFlex).floorToDouble();
        final fallbackDir = i == columns.length - 1
            ? ui.TextDirection.rtl
            : ui.TextDirection.ltr;
        final dir = _resolveDirection(col.text, col.direction, fallbackDir);
        final paragraph = _buildParagraph(
          text: col.text,
          style: style,
          direction: dir,
          align: col.align,
          maxWidth: colWidth > 8.0 ? colWidth : 8.0,
          fontSizeDelta: col.fontSizeDelta,
          bold: col.bold,
          underline: col.underline,
          color: _inkBlack,
        );
        paragraphs.add(paragraph);
        colWidths.add(colWidth);
        if (paragraph.height > maxColHeight) {
          maxColHeight = paragraph.height;
        }
      }

      final totalHeight = (maxColHeight + (safePad * 2)).ceilToDouble();
      if (canvas != null) {
        var cursorX = leftX;
        for (var i = 0; i < paragraphs.length; i++) {
          canvas.drawParagraph(
            paragraphs[i],
            ui.Offset(cursorX, topY + safePad),
          );
          cursorX += colWidths[i] + gap;
        }
      }
      return totalHeight;
    } finally {
      for (final p in paragraphs) {
        p.dispose();
      }
    }
  }

  double _renderKeyValueNode(
    ReceiptKeyValueNode node, {
    required ReceiptStyle style,
    required double leftX,
    required double topY,
    required double maxWidth,
    required ui.Canvas? canvas,
  }) {
    final safeVerticalPad = node.verticalPaddingPx.isFinite
        ? node.verticalPaddingPx.clamp(0.0, 256.0)
        : 2.0;
    final horizontalPad = node.inverted ? 10.0 : 0.0;
    final verticalPad = node.inverted
        ? (safeVerticalPad < 6.0 ? 6.0 : safeVerticalPad)
        : safeVerticalPad;
    final innerWidth = (maxWidth - (horizontalPad * 2)).clamp(24.0, maxWidth);
    final gap = style.columnGapPx;
    final usable = (innerWidth - gap).clamp(16.0, innerWidth);
    final totalFlex = node.labelFlex + node.valueFlex;
    final labelWidth = ((usable * node.labelFlex) / totalFlex).floorToDouble();
    final valueWidth = (usable - labelWidth).floorToDouble();

    final rowDir =
        node.direction ??
        _resolveDirection(node.label, null, style.defaultDirection);
    final textColor = node.inverted ? _paperWhite : _inkBlack;

    final labelParagraph = _buildParagraph(
      text: node.label,
      style: style,
      direction: rowDir,
      align: ReceiptTextAlign.start,
      maxWidth: labelWidth,
      fontSizeDelta: node.fontSizeDelta,
      bold: node.bold,
      underline: false,
      color: textColor,
    );
    ui.Paragraph? valueParagraph;
    try {
      final valueDir = _resolveDirection(
        node.value,
        null,
        ui.TextDirection.ltr,
      );
      valueParagraph = _buildParagraph(
        text: node.value,
        style: style,
        direction: valueDir,
        align: rowDir == ui.TextDirection.rtl
            ? (valueDir == ui.TextDirection.ltr
                  ? ReceiptTextAlign.start
                  : ReceiptTextAlign.end)
            : (valueDir == ui.TextDirection.ltr
                  ? ReceiptTextAlign.end
                  : ReceiptTextAlign.start),
        maxWidth: valueWidth,
        fontSizeDelta: node.fontSizeDelta,
        bold: node.bold,
        underline: false,
        color: textColor,
      );

      final contentHeight = labelParagraph.height > valueParagraph.height
          ? labelParagraph.height
          : valueParagraph.height;
      final totalHeight = (contentHeight + (verticalPad * 2)).ceilToDouble();

      if (canvas != null) {
        if (node.inverted) {
          canvas.drawRRect(
            ui.RRect.fromRectAndRadius(
              ui.Rect.fromLTWH(leftX, topY, maxWidth, totalHeight),
              const ui.Radius.circular(4),
            ),
            ui.Paint()..color = _inkBlack,
          );
        }

        final double labelX;
        final double valueX;
        if (rowDir == ui.TextDirection.rtl) {
          valueX = leftX + horizontalPad;
          labelX = valueX + valueWidth + gap;
        } else {
          labelX = leftX + horizontalPad;
          valueX = labelX + labelWidth + gap;
        }

        canvas
          ..drawParagraph(labelParagraph, ui.Offset(labelX, topY + verticalPad))
          ..drawParagraph(
            valueParagraph,
            ui.Offset(valueX, topY + verticalPad),
          );

        if (node.dottedLeader && !node.inverted) {
          final dotY = (topY + verticalPad + (contentHeight * 0.78))
              .floorToDouble();
          final dotPaint = ui.Paint()..color = _inkBlack;
          final startDot = rowDir == ui.TextDirection.rtl
              ? (valueX + valueParagraph.longestLine + 6)
              : (labelX + labelParagraph.longestLine + 6);
          final endDot = rowDir == ui.TextDirection.rtl
              ? (labelX + labelWidth - labelParagraph.longestLine - 6)
              : (valueX + valueWidth - valueParagraph.longestLine - 6);
          for (var x = startDot.ceilToDouble(); x < endDot; x += 6) {
            canvas.drawRect(ui.Rect.fromLTWH(x, dotY, 2, 2), dotPaint);
          }
        }
      }
      return totalHeight;
    } finally {
      labelParagraph.dispose();
      valueParagraph?.dispose();
    }
  }

  double _renderTableNode(
    ReceiptTableNode node, {
    required ReceiptStyle style,
    required double leftX,
    required double topY,
    required double maxWidth,
    required ui.Canvas? canvas,
  }) {
    if (node.rows.isEmpty) return 0.0;
    final tableDir = node.direction ?? style.defaultDirection;
    final innerPad = node.showOuterBorder ? 6.0 : 0.0;
    final rowAvailWidth = (maxWidth - (innerPad * 2)).clamp(24.0, maxWidth);
    var localY = 0.0;

    for (final row in node.rows) {
      if (row.cells.isEmpty) continue;
      final safeRowPad = row.verticalPaddingPx.isFinite
          ? row.verticalPaddingPx.clamp(0.0, 256.0)
          : 4.0;
      final colCount = row.cells.length;
      final flexes = List<int>.generate(colCount, (i) {
        final override = node.columnFlexes;
        if (override != null && i < override.length && override[i] > 0) {
          return override[i];
        }
        return row.cells[i].flex;
      });
      final totalFlex = flexes.fold<int>(0, (sum, f) => sum + f);
      final gap = style.columnGapPx;
      final usable = (rowAvailWidth - (gap * (colCount - 1))).clamp(
        16.0,
        rowAvailWidth,
      );

      final paragraphs = <ui.Paragraph>[];
      final widths = <double>[];
      var maxCellHeight = 0.0;

      try {
        for (var c = 0; c < colCount; c++) {
          final cell = row.cells[c];
          final cellWidth = ((usable * flexes[c]) / totalFlex).floorToDouble();
          final cellDir = _resolveDirection(
            cell.text,
            cell.direction,
            tableDir,
          );
          final p = _buildParagraph(
            text: cell.text,
            style: style,
            direction: cellDir,
            align: cell.align,
            maxWidth: cellWidth > 8.0 ? cellWidth : 8.0,
            fontSizeDelta: cell.fontSizeDelta,
            bold: row.isHeader || cell.bold,
            underline: cell.underline,
            color: row.inverted ? _paperWhite : _inkBlack,
          );
          paragraphs.add(p);
          widths.add(cellWidth);
          if (p.height > maxCellHeight) {
            maxCellHeight = p.height;
          }
        }

        final rowHeight = (maxCellHeight + (safeRowPad * 2)).ceilToDouble();

        if (canvas != null) {
          final rowTop = topY + localY;
          if (row.inverted) {
            canvas.drawRect(
              ui.Rect.fromLTWH(leftX, rowTop, maxWidth, rowHeight),
              ui.Paint()..color = _inkBlack,
            );
          }

          if (tableDir == ui.TextDirection.rtl) {
            var cursorRight = leftX + maxWidth - innerPad;
            for (var c = 0; c < colCount; c++) {
              final cellLeft = cursorRight - widths[c];
              canvas.drawParagraph(
                paragraphs[c],
                ui.Offset(cellLeft, rowTop + safeRowPad),
              );
              cursorRight = cellLeft - gap;
            }
          } else {
            var cursorLeft = leftX + innerPad;
            for (var c = 0; c < colCount; c++) {
              canvas.drawParagraph(
                paragraphs[c],
                ui.Offset(cursorLeft, rowTop + safeRowPad),
              );
              cursorLeft += widths[c] + gap;
            }
          }

          if (row.showBottomBorder && !row.inverted) {
            canvas.drawRect(
              ui.Rect.fromLTWH(leftX, rowTop + rowHeight - 1, maxWidth, 1),
              ui.Paint()..color = _inkBlack,
            );
          }
        }

        localY += rowHeight;
      } finally {
        for (final p in paragraphs) {
          p.dispose();
        }
      }
    }

    if (canvas != null && node.showOuterBorder && localY > 0) {
      canvas.drawRect(
        ui.Rect.fromLTWH(leftX + 0.5, topY + 0.5, maxWidth - 1, localY - 1),
        ui.Paint()
          ..color = _inkBlack
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }
    return localY;
  }

  double _renderDividerNode(
    ReceiptDividerNode node, {
    required double leftX,
    required double topY,
    required double maxWidth,
    required ui.Canvas? canvas,
  }) {
    final safeThickness = node.thicknessPx.isFinite
        ? node.thicknessPx.clamp(1.0, 32.0)
        : 2.0;
    final safeMargin = node.verticalMarginPx.isFinite
        ? node.verticalMarginPx.clamp(0.0, 256.0)
        : 6.0;
    final thickness = safeThickness.ceilToDouble();
    final contentH = node.style == ReceiptDividerStyle.doubleLine
        ? (thickness * 2) + 3.0
        : thickness;
    final totalHeight = contentH + (safeMargin * 2);

    if (canvas != null) {
      final paint = ui.Paint()..color = _inkBlack;
      final lineY = (topY + safeMargin).floorToDouble();
      switch (node.style) {
        case ReceiptDividerStyle.solid:
          canvas.drawRect(
            ui.Rect.fromLTWH(leftX, lineY, maxWidth, thickness),
            paint,
          );
        case ReceiptDividerStyle.doubleLine:
          canvas
            ..drawRect(
              ui.Rect.fromLTWH(leftX, lineY, maxWidth, thickness),
              paint,
            )
            ..drawRect(
              ui.Rect.fromLTWH(
                leftX,
                lineY + thickness + 3.0,
                maxWidth,
                thickness,
              ),
              paint,
            );
        case ReceiptDividerStyle.dashed:
          const dashLen = 10.0;
          const gapLen = 6.0;
          for (var x = leftX; x < leftX + maxWidth; x += dashLen + gapLen) {
            final w = (x + dashLen <= leftX + maxWidth)
                ? dashLen
                : (leftX + maxWidth - x);
            canvas.drawRect(ui.Rect.fromLTWH(x, lineY, w, thickness), paint);
          }
        case ReceiptDividerStyle.dotted:
          final dotSize = thickness < 2.0 ? 2.0 : thickness;
          for (var x = leftX; x < leftX + maxWidth; x += dotSize * 3) {
            canvas.drawRect(
              ui.Rect.fromLTWH(x, lineY, dotSize, dotSize),
              paint,
            );
          }
      }
    }
    return totalHeight;
  }

  double _renderBarcodeNode(
    ReceiptBarcodeNode node, {
    required ReceiptStyle style,
    required double leftX,
    required double topY,
    required double maxWidth,
    required ui.Canvas? canvas,
  }) {
    final List<bool> modules;
    try {
      modules = Barcode1dEncoder.encode(node.data, node.symbology);
    } on FormatException {
      if (strictEncoding) rethrow;
      return _renderFallbackDiagnosticBox(
        label: '${node.symbology.name.toUpperCase()}: ${node.data}',
        style: style,
        leftX: leftX,
        topY: topY,
        maxWidth: maxWidth,
        canvas: canvas,
      );
    }

    final barHeight = node.heightPx.clamp(16, 512);
    final maxFitModule = (maxWidth ~/ modules.length).clamp(1, 8);
    final moduleWidth = node.moduleWidthPx <= maxFitModule
        ? node.moduleWidthPx
        : maxFitModule;
    final symbolWidth = (modules.length * moduleWidth).toDouble();
    final startX = _alignedBlockX(
      leftX: leftX,
      maxWidth: maxWidth,
      blockWidth: symbolWidth,
      align: node.align,
    );

    var totalHeight = barHeight.toDouble();
    ui.Paragraph? captionParagraph;
    try {
      if (node.showText) {
        captionParagraph = _buildParagraph(
          text: node.data,
          style: style,
          direction: ui.TextDirection.ltr,
          align: ReceiptTextAlign.center,
          maxWidth: maxWidth,
          fontSizeDelta: -3.0,
          bold: false,
          underline: false,
          color: _inkBlack,
          maxLines: 1,
        );
        totalHeight += 4.0 + captionParagraph.height.ceilToDouble();
      }

      if (canvas != null) {
        final paint = ui.Paint()..color = _inkBlack;
        var runStart = -1;
        for (var i = 0; i <= modules.length; i++) {
          final isDark = i < modules.length && modules[i];
          if (isDark && runStart == -1) {
            runStart = i;
          } else if (!isDark && runStart != -1) {
            final barX = startX + (runStart * moduleWidth);
            final barW = ((i - runStart) * moduleWidth).toDouble();
            canvas.drawRect(
              ui.Rect.fromLTWH(barX, topY, barW, barHeight.toDouble()),
              paint,
            );
            runStart = -1;
          }
        }
        if (captionParagraph != null) {
          canvas.drawParagraph(
            captionParagraph,
            ui.Offset(leftX, topY + barHeight + 4.0),
          );
        }
      }
      return totalHeight;
    } finally {
      captionParagraph?.dispose();
    }
  }

  double _renderQrNode(
    ReceiptQrNode node, {
    required ReceiptStyle style,
    required double leftX,
    required double topY,
    required double maxWidth,
    required ui.Canvas? canvas,
  }) {
    final QrMatrix matrix;
    try {
      matrix = QrCodeEncoder.encode(
        node.data,
        errorCorrection: node.errorCorrection,
      );
    } on ArgumentError {
      if (strictEncoding) rethrow;
      return _renderFallbackDiagnosticBox(
        label: 'QR PAYLOAD OVERFLOW (${node.data.length} chars)',
        style: style,
        leftX: leftX,
        topY: topY,
        maxWidth: maxWidth,
        canvas: canvas,
      );
    }

    final safeQuiet = node.quietZoneModules.clamp(0, 16);
    final totalModules = matrix.size + (safeQuiet * 2);
    final maxFitModule = (maxWidth ~/ totalModules).clamp(1, 16);
    final modulePx = node.moduleSizePx.clamp(2, 32) <= maxFitModule
        ? node.moduleSizePx.clamp(2, 32)
        : maxFitModule;
    final qrBoxPx = (totalModules * modulePx).toDouble();
    final boxX = _alignedBlockX(
      leftX: leftX,
      maxWidth: maxWidth,
      blockWidth: qrBoxPx,
      align: node.align,
    );

    var totalHeight = qrBoxPx;
    ui.Paragraph? captionParagraph;
    try {
      if (node.caption != null && node.caption!.trim().isNotEmpty) {
        final dir = _resolveDirection(
          node.caption!,
          null,
          style.defaultDirection,
        );
        captionParagraph = _buildParagraph(
          text: node.caption!,
          style: style,
          direction: dir,
          align: ReceiptTextAlign.center,
          maxWidth: maxWidth,
          fontSizeDelta: -3.0,
          bold: false,
          underline: false,
          color: _inkBlack,
        );
        totalHeight += 4.0 + captionParagraph.height.ceilToDouble();
      }

      if (canvas != null) {
        final paint = ui.Paint()..color = _inkBlack;
        final quietPx = (safeQuiet * modulePx).toDouble();
        final modSizeDouble = modulePx.toDouble();

        for (var row = 0; row < matrix.size; row++) {
          final y = topY + quietPx + (row * modulePx);
          var runStart = -1;
          for (var col = 0; col <= matrix.size; col++) {
            final dark = col < matrix.size && matrix.isDark(row, col);
            if (dark && runStart == -1) {
              runStart = col;
            } else if (!dark && runStart != -1) {
              final x = boxX + quietPx + (runStart * modulePx);
              final w = ((col - runStart) * modulePx).toDouble();
              canvas.drawRect(ui.Rect.fromLTWH(x, y, w, modSizeDouble), paint);
              runStart = -1;
            }
          }
        }

        if (captionParagraph != null) {
          canvas.drawParagraph(
            captionParagraph,
            ui.Offset(leftX, topY + qrBoxPx + 4.0),
          );
        }
      }
      return totalHeight;
    } finally {
      captionParagraph?.dispose();
    }
  }

  double _renderFallbackDiagnosticBox({
    required String label,
    required ReceiptStyle style,
    required double leftX,
    required double topY,
    required double maxWidth,
    required ui.Canvas? canvas,
  }) {
    final p = _buildParagraph(
      text: label,
      style: style,
      direction: ui.TextDirection.ltr,
      align: ReceiptTextAlign.center,
      maxWidth: (maxWidth - 16).clamp(16.0, maxWidth),
      fontSizeDelta: -3.0,
      bold: true,
      underline: false,
      color: _inkBlack,
      maxLines: 2,
    );
    try {
      final boxH = (p.height + 16.0).ceilToDouble();
      if (canvas != null) {
        canvas
          ..drawRect(
            ui.Rect.fromLTWH(leftX + 0.5, topY + 0.5, maxWidth - 1, boxH - 1),
            ui.Paint()
              ..color = _inkBlack
              ..style = ui.PaintingStyle.stroke
              ..strokeWidth = 1.0,
          )
          ..drawParagraph(p, ui.Offset(leftX + 8.0, topY + 8.0));
      }
      return boxH;
    } finally {
      p.dispose();
    }
  }

  double _renderImageNode(
    ReceiptImageNode node, {
    required ui.Image? decodedImage,
    required double leftX,
    required double topY,
    required double maxWidth,
    required ui.Canvas? canvas,
  }) {
    final requestedWidth = (node.targetWidthPx ?? node.width).toDouble();
    final dstWidth = requestedWidth <= maxWidth ? requestedWidth : maxWidth;
    final scale = dstWidth / node.width;
    final dstHeight = (node.height * scale).ceilToDouble();
    final dstX = _alignedBlockX(
      leftX: leftX,
      maxWidth: maxWidth,
      blockWidth: dstWidth,
      align: node.align,
    );

    if (canvas != null) {
      if (decodedImage != null) {
        canvas.drawImageRect(
          decodedImage,
          ui.Rect.fromLTWH(0, 0, node.width.toDouble(), node.height.toDouble()),
          ui.Rect.fromLTWH(dstX, topY, dstWidth, dstHeight),
          ui.Paint()..filterQuality = ui.FilterQuality.medium,
        );
      } else {
        _paintRgbaBufferSynchronously(
          canvas: canvas,
          node: node,
          dstX: dstX,
          dstY: topY,
          dstWidth: dstWidth.round(),
          dstHeight: dstHeight.round(),
        );
      }
    }
    return dstHeight;
  }

  void _paintRgbaBufferSynchronously({
    required ui.Canvas canvas,
    required ReceiptImageNode node,
    required double dstX,
    required double dstY,
    required int dstWidth,
    required int dstHeight,
  }) {
    if (dstWidth <= 0 || dstHeight <= 0) return;
    final paint = ui.Paint();
    for (var y = 0; y < dstHeight; y++) {
      final srcY = ((y * node.height) ~/ dstHeight).clamp(0, node.height - 1);
      var runStart = 0;
      var currentArgb = -1;
      for (var x = 0; x <= dstWidth; x++) {
        var argb = -2;
        if (x < dstWidth) {
          final srcX = ((x * node.width) ~/ dstWidth).clamp(0, node.width - 1);
          final idx = ((srcY * node.width) + srcX) * 4;
          final r = node.rgbaBytes[idx];
          final g = node.rgbaBytes[idx + 1];
          final b = node.rgbaBytes[idx + 2];
          final a = node.rgbaBytes[idx + 3];
          argb = (a << 24) | (r << 16) | (g << 8) | b;
        }
        if (x == 0) {
          currentArgb = argb;
          runStart = 0;
        } else if (argb != currentArgb) {
          final alpha = (currentArgb >> 24) & 0xFF;
          if (alpha > 0 && currentArgb != 0xFFFFFFFF) {
            paint.color = ui.Color(currentArgb);
            canvas.drawRect(
              ui.Rect.fromLTWH(
                dstX + runStart,
                dstY + y,
                (x - runStart).toDouble(),
                1.0,
              ),
              paint,
            );
          }
          currentArgb = argb;
          runStart = x;
        }
      }
    }
  }

  double _alignedBlockX({
    required double leftX,
    required double maxWidth,
    required double blockWidth,
    required ReceiptTextAlign align,
  }) {
    final offset = switch (align) {
      ReceiptTextAlign.start => 0.0,
      ReceiptTextAlign.center => (maxWidth - blockWidth) / 2.0,
      ReceiptTextAlign.end => maxWidth - blockWidth,
    };
    return (leftX + (offset > 0 ? offset : 0)).floorToDouble();
  }

  ui.Paragraph _buildParagraph({
    required String text,
    required ReceiptStyle style,
    required ui.TextDirection direction,
    required ReceiptTextAlign align,
    required double maxWidth,
    required double fontSizeDelta,
    required bool bold,
    required bool underline,
    required ui.Color color,
    int? maxLines,
  }) {
    final normalizedText = style.normalizeWesternDigits
        ? WesternDigitsNormalizer.normalize(text)
        : text;
    final safeDelta = fontSizeDelta.isFinite ? fontSizeDelta : 0.0;
    final effectiveSize = (style.baseFontSize + safeDelta).clamp(9.0, 96.0);
    final uiAlign = switch (align) {
      ReceiptTextAlign.start => ui.TextAlign.start,
      ReceiptTextAlign.center => ui.TextAlign.center,
      ReceiptTextAlign.end => ui.TextAlign.end,
    };

    final safeMaxLines = maxLines != null && maxLines > 0 ? maxLines : null;
    final builder =
        ui.ParagraphBuilder(
            ui.ParagraphStyle(
              textAlign: uiAlign,
              textDirection: direction,
              fontFamily: style.fontFamily,
              fontSize: effectiveSize,
              height: style.lineHeight,
              fontWeight: bold ? ui.FontWeight.w700 : ui.FontWeight.w400,
              maxLines: safeMaxLines,
              ellipsis: safeMaxLines != null ? '…' : null,
            ),
          )
          ..pushStyle(
            ui.TextStyle(
              color: color,
              fontFamily: style.fontFamily,
              fontFamilyFallback: style.fontFamilyFallback,
              fontSize: effectiveSize,
              height: style.lineHeight,
              fontWeight: bold ? ui.FontWeight.w700 : ui.FontWeight.w400,
              decoration: underline
                  ? ui.TextDecoration.underline
                  : ui.TextDecoration.none,
            ),
          )
          ..addText(normalizedText);

    final paragraph = builder.build()
      ..layout(ui.ParagraphConstraints(width: maxWidth));
    return paragraph;
  }

  static ui.TextDirection _resolveDirection(
    String text,
    ui.TextDirection? explicit,
    ui.TextDirection fallback,
  ) {
    if (explicit != null) return explicit;
    for (final rune in text.runes) {
      if (_isRtlRune(rune)) return ui.TextDirection.rtl;
      if (_isLtrRune(rune)) return ui.TextDirection.ltr;
    }
    return fallback;
  }

  static bool _isRtlRune(int rune) =>
      (rune >= 0x0590 && rune <= 0x08FF) ||
      (rune >= 0xFB1D && rune <= 0xFDFF) ||
      (rune >= 0xFE70 && rune <= 0xFEFF);

  static bool _isLtrRune(int rune) =>
      (rune >= 0x0041 && rune <= 0x005A) ||
      (rune >= 0x0061 && rune <= 0x007A) ||
      (rune >= 0x00C0 && rune <= 0x02AF) ||
      (rune >= 0x0370 && rune <= 0x052F) ||
      (rune >= 0x0900 && rune <= 0x1FFF) ||
      (rune >= 0x3040 && rune <= 0xD7AF);
}
