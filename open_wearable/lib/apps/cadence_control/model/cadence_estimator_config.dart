/// Configuration for the cadence estimator.
/// Immutable and thread-safe.
class CadenceEstimatorConfig {
  /// Analysis window duration in seconds (default: 10.0s).
  /// Range: [4.0, 30.0].
  final double windowSeconds;

  /// Reevaluation interval in seconds (default: 1.0s).
  /// Range: [0.5, 5.0].
  final double reevaluationIntervalSeconds;

  /// Minimum cadence in steps per minute (default: 50).
  final double minCadenceSpm;

  /// Maximum cadence in steps per minute (default: 230).
  final double maxCadenceSpm;

  /// Band-pass filter low cutoff in Hz (default: 0.7).
  /// Corresponds to ~42 SPM.
  final double bandpassLowHz;

  /// Band-pass filter high cutoff in Hz (default: 4.2).
  /// Corresponds to ~252 SPM.
  final double bandpassHighHz;

  /// Preferred accelerometer sample rate in Hz (default: 50.0).
  final double preferredSampleRateHz;

  /// Fallback sample rate in Hz if preferred not available (default: 25.0).
  final double fallbackSampleRateHz;

  /// Minimum signal activity level required (default: 0.05).
  /// Helps distinguish motion from noise.
  final double minActivityLevel;

  /// Minimum periodicity score for valid cadence (default: 0.4).
  /// Autocorrelation score above this threshold indicates periodic motion.
  final double minPeriodicityScore;

  /// Maximum allowed error between autocorrelation and peak estimates (SPM).
  /// If exceeded, cadence quality degrades (default: 15 SPM).
  final double maxPeakAgreementErrorSpm;

  /// Smoothing window for median filtering in seconds (default: 5.0s).
  final double smoothingWindowSeconds;

  /// Exponential smoothing factor for EMA (default: 0.2).
  /// Range: [0.01, 0.5]. Higher = more responsive.
  final double smoothingAlpha;

  const CadenceEstimatorConfig({
    this.windowSeconds = 10.0,
    this.reevaluationIntervalSeconds = 1.0,
    this.minCadenceSpm = 50.0,
    this.maxCadenceSpm = 230.0,
    this.bandpassLowHz = 0.7,
    this.bandpassHighHz = 4.2,
    this.preferredSampleRateHz = 50.0,
    this.fallbackSampleRateHz = 25.0,
    this.minActivityLevel = 0.05,
    this.minPeriodicityScore = 0.4,
    this.maxPeakAgreementErrorSpm = 15.0,
    this.smoothingWindowSeconds = 5.0,
    this.smoothingAlpha = 0.2,
  })  : assert(windowSeconds >= 4.0 && windowSeconds <= 30.0),
        assert(
          reevaluationIntervalSeconds >= 0.5 &&
              reevaluationIntervalSeconds <= 5.0,
        ),
        assert(minCadenceSpm > 0 && maxCadenceSpm > minCadenceSpm),
        assert(bandpassLowHz > 0 && bandpassHighHz > bandpassLowHz),
        assert(preferredSampleRateHz > 0 && fallbackSampleRateHz > 0),
        assert(minActivityLevel >= 0 && minActivityLevel <= 1.0),
        assert(minPeriodicityScore >= 0 && minPeriodicityScore <= 1.0),
        assert(maxPeakAgreementErrorSpm > 0),
        assert(smoothingWindowSeconds > 0),
        assert(smoothingAlpha > 0 && smoothingAlpha <= 1.0);
}
