import 'trial_session_metadata.dart';

enum TrialAnalysisWindow { targetRun, wholeSession }

class TrialSessionDescriptor {
  final String directoryPath;
  final String participantId;
  final String sessionId;
  final String? condition;
  final DateTime startedAtUtc;
  final bool earlyStop;

  const TrialSessionDescriptor({
    required this.directoryPath,
    required this.participantId,
    required this.sessionId,
    required this.startedAtUtc,
    this.condition,
    this.earlyStop = false,
  });
}

class TrialAnalysisSample {
  final double elapsedSeconds;
  final String? phase;
  final double? targetHrLow;
  final double? targetHrHigh;
  final double? selectedHr;
  final double? openearableHr;
  final int? openearableHrAgeMs;
  final bool? openearableHrControllerEligible;
  final double? polarHr;
  final int? polarHrAgeMs;
  final bool? polarConnected;
  final String? selectedCadenceSource;
  final double? cadenceEarable;
  final String? cadenceEarableQuality;
  final double? cadencePolar;
  final String? cadencePolarQuality;

  const TrialAnalysisSample({
    required this.elapsedSeconds,
    this.phase,
    this.targetHrLow,
    this.targetHrHigh,
    this.selectedHr,
    this.openearableHr,
    this.openearableHrAgeMs,
    this.openearableHrControllerEligible,
    this.polarHr,
    this.polarHrAgeMs,
    this.polarConnected,
    this.selectedCadenceSource,
    this.cadenceEarable,
    this.cadenceEarableQuality,
    this.cadencePolar,
    this.cadencePolarQuality,
  });

  double? get selectedCadence {
    final source = selectedCadenceSource?.toLowerCase() ?? '';
    if (source.contains('polar')) return cadencePolar;
    if (source.contains('earable') || source.contains('open')) {
      return cadenceEarable;
    }
    return cadenceEarable ?? cadencePolar;
  }

  String? get selectedCadenceQuality {
    final source = selectedCadenceSource?.toLowerCase() ?? '';
    if (source.contains('polar')) return cadencePolarQuality;
    if (source.contains('earable') || source.contains('open')) {
      return cadenceEarableQuality;
    }
    return cadenceEarable != null ? cadenceEarableQuality : cadencePolarQuality;
  }
}

class TrialMetricStatistics {
  final double? minimum;
  final double? maximum;
  final double? mean;
  final int validCount;
  final int excludedCount;
  final double? rawMinimum;
  final double? rawMaximum;

  const TrialMetricStatistics({
    this.minimum,
    this.maximum,
    this.mean,
    required this.validCount,
    required this.excludedCount,
    this.rawMinimum,
    this.rawMaximum,
  });

  bool get hasUsableData => validCount > 0;
}

class TrialSessionMetrics {
  final TrialMetricStatistics selectedHr;
  final TrialMetricStatistics openearableHr;
  final TrialMetricStatistics polarHr;
  final TrialMetricStatistics selectedCadence;
  final TrialMetricStatistics openearableCadence;
  final TrialMetricStatistics polarCadence;

  const TrialSessionMetrics({
    required this.selectedHr,
    required this.openearableHr,
    required this.polarHr,
    required this.selectedCadence,
    required this.openearableCadence,
    required this.polarCadence,
  });
}

class TrialSessionAnalysis {
  final TrialSessionDescriptor descriptor;
  final TrialSessionMetadata metadata;
  final List<TrialAnalysisSample> samples;
  final TrialSessionMetrics targetRunMetrics;
  final TrialSessionMetrics wholeSessionMetrics;
  final Map<String, double> phaseDurationsSeconds;
  final List<String> warnings;

  const TrialSessionAnalysis({
    required this.descriptor,
    required this.metadata,
    required this.samples,
    required this.targetRunMetrics,
    required this.wholeSessionMetrics,
    required this.phaseDurationsSeconds,
    this.warnings = const [],
  });

  double get durationSeconds {
    if (samples.isEmpty) return 0;
    if (samples.length == 1) return 1;
    final intervals = <double>[];
    for (var index = 1; index < samples.length; index++) {
      final interval =
          samples[index].elapsedSeconds - samples[index - 1].elapsedSeconds;
      if (interval > 0 && interval.isFinite) intervals.add(interval);
    }
    final sampleInterval =
        intervals.isEmpty ? 1.0 : intervals.reduce((a, b) => a < b ? a : b);
    return samples.last.elapsedSeconds + sampleInterval;
  }

  double? get recordedTargetLow => samples
      .where((sample) => sample.targetHrLow != null)
      .firstOrNull
      ?.targetHrLow;

  double? get recordedTargetHigh => samples
      .where((sample) => sample.targetHrHigh != null)
      .firstOrNull
      ?.targetHrHigh;
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
