/// Policy for selecting HR source when both are available.
enum HrSourcePolicy {
  /// Prefer Polar, fall back to OpenEarable if stale or poor quality.
  automaticPolarPreferred,

  /// Prefer OpenEarable, fall back to Polar if stale or poor quality.
  automaticOpenEarablePreferred,

  /// Use only Polar HR.
  polarOnly,

  /// Use only OpenEarable HR.
  openEarableOnly,
}

/// Configuration for dual HR service behavior.
class DualHrServiceConfig {
  /// Policy for source selection.
  final HrSourcePolicy policy;

  /// Maximum age in milliseconds before a reading is considered stale.
  /// Default: 3000 (3 seconds).
  final int staleThresholdMs;

  /// Required consecutive valid readings before switching sources.
  /// Default: 3.
  final int switchConsecutiveReadings;

  /// Minimum dwell time in milliseconds on a source before switching.
  /// Default: 10000 (10 seconds).
  final int minSourceDwellTimeMs;

  const DualHrServiceConfig({
    this.policy = HrSourcePolicy.automaticPolarPreferred,
    this.staleThresholdMs = 3000,
    this.switchConsecutiveReadings = 3,
    this.minSourceDwellTimeMs = 10000,
  })  : assert(staleThresholdMs > 0),
        assert(switchConsecutiveReadings > 0),
        assert(minSourceDwellTimeMs >= 0);
}
