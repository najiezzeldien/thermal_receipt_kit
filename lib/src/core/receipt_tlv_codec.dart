import 'dart:convert';
import 'dart:typed_data';

import 'receipt_tlv_field.dart';
import 'western_digits_normalizer.dart';

/// Encodes and decodes binary UTF-8 Tag-Length-Value (`TLV`) payloads and
/// Base64 e-invoicing QR strings.
abstract final class ReceiptTlvCodec {
  /// Encodes [fields] into a contiguous binary TLV byte buffer (`[tag, len, ...bytes]`).
  static Uint8List encodeBytes(List<ReceiptTlvField> fields) {
    final builder = BytesBuilder(copy: false);
    for (final field in fields) {
      builder.addByte(field.tag);
      builder.addByte(field.byteLength);
      builder.add(field.valueBytes);
    }
    return builder.toBytes();
  }

  /// Encodes [fields] into a standard Base64 TLV string suitable for e-invoice
  /// QR codes.
  static String encodeBase64(List<ReceiptTlvField> fields) =>
      base64Encode(encodeBytes(fields));

  /// Builds the standard 5-tag (plus optional tags `6..9`) e-invoice Base64 TLV
  /// payload using UTF-8 byte lengths and Western numerals (`0123456789`).
  static String encodeInvoiceQr({
    required String sellerName,
    required String taxNumber,
    required String timestampIsoUtc,
    required String totalWithTax,
    required String taxAmount,
    String? xmlHashBase64,
    Uint8List? ecdsaSignatureBytes,
    Uint8List? publicKeyBytes,
    Uint8List? certificateSignatureBytes,
  }) {
    final fields = <ReceiptTlvField>[
      ReceiptTlvField(tag: 1, value: sellerName.trim()),
      ReceiptTlvField(
        tag: 2,
        value: WesternDigitsNormalizer.normalize(taxNumber.trim()),
      ),
      ReceiptTlvField(
        tag: 3,
        value: WesternDigitsNormalizer.normalize(timestampIsoUtc.trim()),
      ),
      ReceiptTlvField(
        tag: 4,
        value: WesternDigitsNormalizer.normalize(totalWithTax.trim()),
      ),
      ReceiptTlvField(
        tag: 5,
        value: WesternDigitsNormalizer.normalize(taxAmount.trim()),
      ),
      if (xmlHashBase64 != null) ReceiptTlvField(tag: 6, value: xmlHashBase64),
      if (ecdsaSignatureBytes != null)
        ReceiptTlvField(tag: 7, rawBytes: ecdsaSignatureBytes),
      if (publicKeyBytes != null)
        ReceiptTlvField(tag: 8, rawBytes: publicKeyBytes),
      if (certificateSignatureBytes != null)
        ReceiptTlvField(tag: 9, rawBytes: certificateSignatureBytes),
    ];
    return encodeBase64(fields);
  }

  /// Decodes a raw TLV [bytes] buffer back into an ordered list of
  /// [ReceiptTlvField] entries.
  ///
  /// Throws a [FormatException] if [bytes] contains a truncated header or a
  /// length exceeding the remaining buffer.
  static List<ReceiptTlvField> decodeBytes(Uint8List bytes) {
    final result = <ReceiptTlvField>[];
    var offset = 0;
    while (offset < bytes.length) {
      if (offset + 2 > bytes.length) {
        throw FormatException(
          'Truncated TLV header at byte offset $offset.',
          bytes,
        );
      }
      final tag = bytes[offset];
      final length = bytes[offset + 1];
      offset += 2;
      if (tag == 0) {
        throw FormatException('Invalid TLV tag 0 at offset ${offset - 2}.');
      }
      if (offset + length > bytes.length) {
        throw FormatException(
          'TLV tag $tag declares length $length exceeding remaining '
          '${bytes.length - offset} bytes.',
        );
      }
      final slice = Uint8List.sublistView(bytes, offset, offset + length);
      result.add(ReceiptTlvField(tag: tag, rawBytes: slice));
      offset += length;
    }
    return result;
  }

  /// Decodes a Base64-encoded TLV [base64Payload] into ordered
  /// [ReceiptTlvField] entries.
  static List<ReceiptTlvField> decodeBase64(String base64Payload) =>
      decodeBytes(base64Decode(base64Payload.trim()));
}
