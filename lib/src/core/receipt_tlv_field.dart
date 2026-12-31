import 'dart:convert';

import 'package:flutter/foundation.dart';

/// Immutable Tag-Length-Value (`TLV`) entry encoded with UTF-8 byte lengths.
@immutable
class ReceiptTlvField {
  /// Creates a TLV field for a single-byte [tag] (`1..255`) and UTF-8 [value]
  /// (or raw [rawBytes] for binary cryptographic tags).
  factory ReceiptTlvField({
    required int tag,
    String? value,
    Uint8List? rawBytes,
  }) {
    if (tag < 1 || tag > 255) {
      throw RangeError.range(tag, 1, 255, 'tag', 'TLV tag must fit in 1 byte.');
    }
    if ((value == null && rawBytes == null) ||
        (value != null && rawBytes != null)) {
      throw ArgumentError(
        'Provide exactly one of value (UTF-8 String) or rawBytes.',
      );
    }
    final bytes = rawBytes != null
        ? Uint8List.fromList(rawBytes)
        : Uint8List.fromList(utf8.encode(value!));
    if (bytes.length > 255) {
      throw RangeError.range(
        bytes.length,
        0,
        255,
        'length',
        'Single-byte TLV length cannot exceed 255 UTF-8 bytes.',
      );
    }
    final decodedText = value ?? utf8.decode(bytes, allowMalformed: true);
    return ReceiptTlvField._(tag: tag, value: decodedText, valueBytes: bytes);
  }

  const ReceiptTlvField._({
    required this.tag,
    required this.value,
    required this.valueBytes,
  });

  /// Single-byte TLV tag number (`1..255`).
  final int tag;

  /// Decoded UTF-8 string representation of [valueBytes].
  final String value;

  /// Exact byte slice stored in the TLV value segment.
  final Uint8List valueBytes;

  /// Byte length of [valueBytes] (`0..255`), matching UTF-8 byte count rather
  /// than Dart UTF-16 character length.
  int get byteLength => valueBytes.length;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReceiptTlvField &&
          other.tag == tag &&
          listEquals(other.valueBytes, valueBytes));

  @override
  int get hashCode => Object.hash(tag, Object.hashAll(valueBytes));
}
