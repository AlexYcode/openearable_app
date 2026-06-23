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
  }) : assert(
          source == HrSource.none ? reading == null : reading != null,
          'If source == none then reading must be null; otherwise reading must be non-null',
        );

  /// Convenience constructors for selected sources. These assert the invariant
  /// that `source == none` implies `reading == null` and vice-versa.
  factory SelectedHeartRateReading.fromPolar({
    required HeartRateReading reading,
    required String reason,
    HeartRateReading? openEarableReading,
  }) {
    final bpm = reading.beatsPerMinute;
    if (bpm == null || !bpm.isFinite) {
      return SelectedHeartRateReading.holdNoValidHr(
        reason: 'Polar selected but BPM unavailable: $reason',
        openEarableReading: openEarableReading,
        polarReading: reading,
      );
    }

    return SelectedHeartRateReading(
      source: HrSource.polar,
      reading: reading,
      reason: reason,
      openEarableReading: openEarableReading,
      polarReading: reading,
      hrDifferenceBpm: _safeHrDifference(
        polar: reading,
        openEarable: openEarableReading,
      ),
    );
  }

  factory SelectedHeartRateReading.fromOpenEarable({
    required HeartRateReading reading,
    required String reason,
    HeartRateReading? polarReading,
  }) {
    final bpm = reading.beatsPerMinute;
    if (bpm == null || !bpm.isFinite) {
      return SelectedHeartRateReading.holdNoValidHr(
        reason: 'OpenEarable selected but BPM unavailable: $reason',
        openEarableReading: reading,
        polarReading: polarReading,
      );
    }

    return SelectedHeartRateReading(
      source: HrSource.openEarable,
      reading: reading,
      reason: reason,
      openEarableReading: reading,
      polarReading: polarReading,
      hrDifferenceBpm: _safeHrDifference(
        polar: polarReading,
        openEarable: reading,
      ),
    );
  }

  static double? _safeHrDifference({
    required HeartRateReading? polar,
    required HeartRateReading? openEarable,
  }) {
    final polarBpm = polar?.beatsPerMinute;
    final openBpm = openEarable?.beatsPerMinute;
    if (polarBpm == null || openBpm == null) return null;
    if (!polarBpm.isFinite || !openBpm.isFinite) return null;
    return polarBpm - openBpm;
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
  bool get hasSelectedBpm {
    final bpm = reading?.beatsPerMinute;
    return bpm != null && bpm.isFinite;
  }

  bool get isControllerEligible => source != HrSource.none && hasSelectedBpm;

  /// Convenience: get BPM if available.
  double? get beatsPerMinute => reading?.beatsPerMinute;

  @override
  String toString() =>
      'SelectedHeartRateReading(source: $source, bpm: ${beatsPerMinute?.toStringAsFixed(1) ?? 'null'}, '
      'reason: $reason,)';
}
