import 'dart:async';

import 'package:open_wearable/apps/cadence_control/model/heart_rate_reading.dart';
import 'package:open_wearable/apps/cadence_control/model/hr_source_policy.dart';
import 'package:open_wearable/apps/cadence_control/model/selected_heart_rate_reading.dart';
import 'package:open_wearable/apps/cadence_control/model/controller_hr_source_priority.dart';

/// Manages dual HR streams and applies source selection logic with fallback.
class DualHrService {
  final DualHrServiceConfig config;
  final ControllerHrSourcePriority priority;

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
    ControllerHrSourcePriority? priority,
  })  : _openEarableHrStream = openEarableHrStream,
        _polarHrStream = polarHrStream,
        config = config ?? const DualHrServiceConfig(),
        priority = priority ?? ControllerHrSourcePriority.polarFirst {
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

    // Apply configured priority semantics
    switch (priority) {
      case ControllerHrSourcePriority.polarOnly:
        return _selectPolarOrHold(openEarableEligible, polarEligible, now);

      case ControllerHrSourcePriority.openEarableOnly:
        return _selectOpenEarableOrHold(
          openEarableEligible,
          polarEligible,
          now,
        );

      case ControllerHrSourcePriority.polarFirst:
      case ControllerHrSourcePriority.bestAvailable:
        if (polarEligible) {
          return _switchIfValid(HrSource.polar, now);
        } else if (openEarableEligible) {
          return _switchIfValid(HrSource.openEarable, now);
        } else {
          return _holdNoValidHr(openEarableEligible, polarEligible);
        }

      case ControllerHrSourcePriority.openEarableFirst:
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

  bool _isSourceEligible(HrSource source) {
    switch (source) {
      case HrSource.polar:
        return _isPolarEligible();
      case HrSource.openEarable:
        return _isOpenEarableEligible();
      case HrSource.none:
        return false;
    }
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

    // If we don't currently have a source, allow immediate switch to first valid source.
    if (_currentSource == HrSource.none) {
      _currentSource = newSource;
      _lastSourceSwitchTimeMs = nowMs;
      _consecutiveValidReadingsOnCurrentSource = 1;
      return _createSelected(newSource, 'Switched to $newSource (initial)');
    }

    // If the current source became invalid, allow immediate switch to the new source.
    if (!_isSourceEligible(_currentSource)) {
      _currentSource = newSource;
      _lastSourceSwitchTimeMs = nowMs;
      _consecutiveValidReadingsOnCurrentSource = 1;
      return _createSelected(
        newSource,
        'Switched to $newSource because previous source became invalid',
      );
    }

    // If switching, check dwell time and consecutive readings
    // Allow polar to preempt when configured as polar-first preference.
    if (priority == ControllerHrSourcePriority.polarFirst &&
        newSource == HrSource.polar) {
      _currentSource = newSource;
      _lastSourceSwitchTimeMs = nowMs;
      _consecutiveValidReadingsOnCurrentSource = 1;
      return _createSelected(newSource, 'Switched to $newSource (polar-first)');
    }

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
    switch (source) {
      case HrSource.polar:
        final reading = _lastPolarReading;
        if (reading == null || reading.beatsPerMinute == null) {
          return _holdNoValidHr(_isOpenEarableEligible(), false);
        }
        return SelectedHeartRateReading.fromPolar(
          reading: reading,
          reason: reason,
          openEarableReading: _lastOpenEarableReading,
        );
      case HrSource.openEarable:
        final reading = _lastOpenEarableReading;
        if (reading == null || reading.beatsPerMinute == null) {
          return _holdNoValidHr(false, _isPolarEligible());
        }
        return SelectedHeartRateReading.fromOpenEarable(
          reading: reading,
          reason: reason,
          polarReading: _lastPolarReading,
        );
      case HrSource.none:
        return SelectedHeartRateReading.holdNoValidHr(
          reason: reason,
          openEarableReading: _lastOpenEarableReading,
          polarReading: _lastPolarReading,
        );
    }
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

  // HR difference calculation no longer needed here; factories compute it.

  void dispose() {
    _openEarableSubscription?.cancel();
    _polarSubscription?.cancel();
    _selectedHrController.close();
  }
}
