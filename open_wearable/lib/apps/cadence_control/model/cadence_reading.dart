import 'package:open_wearable/apps/cadence_control/model/cadence_quality.dart';

class CadenceReading {
  /// Steps per minute, or null if unavailable.
  final double? stepsPerMinute;

  /// Quality of the cadence estimate.
  final CadenceQuality quality;

  /// Timestamp when this reading was received/generated.
  final DateTime receivedAt;

  /// Source accelerometer timestamp in device units (ticks).
  final int sourceTimestamp;

  /// Effective sample rate used for analysis in Hz.
  final double estimatedSampleRateHz;

  /// Autocorrelation peak score (0-1). Higher = more periodic.
  final double periodicityScore;

  /// Error between autocorrelation and peak-based cadence estimates in SPM.
  final double peakAgreementErrorSpm;

  /// Minimum amplitude threshold (motion activity indicator).
  final double signalActivityLevel;

  /// Number of recent gait events retained by event-based detectors.
  final int acceptedEventCount;

  /// Whether gyroscope-based head-motion suppression is currently active.
  final bool headMotionArtifactActive;

  const CadenceReading({
    required this.stepsPerMinute,
    required this.quality,
    required this.receivedAt,
    required this.sourceTimestamp,
    required this.estimatedSampleRateHz,
    required this.periodicityScore,
    required this.peakAgreementErrorSpm,
    required this.signalActivityLevel,
    this.acceptedEventCount = 0,
    this.headMotionArtifactActive = false,
  });

  /// Construct an unavailable reading (motion detected but no valid cadence).
  /// [stepsPerMinute] is always null for unavailable readings.
  const CadenceReading.unavailable({
    required this.receivedAt,
    required this.sourceTimestamp,
    this.quality = CadenceQuality.unavailable,
    this.estimatedSampleRateHz = 50.0,
    this.periodicityScore = 0.0,
    this.peakAgreementErrorSpm = 999.0,
    this.signalActivityLevel = 0.0,
    this.acceptedEventCount = 0,
    this.headMotionArtifactActive = false,
  })  : stepsPerMinute = null,
        assert(quality == CadenceQuality.unavailable);

  /// True if this reading can be used for tempo control.
  bool get isControllerEligible => quality.canControl && stepsPerMinute != null;

  @override
  String toString() =>
      'CadenceReading(spm: ${stepsPerMinute?.toStringAsFixed(1) ?? 'null'}, '
      'quality: $quality, activity: ${signalActivityLevel.toStringAsFixed(3)})';
}
