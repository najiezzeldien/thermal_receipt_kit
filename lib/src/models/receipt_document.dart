import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'paper_roll_spec.dart';
import 'receipt_node.dart';
import 'receipt_style.dart';

/// Complete declarative, JSON-serializable thermal receipt or tax invoice
/// document.
@immutable
class ReceiptDocument {
  /// Creates an immutable receipt document for [paper] and [nodes].
  const ReceiptDocument({
    required this.nodes,
    this.paper = PaperRollSpec.mm80,
    this.style = const ReceiptStyle(),
  });

  /// Deserializes a [ReceiptDocument] from a JSON map.
  ///
  /// Throws a [FormatException] if the `'nodes'` list exceeds [maxNodes].
  factory ReceiptDocument.fromJson(Map<String, Object?> json) {
    final paperRaw = json['paper'];
    final paper = paperRaw is Map<Object?, Object?>
        ? PaperRollSpec.fromJson(
            paperRaw.map((k, v) => MapEntry(k.toString(), v)),
          )
        : PaperRollSpec.mm80;

    final styleRaw = json['style'];
    final style = styleRaw is Map<Object?, Object?>
        ? ReceiptStyle.fromJson(
            styleRaw.map((k, v) => MapEntry(k.toString(), v)),
          )
        : const ReceiptStyle();

    final nodesRaw = json['nodes'];
    if (nodesRaw is List && nodesRaw.length > maxNodes) {
      throw FormatException(
        'ReceiptDocument JSON contains ${nodesRaw.length} nodes, '
        'exceeding maxNodes ($maxNodes).',
      );
    }
    final nodes = nodesRaw is List
        ? nodesRaw
              .whereType<Map<Object?, Object?>>()
              .map(
                (item) => ReceiptNode.fromJson(
                  item.map((k, v) => MapEntry(k.toString(), v)),
                ),
              )
              .toList(growable: false)
        : const <ReceiptNode>[];

    return ReceiptDocument(paper: paper, style: style, nodes: nodes);
  }

  /// Parses a [ReceiptDocument] from a UTF-8 JSON [source] string.
  ///
  /// Throws a [FormatException] if [source] is not a JSON object or exceeds
  /// [maxNodes].
  factory ReceiptDocument.fromJsonString(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<Object?, Object?>) {
      throw const FormatException(
        'ReceiptDocument JSON root must be an object.',
      );
    }
    return ReceiptDocument.fromJson(
      decoded.map((k, v) => MapEntry(k.toString(), v)),
    );
  }

  /// Maximum node count accepted from untrusted JSON payloads (`2000`).
  static const int maxNodes = 2000;

  /// Physical and pixel dimensions of the target thermal paper roll.
  final PaperRollSpec paper;

  /// Default typography, spacing, and numeral normalization rules.
  final ReceiptStyle style;

  /// Ordered layout elements painted top-to-bottom onto the thermal canvas.
  final List<ReceiptNode> nodes;

  /// Returns a copy of this document with the given properties replaced.
  ReceiptDocument copyWith({
    PaperRollSpec? paper,
    ReceiptStyle? style,
    List<ReceiptNode>? nodes,
  }) => ReceiptDocument(
    paper: paper ?? this.paper,
    style: style ?? this.style,
    nodes: nodes ?? this.nodes,
  );

  /// Serializes this document to a JSON-compatible map.
  Map<String, Object?> toJson() => <String, Object?>{
    'paper': paper.toJson(),
    'style': style.toJson(),
    'nodes': nodes.map((node) => node.toJson()).toList(growable: false),
  };

  /// Serializes this document to a JSON string (formatted with 2-space
  /// indentation when [pretty] is `true`).
  String toJsonString({bool pretty = false}) => pretty
      ? const JsonEncoder.withIndent('  ').convert(toJson())
      : jsonEncode(toJson());
}
