import 'dart:collection';
import 'dart:math';

import 'cadence_detector.dart';
import 'cadence_quality.dart';
import 'cadence_reading.dart';

class OptimizedEarableJerkCadenceDetector implements CadenceDetector {
  static const double _smoothingAlpha = 0.35;
  static const double _thresholdMadMultiplier = 3.5;
  static const double _minimumThreshold = 0.35;
  static const double _refractorySeconds = 0.22;
  static const double _artifactGyroThresholdRadPerSec = 3.0;
  static const double _artifactHoldSeconds = 0.45;
  static const double _absoluteMinCadenceSpm = 60.0;
  static const double _absoluteMaxCadenceSpm = 260.0;
  static const double _goodCadenceMinSpm = 125.0;
  static const double _goodCadenceMaxSpm = 215.0;
  static const double _usableCadenceMinSpm = 90.0;
  static const double _usableCadenceMaxSpm = 240.0;
  static const double _goodCvThreshold = 0.10;
  static const double _usableCvThreshold = 0.20;
  static const int _windowSeconds = 4;
  static const int _recentEventCapacity = 8;

  final double ticksPerSecond;

  final ListQueue<_ImuSampleState> _samples = ListQueue<_ImuSampleState>();
  final ListQueue<_JerkSampleState> _jerkSamples = ListQueue<_JerkSampleState>();
  final ListQueue<int> _acceptedEvents = ListQueue<int>();

  double? _lastSmoothedMagnitude;
  int? _lastSampleTimestamp;
  int? _lastAcceptedEventTimestamp;
  int? _artifactHoldUntilTimestamp;
  bool _artifactHoldActive = false;

  OptimizedEarableJerkCadenceDetector({
    required this.ticksPerSecond,
  }) : assert(ticksPerSecond > 0);

  @override
  void reset() {
    _samples.clear();
    _jerkSamples.clear();
    _acceptedEvents.clear();
    _lastSmoothedMagnitude = null;
    _lastSampleTimestamp = null;
    _lastAcceptedEventTimestamp = null;
    _artifactHoldUntilTimestamp = null;
    _artifactHoldActive = false;
  }

  @override
  CadenceReading? addSample(CadenceImuSample sample) {
    if (!sample.ax.isFinite || !sample.ay.isFinite || !sample.az.isFinite) {
      return _buildUnavailableReading(
        sample.timestamp,
        estimatedSampleRateHz: _estimateRecentSampleRateHz(),
      );
    }

    final accelMagnitude = sqrt(
      (sample.ax * sample.ax) + (sample.ay * sample.ay) + (sample.az * sample.az),
    );
    final sampleState = _ImuSampleState(
      timestamp: sample.timestamp,
    );
    _samples.add(sampleState);
    _pruneSamples(sample.timestamp);

    final gyroMagnitude = _gyroMagnitude(sample);
    if (gyroMagnitude != null && gyroMagnitude > _artifactGyroThresholdRadPerSec) {
      final holdUntil = sample.timestamp +
          (_artifactHoldSeconds * ticksPerSecond).round();
      final wasHoldingArtifact = _artifactHoldActive;
      _artifactHoldUntilTimestamp =
          max(_artifactHoldUntilTimestamp ?? sample.timestamp, holdUntil);
      _artifactHoldActive = true;
      if (!wasHoldingArtifact) {
        _acceptedEvents.clear();
        _jerkSamples.clear();
        _lastAcceptedEventTimestamp = null;
        _lastSmoothedMagnitude = null;
        _lastSampleTimestamp = null;
      }
    }

    final inArtifactHold = _artifactHoldUntilTimestamp != null &&
        sample.timestamp <= _artifactHoldUntilTimestamp!;
    if (!inArtifactHold) {
      _artifactHoldActive = false;
    }

    final jerk = _updateJerkState(sample.timestamp, accelMagnitude);
    if (!inArtifactHold) {
      _tryAcceptJerkPeak();
    }

    if (inArtifactHold) {
      return _buildReading(
        sample.timestamp,
        forcePoorQuality: true,
        estimatedSampleRateHz: _estimateRecentSampleRateHz(),
        currentJerk: jerk,
      );
    }

    if (_acceptedEvents.length < 2) {
      return _buildUnavailableReading(
        sample.timestamp,
        estimatedSampleRateHz: _estimateRecentSampleRateHz(),
        currentJerk: jerk,
      );
    }

    return _buildReading(
      sample.timestamp,
      estimatedSampleRateHz: _estimateRecentSampleRateHz(),
      currentJerk: jerk,
    );
  }

  double? _gyroMagnitude(CadenceImuSample sample) {
    final gx = sample.gx;
    final gy = sample.gy;
    final gz = sample.gz;
    if (gx == null || gy == null || gz == null) {
      return null;
    }
    if (!gx.isFinite || !gy.isFinite || !gz.isFinite) {
      return null;
    }
    return sqrt((gx * gx) + (gy * gy) + (gz * gz));
  }

  void _pruneSamples(int timestamp) {
    final cutoff = timestamp - (_windowSeconds * ticksPerSecond).round();
    while (_samples.isNotEmpty && _samples.first.timestamp < cutoff) {
      _samples.removeFirst();
    }
    while (_jerkSamples.isNotEmpty && _jerkSamples.first.timestamp < cutoff) {
      _jerkSamples.removeFirst();
    }

    final eventCutoff = timestamp - ((_windowSeconds + 1) * ticksPerSecond).round();
    while (_acceptedEvents.isNotEmpty && _acceptedEvents.first < eventCutoff) {
      _acceptedEvents.removeFirst();
    }
  }

  double? _updateJerkState(int timestamp, double accelMagnitude) {
    final previousMagnitude = _lastSmoothedMagnitude;
    final smoothedMagnitude = previousMagnitude == null
        ? accelMagnitude
        : (_smoothingAlpha * accelMagnitude) +
            ((1 - _smoothingAlpha) * previousMagnitude);

    _lastSmoothedMagnitude = smoothedMagnitude;

    final previousTimestamp = _lastSampleTimestamp;
    _lastSampleTimestamp = timestamp;
    if (previousMagnitude == null || previousTimestamp == null) {
      return null;
    }

    final deltaTicks = timestamp - previousTimestamp;
    if (deltaTicks <= 0) {
      return null;
    }
    final deltaSeconds = deltaTicks / ticksPerSecond;
    if (!deltaSeconds.isFinite || deltaSeconds <= 0) {
      return null;
    }

    final jerk = (smoothedMagnitude - previousMagnitude) / deltaSeconds;
    if (jerk.isFinite) {
      _jerkSamples.add(
        _JerkSampleState(timestamp: timestamp, jerk: jerk),
      );
      while (_jerkSamples.length > 32) {
        _jerkSamples.removeFirst();
      }
    }
    return jerk.isFinite ? jerk : null;
  }

  void _tryAcceptJerkPeak() {
    if (_jerkSamples.length < 3) {
      return;
    }

    final candidateIndex = _jerkSamples.length - 2;
    final previous = _jerkSamples.elementAt(candidateIndex - 1);
    final candidate = _jerkSamples.elementAt(candidateIndex);
    final next = _jerkSamples.last;

    if (!_isLocalMaximum(previous.jerk, candidate.jerk, next.jerk)) {
      return;
    }

    if (candidate.jerk <= 0) {
      return;
    }

    final threshold = _adaptiveThreshold();
    if (candidate.jerk <= threshold) {
      return;
    }

    final lastAccepted = _lastAcceptedEventTimestamp;
    if (lastAccepted != null) {
      final intervalSeconds =
          (candidate.timestamp - lastAccepted) / ticksPerSecond;
      if (intervalSeconds < _refractorySeconds) {
        return;
      }

      final cadenceSpm = 60.0 / intervalSeconds;
      if (cadenceSpm < _absoluteMinCadenceSpm ||
          cadenceSpm > _absoluteMaxCadenceSpm) {
        return;
      }
    }

    _acceptedEvents.add(candidate.timestamp);
    _lastAcceptedEventTimestamp = candidate.timestamp;
    while (_acceptedEvents.length > _recentEventCapacity) {
      _acceptedEvents.removeFirst();
    }
  }

  bool _isLocalMaximum(double previous, double current, double next) {
    return current > previous && current >= next;
  }

  double _adaptiveThreshold() {
    final absJerks = _jerkSamples
        .map((sample) => sample.jerk.abs())
        .where((value) => value.isFinite)
        .toList(growable: false);
    if (absJerks.isEmpty) {
      return _minimumThreshold;
    }

    final medianValue = _median(absJerks);
    final mad = _median(
      absJerks.map((value) => (value - medianValue).abs()).toList(growable: false),
    );
    final threshold = medianValue + (_thresholdMadMultiplier * mad);
    return max(_minimumThreshold, threshold);
  }

  CadenceReading _buildUnavailableReading(
    int timestamp, {
    required double estimatedSampleRateHz,
    double? currentJerk,
  }) {
    return CadenceReading.unavailable(
      receivedAt: DateTime.now(),
      sourceTimestamp: timestamp,
      estimatedSampleRateHz: estimatedSampleRateHz,
      periodicityScore: 0.0,
      peakAgreementErrorSpm: 999.0,
      signalActivityLevel: _signalActivityLevel(currentJerk),
    );
  }

  CadenceReading _buildReading(
    int timestamp, {
    required double estimatedSampleRateHz,
    double? currentJerk,
    bool forcePoorQuality = false,
  }) {
    final intervals = _acceptedIntervals();
    if (intervals.isEmpty) {
      return _buildUnavailableReading(
        timestamp,
        estimatedSampleRateHz: estimatedSampleRateHz,
        currentJerk: currentJerk,
      );
    }

    final medianIntervalSeconds = _median(intervals);
    if (!medianIntervalSeconds.isFinite || medianIntervalSeconds <= 0) {
      return _buildUnavailableReading(
        timestamp,
        estimatedSampleRateHz: estimatedSampleRateHz,
        currentJerk: currentJerk,
      );
    }

    final cadenceSpm = 60.0 / medianIntervalSeconds;
    final cv = _coefficientOfVariation(intervals);
    final robustSpread = _relativeMedianAbsDeviation(intervals);
    final spread = max(cv, robustSpread);
    final artifactActive = _artifactHoldUntilTimestamp != null &&
        timestamp <= _artifactHoldUntilTimestamp!;

    final quality = forcePoorQuality || artifactActive
        ? CadenceQuality.poor
        : _classifyQuality(
            cadenceSpm: cadenceSpm,
            eventCount: _acceptedEvents.length,
            spread: spread,
          );

    final periodicityScore = (1 - (spread / 0.20)).clamp(0.0, 1.0);
    final peakAgreementErrorSpm = cadenceSpm * spread;

    return CadenceReading(
      stepsPerMinute: cadenceSpm,
      quality: quality,
      receivedAt: DateTime.now(),
      sourceTimestamp: timestamp,
      estimatedSampleRateHz: estimatedSampleRateHz,
      periodicityScore: periodicityScore,
      peakAgreementErrorSpm: peakAgreementErrorSpm,
      signalActivityLevel: _signalActivityLevel(currentJerk),
    );
  }

  List<double> _acceptedIntervals() {
    if (_acceptedEvents.length < 2) {
      return const [];
    }
    final events = _acceptedEvents.toList(growable: false);
    final intervals = <double>[];
    for (var i = 1; i < events.length; i++) {
      final intervalSeconds = (events[i] - events[i - 1]) / ticksPerSecond;
      if (intervalSeconds.isFinite && intervalSeconds > 0) {
        intervals.add(intervalSeconds);
      }
    }
    return intervals;
  }

  CadenceQuality _classifyQuality({
    required double cadenceSpm,
    required int eventCount,
    required double spread,
  }) {
    if (eventCount < 3) {
      return CadenceQuality.unavailable;
    }

    if (!cadenceSpm.isFinite || cadenceSpm < _absoluteMinCadenceSpm || cadenceSpm > _absoluteMaxCadenceSpm) {
      return CadenceQuality.poor;
    }

    if (_artifactHoldActive) {
      return CadenceQuality.poor;
    }

    if (eventCount >= 5 &&
        cadenceSpm >= _goodCadenceMinSpm &&
        cadenceSpm <= _goodCadenceMaxSpm &&
        spread <= _goodCvThreshold) {
      return CadenceQuality.good;
    }

    if (eventCount >= 3 &&
        cadenceSpm >= _usableCadenceMinSpm &&
        cadenceSpm <= _usableCadenceMaxSpm &&
        spread <= _usableCvThreshold) {
      return CadenceQuality.fair;
    }

    return CadenceQuality.poor;
  }

  double _coefficientOfVariation(List<double> values) {
    if (values.length < 2) {
      return 0.0;
    }
    final meanValue = values.reduce((a, b) => a + b) / values.length;
    if (!meanValue.isFinite || meanValue <= 0) {
      return 0.0;
    }
    final variance = values
            .map((value) => pow(value - meanValue, 2).toDouble())
            .reduce((a, b) => a + b) /
        values.length;
    return sqrt(variance) / meanValue;
  }

  double _relativeMedianAbsDeviation(List<double> values) {
    if (values.length < 2) {
      return 0.0;
    }
    final medianValue = _median(values);
    if (!medianValue.isFinite || medianValue <= 0) {
      return 0.0;
    }
    final deviations = values
        .map((value) => (value - medianValue).abs())
        .toList(growable: false);
    final mad = _median(deviations);
    if (!mad.isFinite || mad <= 0) {
      return 0.0;
    }
    return mad / medianValue;
  }

  double _signalActivityLevel(double? currentJerk) {
    if (currentJerk == null || !currentJerk.isFinite) {
      return 0.0;
    }
    final threshold = _adaptiveThreshold();
    if (threshold <= 0) {
      return 0.0;
    }
    return (currentJerk.abs() / threshold).clamp(0.0, 1.0);
  }

  double _estimateRecentSampleRateHz() {
    if (_samples.length < 2) {
      return ticksPerSecond;
    }
    final timestamps = _samples.map((sample) => sample.timestamp).toList(growable: false);
    final intervals = <double>[];
    for (var i = 1; i < timestamps.length; i++) {
      final deltaTicks = timestamps[i] - timestamps[i - 1];
      if (deltaTicks > 0) {
        intervals.add(deltaTicks / ticksPerSecond);
      }
    }
    if (intervals.isEmpty) {
      return ticksPerSecond;
    }
    final medianIntervalSeconds = _median(intervals);
    if (!medianIntervalSeconds.isFinite || medianIntervalSeconds <= 0) {
      return ticksPerSecond;
    }
    return 1 / medianIntervalSeconds;
  }

  double _median(List<double> values) {
    if (values.isEmpty) {
      return 0.0;
    }
    final sorted = [...values]..sort();
    final middle = sorted.length ~/ 2;
    if (sorted.length.isOdd) {
      return sorted[middle];
    }
    return (sorted[middle - 1] + sorted[middle]) / 2.0;
  }
}

class _ImuSampleState {
  final int timestamp;

  const _ImuSampleState({
    required this.timestamp,
  });
}

class _JerkSampleState {
  final int timestamp;
  final double jerk;

  const _JerkSampleState({
    required this.timestamp,
    required this.jerk,
  });
}
