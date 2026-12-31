import 'dart:typed_data';

/// Hardware-agnostic transport contract for raw `TCP 9100`, `Bluetooth Classic`,
/// `BLE GATT`, `USB Serial`, or `Sunmi` built-in thermal printers.
abstract interface class ThermalPrinterTransport {
  /// Stable machine identifier for this printer endpoint (for example
  /// `'cashier-lan-9100'` or `'ble-58mm-handheld'`).
  String get id;

  /// Human-readable printer name for operator diagnostics.
  String get displayName;

  /// Whether an active session is currently open to the printer.
  bool get isConnected;

  /// Opens the underlying hardware or socket connection if not already open.
  Future<void> connect();

  /// Streams [payload] to the printer, optionally slicing into frames of
  /// [mtuBytes] with [interFrameDelay] pacing between consecutive writes.
  Future<int> sendBytes(
    Uint8List payload, {
    int mtuBytes = 512,
    Duration interFrameDelay = Duration.zero,
  });

  /// Flushes and closes the underlying transport session.
  Future<void> disconnect();
}
