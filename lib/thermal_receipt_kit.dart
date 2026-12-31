/// Codepage-free multilingual (`LTR`, `RTL`, Dual-Language `BiDi`, and full
/// `Unicode`) thermal POS receipt & tax invoice `dart:ui` canvas renderer,
/// 1-bit monochrome halftoning engine, pure-Dart barcode/QR/TLV encoder, and
/// chunked `ESC/POS` raster stream compiler for Flutter.
///
/// Architected by Naji Ezzeldien (`@najiezzeldien`) with zero third-party
/// package dependencies across Android, iOS, Web/WebAssembly, macOS, Windows,
/// and Linux.
///
/// ```dart
/// final receipt = (ReceiptDocumentBuilder(paper: PaperRollSpec.mm80)
///       ..badge('TAX INVOICE | فاتورة ضريبية')
///       ..bidiRow(
///         leftText: '1x Flat White',
///         centerText: '18.00',
///         rightText: '1× فلات وايت',
///       )
///       ..divider()
///       ..keyValue(label: 'TOTAL / الإجمالي', value: '18.00 SAR', bold: true))
///     .build();
///
/// final result = await const ReceiptCanvasRenderer().render(receipt);
/// ```
library;

export 'src/barcodes/barcode_1d_encoder.dart';
export 'src/barcodes/qr_code_encoder.dart';
export 'src/barcodes/qr_matrix.dart';
export 'src/core/receipt_currency_preset.dart';
export 'src/core/receipt_decimal.dart';
export 'src/core/receipt_rounding_mode.dart';
export 'src/core/receipt_timezone.dart';
export 'src/core/receipt_tlv_codec.dart';
export 'src/core/receipt_tlv_field.dart';
export 'src/core/western_digits_normalizer.dart';
export 'src/escpos/cash_drawer_pin.dart';
export 'src/escpos/esc_pos_encoder.dart';
export 'src/escpos/esc_pos_print_options.dart';
export 'src/escpos/esc_pos_stream_inspection.dart';
export 'src/escpos/paper_cut_mode.dart';
export 'src/localization/thermal_receipt_localizations.dart';
export 'src/localization/thermal_receipt_localizations_delegate.dart';
export 'src/models/paper_roll_spec.dart';
export 'src/models/paper_roll_width.dart';
export 'src/models/receipt_barcode_node.dart';
export 'src/models/receipt_barcode_symbology.dart';
export 'src/models/receipt_bidi_row_node.dart';
export 'src/models/receipt_divider_node.dart';
export 'src/models/receipt_divider_style.dart';
export 'src/models/receipt_document.dart';
export 'src/models/receipt_document_builder.dart';
export 'src/models/receipt_image_node.dart';
export 'src/models/receipt_key_value_node.dart';
export 'src/models/receipt_node.dart';
export 'src/models/receipt_node_type.dart';
export 'src/models/receipt_qr_error_correction.dart';
export 'src/models/receipt_qr_node.dart';
export 'src/models/receipt_spacer_node.dart';
export 'src/models/receipt_span.dart';
export 'src/models/receipt_style.dart';
export 'src/models/receipt_table_node.dart';
export 'src/models/receipt_table_row.dart';
export 'src/models/receipt_text_align.dart';
export 'src/models/receipt_text_node.dart';
export 'src/raster/dithering_mode.dart';
export 'src/raster/monochrome_ditherer.dart';
export 'src/raster/monochrome_raster.dart';
export 'src/raster/receipt_canvas_renderer.dart';
export 'src/raster/receipt_layout_metrics.dart';
export 'src/raster/receipt_render_result.dart';
export 'src/raster/rgba_bitmap.dart';
export 'src/transport/callback_printer_transport.dart';
export 'src/transport/in_memory_printer_transport.dart';
export 'src/transport/receipt_print_job_result.dart';
export 'src/transport/thermal_printer_transport.dart';
export 'src/transport/thermal_receipt_spooler.dart';
export 'src/widgets/thermal_receipt_preview.dart';
