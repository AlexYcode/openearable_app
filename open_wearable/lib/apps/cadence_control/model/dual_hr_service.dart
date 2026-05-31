import 'dart:async';

import 'package:open_wearable/apps/cadence_control/model/heart_rate_reading.dart';
import 'package:open_wearable/apps/cadence_control/model/hr_source_policy.dart';
import 'package:open_wearable/apps/cadence_control/model/selected_heart_rate_reading.dart';

/// Manages dual HR streams and applies source selection logic with fallback.
class DualHrService {
  final DualHrServiceConfig config;

  // External streams
  final Stream<HeartRateReading> _openEarableHrStream;
  final Stream<HeartRateReading> _polarHrStream;

  // Internal state
  HeartRateReading? _lastOpenEarableReading;
  HeartRateReading? _lastPolarReading;
  HrSource _currentSource = HrSource.none;
  int _lastSourceSwitchTimeMs = 0;
  int _consecutiveValidReadingsOnCurrentSource = 0;

  // Output stream
  late StreamController<SelectedHeartRateReading> _selectedHrController;
  Stream<SelectedHeartRateReading>? _selectedHrStream;

  // Subscriptions
  StreamSubscription? _openEarableSubscription;
  StreamSubscription? _polarSubscription;

  DualHrService({
    required Stream<HeartRateReading> openEarableHrStream,
    required Stream<HeartRateReading> polarHrStream,
    DualHrServiceConfig? config,
  })  : _openEarableHrStream = openEarableHrStream,
        _polarHrStream = polarHrStream,
        config = config ?? const DualHrServiceConfig() {
    _selectedHrController = StreamController<SelectedHeartRateReading>();
    _initializeListeners();
  }

  /// Stream of selected HR readings with source selection logic applied.
  Stream<SelectedHeartRateReading> get selectedControllerHr {
    return _selectedHrStream ??
        (_selectedHrStream = _selectedHrController.stream.asBroadcastStream());
  }

  /// Stream of OpenEarable HR readings (raw, no selection).
  Stream<HeartRateReading> get openEarableHr => _openEarableHrStream;

  /// Stream of Polar HR readings (raw, no selection).
  Stream<HeartRateReading> get polarHr => _polarHrStream;

  void _initializeListeners() {
    _openEarableSubscription = _openEarableHrStream.listen((reading) {
      _lastOpenEarableReading = reading;
      _updateSelectedHr();
    });

    _polarSubscription = _polarHrStream.listen((reading) {
      _lastPolarReading = reading;
      _updateSelectedHr();
    });
  }

  void _updateSelectedHr() {
    final selected = _selectBestHrSource();
    if (!_selectedHrController.isClosed) {
      _selectedHrController.add(selected);
    }
  }

  SelectedHeartRateReading _selectBestHrSource() {
    final now = DateTime.now().millisecondsSinceEpoch;

    // Check which sources are eligible
    final openEarableEligible = _isOpenEarableEligible();
    final polarEligible = _isPolarEligible();

    // Apply source policy
    switch (config.policy) {
      case HrSourcePolicy.polarOnly:
        return _selectPolarOrHold(openEarableEligible, polarEligible, now);

      case HrSourcePolicy.openEarableOnly:
        return _selectOpenEarableOrHold(
          openEarableEligible,
          polarEligible,
          now,
        );

      case HrSourcePolicy.automaticPolarPreferred:
        if (polarEligible) {
          return _switchIfValid(HrSource.polar, now);
        } else if (openEarableEligible) {
          return _switchIfValid(HrSource.openEarable, now);
        } else {
          return _holdNoValidHr(openEarableEligible, polarEligible);
        }

      case HrSourcePolicy.automaticOpenEarablePreferred:
        if (openEarableEligible) {
          return _switchIfValid(HrSource.openEarable, now);
        } else if (polarEligible) {
          return _switchIfValid(HrSource.polar, now);
        } else {
          return _holdNoValidHr(openEarableEligible, polarEligible);
        }
    }
  }

  bool _isOpenEarableEligible() {
    if (_lastOpenEarableReading == null ||
        _lastOpenEarableReading?.beatsPerMinute == null) {
      return false;
    }

    // Check staleness
    final ageMs = _lastOpenEarableReading!.ageMilliseconds;
    if (ageMs > config.staleThresholdMs) {
      return false;
    }

    // Check quality
    if (!_lastOpenEarableReading!.isHighQuality) {
      return false;
    }

    return true;
  }

  bool _isPolarEligible() {
    if (_lastPolarReading == null ||
        _lastPolarReading?.beatsPerMinute == null) {
      return false;
    }

    // Check staleness
    final ageMs = _lastPolarReading!.ageMilliseconds;
    if (ageMs > config.staleThresholdMs) {
      return false;
    }

    return true;
  }

  SelectedHeartRateReading _switchIfValid(
    HrSource newSource,
    int nowMs,
  ) {
    final timeSinceLastSwitch = nowMs - _lastSourceSwitchTimeMs;

    // Check hysteresis conditions
    if (_currentSource == newSource) {
      _consecutiveValidReadingsOnCurrentSource++;
      return _createSelected(newSource, 'Continuing current source');
    }

    // If switching, check dwell time and consecutive readings
    if (timeSinceLastSwitch < config.minSourceDwellTimeMs) {
      final reason =
          'Staying on ${_currentSource.name} due to minimum dwell time';
      return _createSelected(_currentSource, reason);
    }

    if (_consecutiveValidReadingsOnCurrentSource <
        config.switchConsecutiveReadings) {
      final reason =
          'Not enough consecutive valid readings on new source ($_consecutiveValidReadingsOnCurrentSource/${config.switchConsecutiveReadings})';
      return _createSelected(_currentSource, reason);
    }

    // Switch source
    _currentSource = newSource;
    _lastSourceSwitchTimeMs = nowMs;
    _consecutiveValidReadingsOnCurrentSource = 1;

    return _createSelected(newSource, 'Switched to $newSource');
  }

  SelectedHeartRateReading _selectPolarOrHold(
    bool openEarableEligible,
    bool polarEligible,
    int nowMs,
  ) {
    if (polarEligible) {
      return _switchIfValid(HrSource.polar, nowMs);
    }
    return _holdNoValidHr(openEarableEligible, polarEligible);
  }

  SelectedHeartRateReading _selectOpenEarableOrHold(
    bool openEarableEligible,
    bool polarEligible,
    int nowMs,
  ) {
    if (openEarableEligible) {
      return _switchIfValid(HrSource.openEarable, nowMs);
    }
    return _holdNoValidHr(openEarableEligible, polarEligible);
  }

  SelectedHeartRateReading _createSelected(
    HrSource source,
    String reason,
  ) {
    final reading = source == HrSource.openEarable
        ? _lastOpenEarableReading
        : _lastPolarReading;

    final hrDiff = _calculateHrDifference();

    return SelectedHeartRateReading(
      source: source,
      reading: reading,
      reason: reason,
      openEarableReading: _lastOpenEarableReading,
      polarReading: _lastPolarReading,
      hrDifferenceBpm: hrDiff,
    );
  }

  SelectedHeartRateReading _holdNoValidHr(
    bool openEarableEligible,
    bool polarEligible,
  ) {
    _consecutiveValidReadingsOnCurrentSource = 0;

    final reason =
        'No valid HR: OpenEarable eligible=$openEarableEligible, Polar eligible=$polarEligible';

    return SelectedHeartRateReading.holdNoValidHr(
      reason: reason,
      openEarableReading: _lastOpenEarableReading,
      polarReading: _lastPolarReading,
    );
  }

  double? _calculateHrDifference() {
    if (_lastPolarReading?.beatsPerMinute == null ||
        _lastOpenEarableReading?.beatsPerMinute == null) {
      return null;
    }

    return _lastPolarReading!.beatsPerMinute! -
        _lastOpenEarableReading!.beatsPerMinute!;
  }

  void dispose() {
    _openEarableSubscription?.cancel();
    _polarSubscription?.cancel();
    _selectedHrController.close();
  }
}
