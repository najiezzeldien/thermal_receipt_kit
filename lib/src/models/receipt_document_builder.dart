import 'dart:typed_data';
import 'dart:ui' show TextDirection;

import '../core/receipt_tlv_codec.dart';
import 'paper_roll_spec.dart';
import 'receipt_barcode_node.dart';
import 'receipt_barcode_symbology.dart';
import 'receipt_bidi_row_node.dart';
import 'receipt_divider_node.dart';
import 'receipt_divider_style.dart';
import 'receipt_document.dart';
import 'receipt_image_node.dart';
import 'receipt_key_value_node.dart';
import 'receipt_node.dart';
import 'receipt_qr_error_correction.dart';
import 'receipt_qr_node.dart';
import 'receipt_spacer_node.dart';
import 'receipt_style.dart';
import 'receipt_table_node.dart';
import 'receipt_table_row.dart';
import 'receipt_text_align.dart';
import 'receipt_text_node.dart';

/// Fluent builder for composing multilingual POS receipts and tax invoices.
class ReceiptDocumentBuilder {
  /// Creates a fluent receipt builder targeting [paper] and [style].
  ReceiptDocumentBuilder({
    this.paper = PaperRollSpec.mm80,
    this.style = const ReceiptStyle(),
  });

  /// Target paper roll specification.
  final PaperRollSpec paper;

  /// Base typography and spacing style.
  final ReceiptStyle style;

  final List<ReceiptNode> _nodes = <ReceiptNode>[];

  /// Appends an arbitrary [node] to the receipt.
  void addNode(ReceiptNode node) {
    _nodes.add(node);
  }

  /// Appends a paragraph text node.
  void text(
    String text, {
    TextDirection? direction,
    ReceiptTextAlign align = ReceiptTextAlign.start,
    double fontSizeDelta = 0.0,
    bool bold = false,
    bool underline = false,
    bool inverted = false,
    int? maxLines,
  }) {
    _nodes.add(
      ReceiptTextNode(
        text,
        direction: direction,
        align: align,
        fontSizeDelta: fontSizeDelta,
        bold: bold,
        underline: underline,
        inverted: inverted,
        maxLines: maxLines,
      ),
    );
  }

  /// Appends a centered bold store or section heading.
  void heading(String title, {double fontSizeDelta = 6.0}) {
    _nodes.add(
      ReceiptTextNode(
        title,
        align: ReceiptTextAlign.center,
        fontSizeDelta: fontSizeDelta,
        bold: true,
        verticalPaddingPx: 4.0,
      ),
    );
  }

  /// Appends a centered white-on-black inverted header badge (for example
  /// `'TAX INVOICE | فاتورة ضريبية'`).
  void badge(String label, {double fontSizeDelta = 2.0}) {
    _nodes.add(
      ReceiptTextNode(
        label,
        align: ReceiptTextAlign.center,
        fontSizeDelta: fontSizeDelta,
        bold: true,
        inverted: true,
        verticalPaddingPx: 6.0,
      ),
    );
  }

  /// Appends a dual-language (`LTR` left, optional centered middle, `RTL` right)
  /// bidirectional row on a single horizontal band.
  void bidiRow({
    required String leftText,
    required String rightText,
    String? centerText,
    int leftFlex = 4,
    int centerFlex = 2,
    int rightFlex = 4,
    double fontSizeDelta = 0.0,
    bool bold = false,
  }) {
    _nodes.add(
      ReceiptBiDiRowNode.simple(
        leftText: leftText,
        centerText: centerText,
        rightText: rightText,
        leftFlex: leftFlex,
        centerFlex: centerFlex,
        rightFlex: rightFlex,
        fontSizeDelta: fontSizeDelta,
        bold: bold,
      ),
    );
  }

  /// Appends a label-and-value summary line (Subtotal, VAT, Grand Total).
  void keyValue({
    required String label,
    required String value,
    TextDirection? direction,
    int labelFlex = 6,
    int valueFlex = 4,
    double fontSizeDelta = 0.0,
    bool bold = false,
    bool inverted = false,
    bool dottedLeader = false,
  }) {
    _nodes.add(
      ReceiptKeyValueNode(
        label: label,
        value: value,
        direction: direction,
        labelFlex: labelFlex,
        valueFlex: valueFlex,
        fontSizeDelta: fontSizeDelta,
        bold: bold,
        inverted: inverted,
        dottedLeader: dottedLeader,
      ),
    );
  }

  /// Appends a multi-column wrapped table.
  void table({
    required List<ReceiptTableRow> rows,
    List<int>? columnFlexes,
    TextDirection? direction,
    bool showOuterBorder = false,
  }) {
    _nodes.add(
      ReceiptTableNode(
        rows: rows,
        columnFlexes: columnFlexes,
        direction: direction,
        showOuterBorder: showOuterBorder,
      ),
    );
  }

  /// Appends a horizontal rule divider.
  void divider({
    ReceiptDividerStyle style = ReceiptDividerStyle.solid,
    double thicknessPx = 2.0,
    double verticalMarginPx = 6.0,
  }) {
    _nodes.add(
      ReceiptDividerNode(
        style: style,
        thicknessPx: thicknessPx,
        verticalMarginPx: verticalMarginPx,
      ),
    );
  }

  /// Appends an explicit vertical whitespace gap of [heightPx] pixels.
  void spacer([double heightPx = 8.0]) {
    _nodes.add(ReceiptSpacerNode(heightPx));
  }

  /// Appends a pixel-snapped 1D linear barcode.
  void barcode(
    String data, {
    ReceiptBarcodeSymbology symbology = ReceiptBarcodeSymbology.code128,
    int heightPx = 64,
    int moduleWidthPx = 2,
    bool showText = true,
    ReceiptTextAlign align = ReceiptTextAlign.center,
  }) {
    _nodes.add(
      ReceiptBarcodeNode(
        data: data,
        symbology: symbology,
        heightPx: heightPx,
        moduleWidthPx: moduleWidthPx,
        showText: showText,
        align: align,
      ),
    );
  }

  /// Appends a pixel-snapped ISO/IEC 18004 2D QR code.
  void qr(
    String data, {
    ReceiptQrErrorCorrection errorCorrection = ReceiptQrErrorCorrection.medium,
    int moduleSizePx = 5,
    int quietZoneModules = 2,
    ReceiptTextAlign align = ReceiptTextAlign.center,
    String? caption,
  }) {
    _nodes.add(
      ReceiptQrNode(
        data: data,
        errorCorrection: errorCorrection,
        moduleSizePx: moduleSizePx,
        quietZoneModules: quietZoneModules,
        align: align,
        caption: caption,
      ),
    );
  }

  /// Encodes standard UTF-8 TLV tags `1..5` (and optional `6..9`) into Base64
  /// and appends a pixel-snapped e-invoice QR code node.
  void tlvInvoiceQr({
    required String sellerName,
    required String taxNumber,
    required String timestampIsoUtc,
    required String totalWithTax,
    required String taxAmount,
    String? xmlHashBase64,
    Uint8List? ecdsaSignatureBytes,
    Uint8List? publicKeyBytes,
    Uint8List? certificateSignatureBytes,
    ReceiptQrErrorCorrection errorCorrection = ReceiptQrErrorCorrection.medium,
    int moduleSizePx = 5,
    String? caption,
  }) {
    final tlvBase64 = ReceiptTlvCodec.encodeInvoiceQr(
      sellerName: sellerName,
      taxNumber: taxNumber,
      timestampIsoUtc: timestampIsoUtc,
      totalWithTax: totalWithTax,
      taxAmount: taxAmount,
      xmlHashBase64: xmlHashBase64,
      ecdsaSignatureBytes: ecdsaSignatureBytes,
      publicKeyBytes: publicKeyBytes,
      certificateSignatureBytes: certificateSignatureBytes,
    );
    qr(
      tlvBase64,
      errorCorrection: errorCorrection,
      moduleSizePx: moduleSizePx,
      caption: caption,
    );
  }

  /// Appends an RGBA logo or graphic node.
  void image({
    required int width,
    required int height,
    required Uint8List rgbaBytes,
    int? targetWidthPx,
    ReceiptTextAlign align = ReceiptTextAlign.center,
  }) {
    _nodes.add(
      ReceiptImageNode(
        width: width,
        height: height,
        rgbaBytes: rgbaBytes,
        targetWidthPx: targetWidthPx,
        align: align,
      ),
    );
  }

  /// Builds an immutable [ReceiptDocument] snapshot.
  ReceiptDocument build() => ReceiptDocument(
    paper: paper,
    style: style,
    nodes: List<ReceiptNode>.unmodifiable(_nodes),
  );
}
