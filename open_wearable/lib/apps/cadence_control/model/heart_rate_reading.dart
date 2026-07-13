/// Represents a heart rate reading from a single source (OpenEarable or Polar).
class HeartRateReading {
  /// Heart rate in beats per minute, or null if unavailable.
  final double? beatsPerMinute;

  /// Timestamp when this reading was received in device units (ticks).
  final int sourceTimestamp;

  /// Timestamp when this reading was processed/generated.
  final DateTime receivedAt;

  /// True if this reading is fresh (within staleness threshold).
  final bool isFresh;

  /// Quality indicator (only for OpenEarable PPG).
  /// For Polar, this is always true (assumed valid).
  final bool isHighQuality;

  /// Recent Polar RR intervals in milliseconds, when available.
  final List<int>? rrIntervalsMs;

  /// Recent Polar HRV RMSSD in milliseconds, when available.
  final double? rmssdMs;

  /// Recent Polar HRV SDNN in milliseconds, when available.
  final double? sdnnMs;

  /// Age of this reading in milliseconds since [receivedAt].
  int get ageMilliseconds =>
      DateTime.now().difference(receivedAt).inMilliseconds;

  const HeartRateReading({
    required this.beatsPerMinute,
    required this.sourceTimestamp,
    required this.receivedAt,
    required this.isFresh,
    required this.isHighQuality,
    this.rrIntervalsMs,
    this.rmssdMs,
    this.sdnnMs,
  });

  /// Creates an unavailable reading (no valid HR data).
  const HeartRateReading.unavailable({
    required this.sourceTimestamp,
    required this.receivedAt,
  })  : beatsPerMinute = null,
        isFresh = false,
        isHighQuality = false,
        rrIntervalsMs = null,
        rmssdMs = null,
        sdnnMs = null;

  @override
  String toString() =>
      'HeartRateReading(bpm: ${beatsPerMinute?.toStringAsFixed(1) ?? 'null'}, '
      'fresh: $isFresh, quality: $isHighQuality)';
}
