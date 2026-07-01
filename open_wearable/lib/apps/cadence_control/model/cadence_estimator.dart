import 'dart:collection';
import 'dart:math';

import 'package:open_wearable/apps/cadence_control/model/cadence_estimator_config.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_detector.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_quality.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_reading.dart';
import 'package:open_wearable/apps/cadence_control/model/band_pass_filter.dart';
import 'package:open_wearable/apps/cadence_control/model/high_pass_filter.dart';

class _AccelSample {
  final int timestamp;
  final double magnitude;

  const _AccelSample({required this.timestamp, required this.magnitude});
}

/// Estimates cadence (steps per minute) from accelerometer magnitude.
/// Uses rolling window with band-pass filtering, autocorrelation, and peak detection.
class CadenceEstimator implements CadenceDetector {
  final CadenceEstimatorConfig config;
  final double ticksPerSecond;

  // Filters
  late HighPassFilter _highPassFilter;
  late BandPassFilter _bandPassFilter;
  late double _lastFilterSampleRate;

  // Buffers
  final ListQueue<_AccelSample> _buffer = ListQueue<_AccelSample>();
  final ListQueue<double?> _recentCadenceEstimates = ListQueue<double?>();

  // Evaluation gating
  int _lastEvaluationTimestamp = 0;

  // Smoothing state
  double _lastSmoothedCadence = 0.0;

  CadenceEstimator({
    required this.config,
    required this.ticksPerSecond,
  }) {
    reset();
  }

  void _initializeFilters(double sampleRateHz) {
    _highPassFilter = HighPassFilter(
      sampleFreq: sampleRateHz,
      cutoffFreq: 0.3,
    );
    _bandPassFilter = BandPassFilter(
      sampleFreq: sampleRateHz,
      lowCut: config.bandpassLowHz,
      highCut: config.bandpassHighHz,
    );
    _lastFilterSampleRate = sampleRateHz;
  }

  /// Rebuild filters if sample rate deviates significantly (>10% hysteresis).
  void _updateFiltersIfNeeded(double estimatedSampleRate) {
    final deviation = (estimatedSampleRate - _lastFilterSampleRate).abs() /
        _lastFilterSampleRate;
    if (deviation > 0.1) {
      _initializeFilters(estimatedSampleRate);
    }
  }

  /// Process an accelerometer sample and return a cadence reading if reevaluation period elapsed.
  /// Returns null if insufficient time has passed since last reevaluation.
  CadenceReading? processAccelerometerSample({
    required int timestamp,
    required double x,
    required double y,
    required double z,
  }) {
    return addSample(
      CadenceImuSample(
        timestamp: timestamp,
        ax: x,
        ay: y,
        az: z,
      ),
    );
  }

  @override
  CadenceReading? addSample(CadenceImuSample sample) {
    final magnitude = sqrt(
      (sample.ax * sample.ax) + (sample.ay * sample.ay) + (sample.az * sample.az),
    );

    final bufferedSample = _AccelSample(
      timestamp: sample.timestamp,
      magnitude: magnitude,
    );
    _buffer.add(bufferedSample);

    // Remove samples outside the analysis window.
    final windowTicksDuration = config.windowSeconds * ticksPerSecond;
    while (_buffer.isNotEmpty &&
        _buffer.first.timestamp < sample.timestamp - windowTicksDuration) {
      _buffer.removeFirst();
    }

    // Check if we should reevaluate.
    final reevaluationTicks =
        config.reevaluationIntervalSeconds * ticksPerSecond;
    if (_buffer.length < 2) {
      return null; // Not enough data.
    }

    final timeSinceLastEvaluation = sample.timestamp - _lastEvaluationTimestamp;
    if (timeSinceLastEvaluation < reevaluationTicks) {
      return null; // Not time to reevaluate yet.
    }

    _lastEvaluationTimestamp = sample.timestamp;
    return _estimateCadence(sample.timestamp);
  }

  @override
  void reset() {
    final estimatedSampleRate = max(
      config.fallbackSampleRateHz,
      config.preferredSampleRateHz,
    );
    _buffer.clear();
    _recentCadenceEstimates.clear();
    _lastEvaluationTimestamp = 0;
    _lastSmoothedCadence = 0.0;
    _lastFilterSampleRate = estimatedSampleRate;
    _initializeFilters(estimatedSampleRate);
  }

  CadenceReading _estimateCadence(int timestamp) {
    if (_buffer.length < 8) {
      return CadenceReading.unavailable(
        receivedAt: DateTime.now(),
        sourceTimestamp: timestamp,
      );
    }

    final magnitudes = _buffer.map((s) => s.magnitude).toList(growable: false);
    final estimatedSampleRate =
        _estimateSampleRate(magnitudes.length, timestamp);

    // Rebuild filters if sample rate has changed significantly (with hysteresis)
    _updateFiltersIfNeeded(estimatedSampleRate);

    // High-pass to remove gravity and drift
    final highPassed = magnitudes
        .map((m) => _highPassFilter.filter(m))
        .toList(growable: false);

    // Calculate activity level
    final activityLevel = _estimateActivityLevel(highPassed);
    if (activityLevel < config.minActivityLevel) {
      return CadenceReading.unavailable(
        receivedAt: DateTime.now(),
        sourceTimestamp: timestamp,
        signalActivityLevel: activityLevel,
      );
    }

    // Band-pass filter for cadence band
    final bandPassed = highPassed
        .map((v) => _bandPassFilter.filter(v))
        .toList(growable: false);

    // Autocorrelation for periodicity
    final autocorrResult =
        _computeAutocorrelation(bandPassed, estimatedSampleRate);
    final periodicityScore = autocorrResult.peakScore;
    final autocorrCadenceSpm = autocorrResult.cadenceSpm;

    if (periodicityScore < config.minPeriodicityScore) {
      return CadenceReading.unavailable(
        receivedAt: DateTime.now(),
        sourceTimestamp: timestamp,
        estimatedSampleRateHz: estimatedSampleRate,
        periodicityScore: periodicityScore,
        signalActivityLevel: activityLevel,
      );
    }

    // Peak-based cadence
    final peakCadenceSpm =
        _estimateCadenceFromPeaks(bandPassed, estimatedSampleRate);

    // Check agreement
    double peakAgreementError = 999.0;
    if (peakCadenceSpm != null && autocorrCadenceSpm != null) {
      peakAgreementError = (autocorrCadenceSpm - peakCadenceSpm).abs();
    }

    // Determine raw cadence estimate
    double? rawCadenceSpm;
    if (autocorrCadenceSpm != null) {
      rawCadenceSpm = autocorrCadenceSpm;
    } else if (peakCadenceSpm != null) {
      rawCadenceSpm = peakCadenceSpm;
    }

    if (rawCadenceSpm == null) {
      return CadenceReading.unavailable(
        receivedAt: DateTime.now(),
        sourceTimestamp: timestamp,
        estimatedSampleRateHz: estimatedSampleRate,
        periodicityScore: periodicityScore,
        peakAgreementErrorSpm: peakAgreementError,
        signalActivityLevel: activityLevel,
      );
    }

    // Validate range
    if (rawCadenceSpm < config.minCadenceSpm ||
        rawCadenceSpm > config.maxCadenceSpm) {
      return CadenceReading.unavailable(
        receivedAt: DateTime.now(),
        sourceTimestamp: timestamp,
        estimatedSampleRateHz: estimatedSampleRate,
        periodicityScore: periodicityScore,
        peakAgreementErrorSpm: peakAgreementError,
        signalActivityLevel: activityLevel,
      );
    }

    // Smooth the estimate
    final smoothedCadence = _smoothCadence(rawCadenceSpm);

    // Determine quality
    final quality = _classifyQuality(
      periodicityScore,
      peakAgreementError,
      activityLevel,
    );

    return CadenceReading(
      stepsPerMinute: smoothedCadence,
      quality: quality,
      receivedAt: DateTime.now(),
      sourceTimestamp: timestamp,
      estimatedSampleRateHz: estimatedSampleRate,
      periodicityScore: periodicityScore,
      peakAgreementErrorSpm: peakAgreementError,
      signalActivityLevel: activityLevel,
    );
  }

  double _estimateSampleRate(int sampleCount, int latestTimestamp) {
    if (_buffer.length < 2) {
      return config.preferredSampleRateHz;
    }
    final durationTicks =
        (_buffer.last.timestamp - _buffer.first.timestamp).toDouble();
    if (durationTicks <= 0) {
      return config.preferredSampleRateHz;
    }
    final estimated = ((sampleCount - 1) * ticksPerSecond) / durationTicks;
    if (!estimated.isFinite || estimated < 10 || estimated > 200) {
      return config.preferredSampleRateHz;
    }
    return estimated;
  }

  double _estimateActivityLevel(List<double> signal) {
    if (signal.isEmpty) return 0.0;
    final rms = sqrt(
      signal.map((v) => v * v).reduce((a, b) => a + b) / signal.length,
    );
    return min(1.0, rms / 2.0); // Normalize to [0, 1]
  }

  ({double? cadenceSpm, double peakScore}) _computeAutocorrelation(
    List<double> signal,
    double sampleRateHz,
  ) {
    if (signal.length < 8) {
      return (cadenceSpm: null, peakScore: 0.0);
    }

    // Normalize signal
    final mean = signal.reduce((a, b) => a + b) / signal.length;
    final centered = signal.map((v) => v - mean).toList(growable: false);
    final variance =
        centered.map((v) => v * v).reduce((a, b) => a + b) / centered.length;
    if (!variance.isFinite || variance < 1e-9) {
      return (cadenceSpm: null, peakScore: 0.0);
    }

    final std = sqrt(variance);
    final normalized = centered.map((v) => v / std).toList(growable: false);

    // Compute autocorrelation for lag range corresponding to 50-230 SPM
    final minLagSamples = max(
      1,
      (sampleRateHz / (config.maxCadenceSpm / 60.0)).toInt(),
    );
    final maxLagSamples = max(
      minLagSamples + 1,
      (sampleRateHz / (config.minCadenceSpm / 60.0)).toInt(),
    );

    double bestAutocorr = -2.0;
    int bestLag = 0;

    for (var lag = minLagSamples;
        lag <= maxLagSamples && lag < signal.length;
        lag++) {
      var sum = 0.0;
      for (var i = 0; i + lag < signal.length; i++) {
        sum += normalized[i] * normalized[i + lag];
      }
      final autocorr = sum / (signal.length - lag);
      if (autocorr > bestAutocorr) {
        bestAutocorr = autocorr;
        bestLag = lag;
      }
    }

    if (bestLag == 0 || bestAutocorr < 0.1) {
      return (cadenceSpm: null, peakScore: bestAutocorr.clamp(0.0, 1.0));
    }

    final cadenceSpm = (60.0 * sampleRateHz) / bestLag;
    return (
      cadenceSpm: cadenceSpm,
      peakScore: bestAutocorr.clamp(0.0, 1.0),
    );
  }

  double? _estimateCadenceFromPeaks(List<double> signal, double sampleRateHz) {
    if (signal.length < 8) return null;

    final peaks = <int>[];
    for (var i = 1; i < signal.length - 1; i++) {
      if (signal[i] > signal[i - 1] && signal[i] >= signal[i + 1]) {
        peaks.add(i);
      }
    }

    if (peaks.length < 2) return null;

    final intervals = <double>[];
    for (var i = 1; i < peaks.length; i++) {
      final intervalSamples = (peaks[i] - peaks[i - 1]).toDouble();
      final intervalSeconds = intervalSamples / sampleRateHz;
      if (intervalSeconds > 0.2 && intervalSeconds < 2.0) {
        intervals.add(intervalSeconds);
      }
    }

    if (intervals.isEmpty) return null;

    intervals.sort();
    final medianInterval = intervals[intervals.length ~/ 2];
    final cadenceSpm = 60.0 / medianInterval;

    if (!cadenceSpm.isFinite) return null;
    if (cadenceSpm < 30 || cadenceSpm > 300) return null;

    return cadenceSpm;
  }

  double _smoothCadence(double rawCadence) {
    _recentCadenceEstimates.add(rawCadence);

    final maxCount = max(
      1,
      (config.smoothingWindowSeconds / (config.reevaluationIntervalSeconds))
          .toInt(),
    );
    while (_recentCadenceEstimates.length > maxCount) {
      _recentCadenceEstimates.removeFirst();
    }

    // Median
    final sorted = [..._recentCadenceEstimates].cast<double>()..sort();
    final medianCadence = sorted[sorted.length ~/ 2];

    // EMA
    _lastSmoothedCadence =
        (_lastSmoothedCadence * (1.0 - config.smoothingAlpha)) +
            (medianCadence * config.smoothingAlpha);

    return _lastSmoothedCadence;
  }

  CadenceQuality _classifyQuality(
    double periodicityScore,
    double peakAgreementError,
    double activityLevel,
  ) {
    if (periodicityScore < 0.4) return CadenceQuality.poor;
    if (peakAgreementError > config.maxPeakAgreementErrorSpm * 2) {
      return CadenceQuality.poor;
    }
    if (peakAgreementError > config.maxPeakAgreementErrorSpm) {
      return CadenceQuality.fair;
    }
    if (periodicityScore > 0.7 && activityLevel > 0.2) {
      return CadenceQuality.good;
    }
    return CadenceQuality.fair;
  }
}
