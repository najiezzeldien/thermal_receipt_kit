import 'dart:typed_data';

import '../escpos/esc_pos_encoder.dart';
import 'thermal_printer_transport.dart';

/// Deterministic in-memory [ThermalPrinterTransport] capturing transmitted
/// `ESC/POS` frames for tests, simulators, and hex diagnostic consoles.
class InMemoryPrinterTransport implements ThermalPrinterTransport {
  /// Creates an in-memory transport that optionally simulates hardware failure
  /// when [simulateFailure] is `true`.
  InMemoryPrinterTransport({
    this.id = 'in-memory-pos',
    this.displayName = 'In-Memory Thermal Simulator',
    this.simulateFailure = false,
  });

  @override
  final String id;

  @override
  final String displayName;

  /// Whether connection or write operations throw a simulated I/O error to
  /// exercise failover spooling.
  bool simulateFailure;

  bool _connected = false;
  final List<Uint8List> _recordedFrames = <Uint8List>[];

  @override
  bool get isConnected => _connected;

  /// Immutable view of every MTU frame written to this transport.
  List<Uint8List> get recordedFrames =>
      List<Uint8List>.unmodifiable(_recordedFrames);

  /// Concatenated byte stream across all [recordedFrames].
  Uint8List get combinedBytes {
    final builder = BytesBuilder(copy: false);
    for (final frame in _recordedFrames) {
      builder.add(frame);
    }
    return builder.toBytes();
  }

  /// Clears all previously captured frames.
  void clear() {
    _recordedFrames.clear();
  }

  @override
  Future<void> connect() async {
    if (simulateFailure) {
      throw StateError('Simulated printer connection failure on $id.');
    }
    _connected = true;
  }

  @override
  Future<int> sendBytes(
    Uint8List payload, {
    int mtuBytes = 512,
    Duration interFrameDelay = Duration.zero,
  }) async {
    if (simulateFailure) {
      throw StateError('Simulated printer write failure on $id.');
    }
    if (!_connected) {
      await connect();
    }
    final frames = EscPosEncoder.splitTransportFrames(
      payload,
      mtuBytes: mtuBytes,
    );
    for (final frame in frames) {
      _recordedFrames.add(Uint8List.fromList(frame));
    }
    return frames.length;
  }

  @override
  Future<void> disconnect() async {
    _connected = false;
  }
}
