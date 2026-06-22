import 'package:open_wearable/apps/cadence_control/model/heart_rate_reading.dart';

/// Enum representing which HR source was selected.
enum HrSource {
  /// No valid HR available from any source.
  none,

  /// OpenEarable PPG HR.
  openEarable,

  /// Polar H10 HR.
  polar,
}

/// Represents a heart rate reading selected from one of multiple sources.
class SelectedHeartRateReading {
  /// The selected source (openEarable, polar, or none).
  final HrSource source;

  /// The selected reading (may be null if source == HrSource.none).
  final HeartRateReading? reading;

  /// Reason for selecting this source or holding no valid HR.
  final String reason;

  /// OpenEarable reading for reference/logging (may be null).
  final HeartRateReading? openEarableReading;

  /// Polar reading for reference/logging (may be null).
  final HeartRateReading? polarReading;

  /// Difference between Polar and OpenEarable HR (if both available).
  /// Positive means Polar is higher.
  final double? hrDifferenceBpm;

  const SelectedHeartRateReading({
    required this.source,
    required this.reading,
    required this.reason,
    this.openEarableReading,
    this.polarReading,
    this.hrDifferenceBpm,
  }) : assert(source == HrSource.none ? reading == null : reading != null,
        'If source == none then reading must be null; otherwise reading must be non-null',
      );

  /// Convenience constructors for selected sources. These assert the invariant
  /// that `source == none` implies `reading == null` and vice-versa.
  factory SelectedHeartRateReading.fromPolar({
    required HeartRateReading reading,
    required String reason,
    HeartRateReading? openEarableReading,
  }) {
    return SelectedHeartRateReading(
      source: HrSource.polar,
      reading: reading,
      reason: reason,
      openEarableReading: openEarableReading,
      polarReading: reading,
      hrDifferenceBpm: openEarableReading == null
          ? null
          : reading.beatsPerMinute! - openEarableReading.beatsPerMinute!,
    );
  }

  factory SelectedHeartRateReading.fromOpenEarable({
    required HeartRateReading reading,
    required String reason,
    HeartRateReading? polarReading,
  }) {
    return SelectedHeartRateReading(
      source: HrSource.openEarable,
      reading: reading,
      reason: reason,
      openEarableReading: reading,
      polarReading: polarReading,
      hrDifferenceBpm: polarReading == null
          ? null
          : polarReading.beatsPerMinute! - reading.beatsPerMinute!,
    );
  }

  /// Create a reading with no valid HR source.
  const SelectedHeartRateReading.holdNoValidHr({
    required this.reason,
    this.openEarableReading,
    this.polarReading,
  })  : source = HrSource.none,
        reading = null,
        hrDifferenceBpm = null;

  /// True if a valid HR is available for control.
  bool get isControllerEligible => source != HrSource.none && reading != null;

  /// Convenience: get BPM if available.
  double? get beatsPerMinute => reading?.beatsPerMinute;

  @override
  String toString() =>
      'SelectedHeartRateReading(source: $source, bpm: ${beatsPerMinute?.toStringAsFixed(1) ?? 'null'}, '
      'reason: $reason,)';
}
