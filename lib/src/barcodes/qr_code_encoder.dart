import 'dart:convert';
import 'dart:typed_data';

import '../models/receipt_qr_error_correction.dart';
import 'qr_matrix.dart';

/// Pure-Dart zero-dependency ISO/IEC 18004 QR Code matrix encoder supporting
/// UTF-8 Byte mode across Versions `1..20` and error correction levels `L..H`.
abstract final class QrCodeEncoder {
  /// Encodes UTF-8 [data] into a minimal-version [QrMatrix] with optimal mask
  /// penalty selection.
  ///
  /// Throws a [ArgumentError] if [data] exceeds Version `20` capacity at
  /// [errorCorrection].
  static QrMatrix encode(
    String data, {
    ReceiptQrErrorCorrection errorCorrection = ReceiptQrErrorCorrection.medium,
  }) {
    final payload = utf8.encode(data);
    final eccIndex = errorCorrection.index;

    var selectedVersion = -1;
    var dataCapacityBytes = 0;
    for (var v = 1; v <= 20; v++) {
      final totalCodewords = _rawDataModules(v) ~/ 8;
      final numBlocks = _numEccBlocks[eccIndex][v];
      final eccPerBlock = _eccCodewordsPerBlock[eccIndex][v];
      final totalDataCodewords = totalCodewords - (numBlocks * eccPerBlock);
      final countBits = v <= 9 ? 8 : 16;
      final usableBytes = ((totalDataCodewords * 8) - 4 - countBits) ~/ 8;
      if (payload.length <= usableBytes) {
        selectedVersion = v;
        dataCapacityBytes = totalDataCodewords;
        break;
      }
    }

    if (selectedVersion == -1) {
      throw ArgumentError(
        'QR payload (${payload.length} UTF-8 bytes) exceeds Version 20 '
        'capacity for error correction ${errorCorrection.name}.',
      );
    }

    final dataCodewords = _encodeByteModeData(
      payload,
      version: selectedVersion,
      totalDataCodewords: dataCapacityBytes,
    );
    final interleavedCodewords = _addEccAndInterleave(
      dataCodewords,
      version: selectedVersion,
      eccIndex: eccIndex,
    );

    final size = 17 + (4 * selectedVersion);
    final baseGrid = Uint8List(size * size);
    final isFunction = Uint8List(size * size);

    _drawFunctionPatterns(
      version: selectedVersion,
      size: size,
      grid: baseGrid,
      isFunction: isFunction,
    );
    _placeCodewords(
      codewords: interleavedCodewords,
      size: size,
      grid: baseGrid,
      isFunction: isFunction,
    );

    var bestMask = 0;
    var lowestPenalty = 0x7FFFFFFF;
    Uint8List? bestGrid;

    for (var mask = 0; mask < 8; mask++) {
      final candidate = Uint8List.fromList(baseGrid);
      _applyMask(candidate, isFunction, size, mask);
      _drawFormatBits(
        grid: candidate,
        isFunction: isFunction,
        size: size,
        eccIndex: eccIndex,
        mask: mask,
      );
      final penalty = _computePenalty(candidate, size);
      if (penalty < lowestPenalty) {
        lowestPenalty = penalty;
        bestMask = mask;
        bestGrid = candidate;
      }
    }

    // Ensure format bits match bestMask.
    final finalGrid = bestGrid!;
    _drawFormatBits(
      grid: finalGrid,
      isFunction: isFunction,
      size: size,
      eccIndex: eccIndex,
      mask: bestMask,
    );

    return QrMatrix(version: selectedVersion, size: size, modules: finalGrid);
  }

  static int _rawDataModules(int version) {
    final size = 17 + (4 * version);
    var result = size * size;
    result -= 3 * 8 * 8; // Three 7x7 finders + separators
    result -= 2 * (size - 16); // Two timing lines
    result -= 31; // Format info + dark module

    if (version >= 2) {
      final numAlign = (version ~/ 7) + 2;
      result -= ((numAlign * numAlign) - 3) * 25;
      result += (numAlign - 2) * 2 * 5; // Overlap with timing lines
    }
    if (version >= 7) {
      result -= 2 * 18; // Two 6x3 version info blocks
    }
    return result;
  }

  static Uint8List _encodeByteModeData(
    List<int> payload, {
    required int version,
    required int totalDataCodewords,
  }) {
    final capacityBits = totalDataCodewords * 8;
    final bits = <int>[];

    void appendBits(int value, int length) {
      for (var i = length - 1; i >= 0; i--) {
        bits.add((value >> i) & 1);
      }
    }

    appendBits(0x4, 4); // Byte mode indicator 0100
    appendBits(payload.length, version <= 9 ? 8 : 16);
    for (final byte in payload) {
      appendBits(byte, 8);
    }

    final terminatorBits = capacityBits - bits.length < 4
        ? capacityBits - bits.length
        : 4;
    appendBits(0, terminatorBits);
    while (bits.length % 8 != 0) {
      bits.add(0);
    }

    final result = Uint8List(totalDataCodewords);
    final filledBytes = bits.length ~/ 8;
    for (var i = 0; i < filledBytes; i++) {
      var byte = 0;
      for (var b = 0; b < 8; b++) {
        byte = (byte << 1) | bits[(i * 8) + b];
      }
      result[i] = byte;
    }

    var padToggle = true;
    for (var i = filledBytes; i < totalDataCodewords; i++) {
      result[i] = padToggle ? 0xEC : 0x11;
      padToggle = !padToggle;
    }
    return result;
  }

  static Uint8List _addEccAndInterleave(
    Uint8List data, {
    required int version,
    required int eccIndex,
  }) {
    final totalCodewords = _rawDataModules(version) ~/ 8;
    final numBlocks = _numEccBlocks[eccIndex][version];
    final eccLen = _eccCodewordsPerBlock[eccIndex][version];
    final numShortBlocks = numBlocks - (totalCodewords % numBlocks);
    final shortBlockLen = totalCodewords ~/ numBlocks;
    final shortDataLen = shortBlockLen - eccLen;

    final generator = _reedSolomonGenerator(eccLen);
    final dataBlocks = <Uint8List>[];
    final eccBlocks = <Uint8List>[];

    var offset = 0;
    for (var i = 0; i < numBlocks; i++) {
      final blockDataLen = shortDataLen + (i < numShortBlocks ? 0 : 1);
      final blockData = Uint8List.sublistView(
        data,
        offset,
        offset + blockDataLen,
      );
      offset += blockDataLen;
      dataBlocks.add(blockData);
      eccBlocks.add(_reedSolomonRemainder(blockData, generator));
    }

    final out = Uint8List(totalCodewords);
    var outIdx = 0;
    final maxDataLen = shortDataLen + (numShortBlocks < numBlocks ? 1 : 0);
    for (var col = 0; col < maxDataLen; col++) {
      for (var b = 0; b < numBlocks; b++) {
        if (col < dataBlocks[b].length) {
          out[outIdx++] = dataBlocks[b][col];
        }
      }
    }
    for (var col = 0; col < eccLen; col++) {
      for (var b = 0; b < numBlocks; b++) {
        out[outIdx++] = eccBlocks[b][col];
      }
    }
    return out;
  }

  static Uint8List _reedSolomonGenerator(int degree) {
    final result = Uint8List(degree)..[degree - 1] = 1;
    var root = 1;
    for (var i = 0; i < degree; i++) {
      for (var j = 0; j < degree; j++) {
        result[j] = _gfMultiply(result[j], root);
        if (j + 1 < degree) {
          result[j] ^= result[j + 1];
        }
      }
      root = _gfMultiply(root, 0x02);
    }
    return result;
  }

  static Uint8List _reedSolomonRemainder(Uint8List data, Uint8List generator) {
    final result = Uint8List(generator.length);
    for (final byte in data) {
      final factor = byte ^ result[0];
      for (var i = 0; i < result.length - 1; i++) {
        result[i] = result[i + 1];
      }
      result[result.length - 1] = 0;
      for (var i = 0; i < generator.length; i++) {
        result[i] ^= _gfMultiply(generator[i], factor);
      }
    }
    return result;
  }

  static int _gfMultiply(int x, int y) {
    var result = 0;
    for (var i = 7; i >= 0; i--) {
      result = (result << 1) ^ ((result >> 7) * 0x11D);
      result ^= ((y >> i) & 1) * x;
    }
    return result;
  }

  static void _drawFunctionPatterns({
    required int version,
    required int size,
    required Uint8List grid,
    required Uint8List isFunction,
  }) {
    void setFunction(int row, int col, bool dark) {
      if (row < 0 || row >= size || col < 0 || col >= size) return;
      final idx = (row * size) + col;
      grid[idx] = dark ? 1 : 0;
      isFunction[idx] = 1;
    }

    // Timing lines
    for (var i = 0; i < size; i++) {
      setFunction(6, i, i.isEven);
      setFunction(i, 6, i.isEven);
    }

    // Three 7x7 finder patterns + 1-module white separator
    void drawFinder(int centerRow, int centerCol) {
      for (var dy = -4; dy <= 4; dy++) {
        for (var dx = -4; dx <= 4; dx++) {
          final dist = dx.abs() > dy.abs() ? dx.abs() : dy.abs();
          final dark = dist != 2 && dist != 4;
          setFunction(centerRow + dy, centerCol + dx, dark);
        }
      }
    }

    drawFinder(3, 3);
    drawFinder(3, size - 4);
    drawFinder(size - 4, 3);

    // Alignment patterns
    final alignCoords = _alignmentPatternPositions(version, size);
    for (var i = 0; i < alignCoords.length; i++) {
      for (var j = 0; j < alignCoords.length; j++) {
        final isCorner =
            (i == 0 && j == 0) ||
            (i == 0 && j == alignCoords.length - 1) ||
            (i == alignCoords.length - 1 && j == 0);
        if (isCorner) continue;
        final cy = alignCoords[i];
        final cx = alignCoords[j];
        for (var dy = -2; dy <= 2; dy++) {
          for (var dx = -2; dx <= 2; dx++) {
            final dist = dx.abs() > dy.abs() ? dx.abs() : dy.abs();
            setFunction(cy + dy, cx + dx, dist != 1);
          }
        }
      }
    }

    // Reserve format info slots + fixed dark module
    _drawFormatBits(
      grid: grid,
      isFunction: isFunction,
      size: size,
      eccIndex: 0,
      mask: 0,
    );

    // Version info blocks for version >= 7
    if (version >= 7) {
      var rem = version;
      for (var i = 0; i < 12; i++) {
        rem = (rem << 1) ^ ((rem >> 11) * 0x1F25);
      }
      final bits = (version << 12) | rem;
      for (var i = 0; i < 18; i++) {
        final dark = ((bits >> i) & 1) != 0;
        final a = size - 11 + (i % 3);
        final b = i ~/ 3;
        setFunction(a, b, dark);
        setFunction(b, a, dark);
      }
    }
  }

  static List<int> _alignmentPatternPositions(int version, int size) {
    if (version == 1) return const <int>[];
    final numAlign = (version ~/ 7) + 2;
    final step =
        (((version * 4) + (numAlign * 2) + 1) ~/ ((numAlign * 2) - 2)) * 2;
    final result = List<int>.filled(numAlign, 6);
    var pos = size - 7;
    for (var i = numAlign - 1; i >= 1; i--) {
      result[i] = pos;
      pos -= step;
    }
    return result;
  }

  static void _drawFormatBits({
    required Uint8List grid,
    required Uint8List isFunction,
    required int size,
    required int eccIndex,
    required int mask,
  }) {
    const eccFormatBits = <int>[1, 0, 3, 2]; // L=01, M=00, Q=11, H=10
    final data = (eccFormatBits[eccIndex] << 3) | mask;
    var rem = data;
    for (var i = 0; i < 10; i++) {
      rem = (rem << 1) ^ ((rem >> 9) * 0x537);
    }
    final bits = ((data << 10) | rem) ^ 0x5412;

    void setModule(int row, int col, bool dark) {
      final idx = (row * size) + col;
      grid[idx] = dark ? 1 : 0;
      isFunction[idx] = 1;
    }

    bool bit(int i) => ((bits >> i) & 1) != 0;

    // First copy around top-left finder
    for (var i = 0; i <= 5; i++) {
      setModule(8, i, bit(i));
    }
    setModule(8, 7, bit(6));
    setModule(8, 8, bit(7));
    setModule(7, 8, bit(8));
    for (var i = 9; i < 15; i++) {
      setModule(14 - i, 8, bit(i));
    }

    // Second copy split across top-right and bottom-left finders
    for (var i = 0; i < 8; i++) {
      setModule(8, size - 1 - i, bit(i));
    }
    for (var i = 8; i < 15; i++) {
      setModule(size - 15 + i, 8, bit(i));
    }
    setModule(size - 8, 8, true); // Fixed dark module
  }

  static void _placeCodewords({
    required Uint8List codewords,
    required int size,
    required Uint8List grid,
    required Uint8List isFunction,
  }) {
    var bitIndex = 0;
    final totalBits = codewords.length * 8;

    for (var right = size - 1; right >= 1; right -= 2) {
      if (right == 6) right = 5;
      final upward = ((right + 1) & 2) == 0;
      for (var vert = 0; vert < size; vert++) {
        final row = upward ? (size - 1 - vert) : vert;
        for (var j = 0; j < 2; j++) {
          final col = right - j;
          final idx = (row * size) + col;
          if (isFunction[idx] != 0) continue;
          var dark = false;
          if (bitIndex < totalBits) {
            dark =
                ((codewords[bitIndex >> 3] >> (7 - (bitIndex & 7))) & 1) != 0;
            bitIndex++;
          }
          grid[idx] = dark ? 1 : 0;
        }
      }
    }
  }

  static void _applyMask(
    Uint8List grid,
    Uint8List isFunction,
    int size,
    int mask,
  ) {
    for (var row = 0; row < size; row++) {
      for (var col = 0; col < size; col++) {
        final idx = (row * size) + col;
        if (isFunction[idx] != 0) continue;
        final invert = switch (mask) {
          0 => ((row + col) % 2) == 0,
          1 => (row % 2) == 0,
          2 => (col % 3) == 0,
          3 => ((row + col) % 3) == 0,
          4 => (((row ~/ 2) + (col ~/ 3)) % 2) == 0,
          5 => (((row * col) % 2) + ((row * col) % 3)) == 0,
          6 => ((((row * col) % 2) + ((row * col) % 3)) % 2) == 0,
          _ => ((((row + col) % 2) + ((row * col) % 3)) % 2) == 0,
        };
        if (invert) {
          grid[idx] ^= 1;
        }
      }
    }
  }

  static int _computePenalty(Uint8List grid, int size) {
    var penalty = 0;

    // Rule 1: runs of >= 5 identical modules in rows and columns
    for (var r = 0; r < size; r++) {
      var runColor = grid[r * size];
      var runLen = 1;
      for (var c = 1; c < size; c++) {
        final color = grid[(r * size) + c];
        if (color == runColor) {
          runLen++;
          if (runLen == 5) {
            penalty += 3;
          } else if (runLen > 5) {
            penalty += 1;
          }
        } else {
          runColor = color;
          runLen = 1;
        }
      }
    }
    for (var c = 0; c < size; c++) {
      var runColor = grid[c];
      var runLen = 1;
      for (var r = 1; r < size; r++) {
        final color = grid[(r * size) + c];
        if (color == runColor) {
          runLen++;
          if (runLen == 5) {
            penalty += 3;
          } else if (runLen > 5) {
            penalty += 1;
          }
        } else {
          runColor = color;
          runLen = 1;
        }
      }
    }

    // Rule 2: 2x2 blocks of identical color
    for (var r = 0; r < size - 1; r++) {
      for (var c = 0; c < size - 1; c++) {
        final color = grid[(r * size) + c];
        if (color == grid[(r * size) + c + 1] &&
            color == grid[((r + 1) * size) + c] &&
            color == grid[((r + 1) * size) + c + 1]) {
          penalty += 3;
        }
      }
    }

    // Rule 3: finder-like 1:1:3:1:1 patterns with 4 light modules on either side
    for (var r = 0; r < size; r++) {
      var bits = 0;
      for (var c = 0; c < size; c++) {
        bits = ((bits << 1) & 0x7FF) | grid[(r * size) + c];
        if (c >= 10 && (bits == 0x05D || bits == 0x5D0)) {
          penalty += 40;
        }
      }
    }
    for (var c = 0; c < size; c++) {
      var bits = 0;
      for (var r = 0; r < size; r++) {
        bits = ((bits << 1) & 0x7FF) | grid[(r * size) + c];
        if (r >= 10 && (bits == 0x05D || bits == 0x5D0)) {
          penalty += 40;
        }
      }
    }

    // Rule 4: dark/light balance deviation from 50%
    var darkCount = 0;
    for (var i = 0; i < grid.length; i++) {
      darkCount += grid[i];
    }
    final total = size * size;
    final k =
        (((darkCount * 20) - (total * 10)).abs() + total - 1) ~/ total - 1;
    if (k > 0) {
      penalty += k * 10;
    }
    return penalty;
  }

  // Index 0 unused; indices 1..20 match ISO/IEC 18004 Table 9 for L, M, Q, H.
  static const List<List<int>> _eccCodewordsPerBlock = <List<int>>[
    // Low (L)
    <int>[
      -1,
      7,
      10,
      15,
      20,
      26,
      18,
      20,
      24,
      30,
      18,
      20,
      24,
      26,
      30,
      22,
      24,
      28,
      30,
      28,
      28,
    ],
    // Medium (M)
    <int>[
      -1,
      10,
      16,
      26,
      18,
      24,
      16,
      18,
      22,
      22,
      26,
      30,
      22,
      22,
      24,
      24,
      28,
      28,
      26,
      26,
      26,
    ],
    // Quartile (Q)
    <int>[
      -1,
      13,
      22,
      18,
      26,
      18,
      24,
      18,
      22,
      20,
      24,
      28,
      26,
      24,
      20,
      30,
      24,
      28,
      28,
      26,
      30,
    ],
    // High (H)
    <int>[
      -1,
      17,
      28,
      22,
      16,
      22,
      28,
      26,
      26,
      24,
      28,
      24,
      28,
      22,
      24,
      24,
      30,
      28,
      28,
      26,
      28,
    ],
  ];

  static const List<List<int>> _numEccBlocks = <List<int>>[
    // Low (L)
    <int>[-1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 4, 4, 4, 4, 4, 6, 6, 6, 6, 7, 8],
    // Medium (M)
    <int>[-1, 1, 1, 1, 2, 2, 4, 4, 4, 5, 5, 5, 8, 9, 9, 10, 10, 11, 13, 14, 16],
    // Quartile (Q)
    <int>[
      -1,
      1,
      1,
      2,
      2,
      4,
      4,
      6,
      6,
      8,
      8,
      8,
      10,
      12,
      16,
      12,
      17,
      16,
      18,
      21,
      20,
    ],
    // High (H)
    <int>[
      -1,
      1,
      1,
      2,
      4,
      4,
      4,
      5,
      6,
      8,
      8,
      11,
      11,
      16,
      16,
      18,
      16,
      19,
      21,
      25,
      25,
    ],
  ];
}
