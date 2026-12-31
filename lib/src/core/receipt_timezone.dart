import 'package:flutter/foundation.dart';

import 'western_digits_normalizer.dart';

/// Timezone display boundary converter formatting UTC timestamps with standard
/// Western digits (`0123456789`).
@immutable
class ReceiptTimezone {
  /// Creates a fixed-offset timezone display configuration.
  const ReceiptTimezone.custom({
    required this.identifier,
    required this.utcOffset,
  }) : _useDeviceLocal = false;

  const ReceiptTimezone._local()
    : identifier = 'Local',
      utcOffset = Duration.zero,
      _useDeviceLocal = true;

  /// Coordinated Universal Time (`UTC`, `+00:00`).
  static const ReceiptTimezone utc = ReceiptTimezone.custom(
    identifier: 'UTC',
    utcOffset: Duration.zero,
  );

  /// Saudi Arabia Standard Time (`Asia/Riyadh`, `UTC+03:00`).
  static const ReceiptTimezone asiaRiyadh = ReceiptTimezone.custom(
    identifier: 'Asia/Riyadh',
    utcOffset: Duration(hours: 3),
  );

  /// Eastern European Standard Time (`Africa/Tripoli`, `UTC+02:00`).
  static const ReceiptTimezone africaTripoli = ReceiptTimezone.custom(
    identifier: 'Africa/Tripoli',
    utcOffset: Duration(hours: 2),
  );

  /// Host device local wall-clock timezone.
  static const ReceiptTimezone local = ReceiptTimezone._local();

  /// IANA or descriptive timezone identifier (for example `'Asia/Riyadh'`).
  final String identifier;

  /// Fixed offset from UTC when not using [local].
  final Duration utcOffset;

  final bool _useDeviceLocal;

  /// Converts [timestamp] from UTC (or local) into this timezone's wall-clock
  /// [DateTime] representation.
  DateTime toWallClock(DateTime timestamp) {
    if (_useDeviceLocal) return timestamp.toLocal();
    return timestamp.toUtc().add(utcOffset);
  }

  /// Formats [timestamp] as `YYYY-MM-DD HH:MM:SS` (or without seconds when
  /// [includeSeconds] is `false`) using Western numerals (`0123456789`).
  String formatTimestamp(DateTime timestamp, {bool includeSeconds = true}) {
    final date = formatDate(timestamp);
    final time = formatTime(timestamp, includeSeconds: includeSeconds);
    return '$date $time';
  }

  /// Formats the date portion of [timestamp] as `YYYY-MM-DD` using Western
  /// numerals (`0123456789`).
  String formatDate(DateTime timestamp) {
    final wall = toWallClock(timestamp);
    final y = WesternDigitsNormalizer.padInt(wall.year, 4);
    final m = WesternDigitsNormalizer.padInt(wall.month);
    final d = WesternDigitsNormalizer.padInt(wall.day);
    return '$y-$m-$d';
  }

  /// Formats the time portion of [timestamp] as `HH:MM:SS` or `HH:MM` using
  /// Western numerals (`0123456789`).
  String formatTime(DateTime timestamp, {bool includeSeconds = true}) {
    final wall = toWallClock(timestamp);
    final hh = WesternDigitsNormalizer.padInt(wall.hour);
    final mm = WesternDigitsNormalizer.padInt(wall.minute);
    if (!includeSeconds) return '$hh:$mm';
    final ss = WesternDigitsNormalizer.padInt(wall.second);
    return '$hh:$mm:$ss';
  }
}
