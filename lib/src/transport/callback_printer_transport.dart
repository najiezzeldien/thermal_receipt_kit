import 'dart:typed_data';

import '../escpos/esc_pos_encoder.dart';
import 'thermal_printer_transport.dart';

/// Function-backed [ThermalPrinterTransport] adapter that slices payloads into
/// MTU frames without coupling the package to specific socket or Bluetooth
/// plugins.
class CallbackPrinterTransport implements ThermalPrinterTransport {
  /// Creates a callback-backed thermal printer transport.
  CallbackPrinterTransport({
    required this.id,
    required this.displayName,
    required Future<void> Function(Uint8List frame) onSendChunk,
    Future<void> Function()? onConnect,
    Future<void> Function()? onDisconnect,
  }) : _onSendChunk = onSendChunk, // ignore: prefer_initializing_formals
       _onConnect = onConnect, // ignore: prefer_initializing_formals
       _onDisconnect = onDisconnect; // ignore: prefer_initializing_formals

  @override
  final String id;

  @override
  final String displayName;

  final Future<void> Function(Uint8List frame) _onSendChunk;
  final Future<void> Function()? _onConnect;
  final Future<void> Function()? _onDisconnect;

  bool _connected = false;

  @override
  bool get isConnected => _connected;

  @override
  Future<void> connect() async {
    if (_connected) return;
    if (_onConnect != null) {
      await _onConnect();
    }
    _connected = true;
  }

  @override
  Future<int> sendBytes(
    Uint8List payload, {
    int mtuBytes = 512,
    Duration interFrameDelay = Duration.zero,
  }) async {
    if (!_connected) {
      await connect();
    }
    final frames = EscPosEncoder.splitTransportFrames(
      payload,
      mtuBytes: mtuBytes,
    );
    try {
      for (var i = 0; i < frames.length; i++) {
        await _onSendChunk(frames[i]);
        if (interFrameDelay > Duration.zero && i + 1 < frames.length) {
          await Future<void>.delayed(interFrameDelay);
        }
      }
      return frames.length;
    } on Object {
      try {
        await disconnect();
      } on Object {
        _connected = false;
      }
      rethrow;
    }
  }

  @override
  Future<void> disconnect() async {
    if (!_connected) return;
    try {
      if (_onDisconnect != null) {
        await _onDisconnect();
      }
    } finally {
      _connected = false;
    }
  }
}
