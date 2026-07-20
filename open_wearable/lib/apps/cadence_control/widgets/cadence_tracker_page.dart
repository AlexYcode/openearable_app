import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_platform_widgets/flutter_platform_widgets.dart';
import 'package:open_earable_flutter/open_earable_flutter.dart';
import 'package:open_wearable/apps/cadence_control/model/dual_hr_service.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_detector.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_detector_mode.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_estimator.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_estimator_config.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_quality.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_reading.dart';
import 'package:open_wearable/apps/cadence_control/model/heart_rate_reading.dart';
import 'package:open_wearable/apps/cadence_control/model/audio_controller.dart';
import 'package:open_wearable/apps/cadence_control/model/audio_playback_service.dart';
import 'package:open_wearable/apps/cadence_control/model/audio_track.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_audio_settings.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_media_handler.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_profile_settings.dart';
import 'package:open_wearable/apps/cadence_control/model/earable_button_control_policy.dart';
import 'package:open_wearable/apps/cadence_control/model/heart_rate_zone.dart';
import 'package:open_wearable/apps/cadence_control/model/metronome_controller.dart';
import 'package:open_wearable/apps/cadence_control/model/ppg_filter.dart';
import 'package:open_wearable/apps/cadence_control/model/optimized_earable_jerk_cadence_detector.dart';
import 'package:open_wearable/apps/cadence_control/model/selected_heart_rate_reading.dart';
import 'package:open_wearable/apps/cadence_control/widgets/cadence_settings_page.dart';
import 'package:open_wearable/apps/cadence_control/widgets/rowling_chart.dart';
import 'package:open_wearable/apps/cadence_control/widgets/session_analysis_page.dart';
import 'package:open_wearable/models/wearable_display_group.dart';
import 'package:open_wearable/view_models/sensor_configuration_provider.dart';
import 'package:open_wearable/widgets/devices/devices_page.dart';
import 'package:provider/provider.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'run_session_card.dart';
import 'package:open_wearable/apps/cadence_control/model/run_session_controller.dart';
import 'package:open_wearable/apps/cadence_control/model/run_session_config.dart';
import 'package:open_wearable/apps/cadence_control/model/session_cue_service.dart';
import 'package:open_wearable/apps/cadence_control/model/adaptive_tempo_controller.dart';
import 'package:open_wearable/apps/cadence_control/model/adaptive_tempo_config.dart';
import 'package:open_wearable/apps/cadence_control/model/adaptive_tempo_input.dart';
import 'package:open_wearable/apps/cadence_control/model/adaptive_tempo_decision.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_participant_ref.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_session_id.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_session_metadata.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_derived_timeline_sample.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_adaptation_event.dart';
import 'package:open_wearable/apps/cadence_control/model/interview_audio_recorder.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_recorder_service.dart';
import 'package:open_wearable/apps/cadence_control/model/record_interview_audio_recorder.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_recording_state.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_external_questionnaire_status.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_interview_audio_metadata.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_metronome_event.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_feedback.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_feedback_mode.dart';

class CadenceControlPage extends StatefulWidget {
  final Wearable wearable;
  final Wearable? polarCompanionWearable;
  final Sensor? ppgSensor;
  final Sensor? accelerometerSensor;
  final Sensor? gyroscopeSensor;
  final Sensor? opticalTemperatureSensor;

  const CadenceControlPage({
    super.key,
    required this.wearable,
    this.polarCompanionWearable,
    this.ppgSensor,
    this.accelerometerSensor,
    this.gyroscopeSensor,
    this.opticalTemperatureSensor,
  });

  @override
  State<CadenceControlPage> createState() => _CadenceControlPageState();
}

class _CadenceControlPageState extends State<CadenceControlPage> {
  PpgFilter? _ppgFilter;
  Stream<(int, double)>? _displayPpgSignalStream;
  Stream<double?>? _heartRateStream;
  Stream<PpgSignalQuality>? _signalQualityStream;
  Stream<SelectedHeartRateReading>? _selectedHeartRateStream;
  Stream<CadenceReading>? _cadenceReadingStream;
  SensorConfigurationProvider? _sensorConfigProvider;
  DualHrService? _dualHrService;
  StreamController<CadenceReading>? _cadenceReadingController;
  StreamSubscription<PpgMotionSample>? _cadenceMotionSubscription;
  StreamSubscription<PpgMotionSample>? _cadenceGyroSubscription;
  CadenceDetector? _cadenceDetector;
  Stream<PpgMotionSample>? _cadenceAccelerometerStream;
  Stream<PpgMotionSample>? _cadenceGyroscopeStream;
  CadenceProfileSettings _settings = const CadenceProfileSettings.defaults();
  AudioController? _audioController;
  StreamSubscription<AudioTrack?>? _audioTrackSubscription;
  StreamSubscription<double>? _audioSpeedSubscription;
  StreamSubscription<int>? _audioEffectiveBpmSubscription;
  StreamSubscription<AudioPlaybackState>? _audioStateSubscription;
  StreamSubscription<ButtonEvent>? _earableButtonSubscription;
  final EarableButtonEdgeFilter _earableButtonEdgeFilter =
      EarableButtonEdgeFilter();
  AudioTrack? _currentAudioTrack;
  double _audioPlaybackSpeed = 1.0;
  int _audioEffectiveBpm = 0;
  AudioPlaybackState _audioPlaybackState = AudioPlaybackState.idle;
  MetronomeController? _metronomeController;
  StreamSubscription<MetronomeTickEvent>? _metronomeTickSubscription;
  StreamSubscription<bool>? _metronomePlayingSubscription;
  int _metronomeBpm = 120;
  bool _metronomePlaying = false;
  Timer? _earableButtonClickTimer;
  int _earableButtonPendingClicks = 0;
  // adaptive controller state
  AdaptiveTempoController? _adaptiveController;
  AdaptiveTempoDecision? _lastAdaptiveDecision;
  StreamSubscription<double?>? _openEarableHrSubscription;
  StreamSubscription<SelectedHeartRateReading?>? _selectedHrSubscription;
  StreamSubscription<CadenceReading?>? _cadenceSubscription;
  StreamSubscription<RunSessionStateSnapshot>? _runSessionStateSub;
  double? _latestSelectedHrBpm;
  double? _latestOpenEarableHrBpm;
  bool _latestSelectedHrValid = false;
  SelectedHeartRateReading? _latestSelectedHeartRateReading;
  double? _latestMeasuredCadenceSpm;
  CadenceQuality? _latestCadenceQuality;
  String? _latestCadenceDetectorLabel;
  // Reduce selected-HR spam by only logging when something meaningful changes.
  String? _lastSelectedHrDebugLine;
  RunSessionPhase? _lastAdaptivePhase;
  int? _lastRecordedEpochSecond;
  int _trialSessionSequenceNumber = 1;
  TrialParticipantRef? _trialParticipantRef;
  TrialRecorderService? _trialRecorder;
  TrialExternalQuestionnaireStatus? _trialExternalQuestionnaireStatus;
  TrialFeedback? _trialFeedback;
  int? _restingHeartRateSnapshotBpm;
  String? _restingHeartRateSnapshotSource;
  DateTime? _restingHeartRateSnapshotAtUtc;
  InterviewAudioRecorder? _interviewAudioRecorder;
  StreamSubscription<TrialInterviewAudioMetadata>? _interviewAudioSub;
  TrialInterviewAudioMetadata? _trialInterviewAudioMetadata;
  bool _interviewAudioConsentConfirmed = false;
  Stream<PpgOpticalSample>? _trialOpenEarablePpgStream;
  Stream<PpgMotionSample>? _trialOpenEarableAccelerometerStream;
  Stream<PpgMotionSample>? _trialOpenEarableGyroscopeStream;
  Stream<HeartRateReading>? _trialPolarHeartRateStream;
  StreamSubscription<PpgOpticalSample>? _trialOpenEarablePpgSubscription;
  StreamSubscription<PpgMotionSample>?
      _trialOpenEarableAccelerometerSubscription;
  StreamSubscription<PpgMotionSample>? _trialOpenEarableGyroscopeSubscription;
  StreamSubscription<HeartRateReading>? _trialPolarHeartRateSubscription;
  final bool _trialRecordingEnabled = true;
  // Run session components (Cycle 5B)
  RunSessionController? _runSessionController;
  SessionCueService? _sessionCueService;
  Timer? _runSessionTicker;
  bool _debugSessionMode = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _initializePipeline();
      unawaited(_initializeAudioPlayback());
      // initialize run session controller and tick
      _createRunSessionController(_debugSessionMode);
    });
  }

  RunSessionConfig _productionRunSessionConfig() {
    return RunSessionConfig(
      condition: _settings.sessionCondition,
      warmupDuration: Duration(seconds: _settings.sessionWarmupDurationSeconds),
      targetRunDuration:
          Duration(seconds: _settings.sessionTargetRunDurationSeconds),
      minimumCooldownGuidanceDuration:
          Duration(seconds: _settings.sessionCooldownGuidanceSeconds),
      musicDuringWarmup: _settings.sessionMusicDuringWarmup,
      musicDuringCooldown: _settings.sessionMusicDuringCooldown,
    );
  }

  RunSessionConfig _debugRunSessionConfig() {
    return const RunSessionConfig(
      condition: StudyCondition.fixedAudio,
      warmupDuration: Duration(seconds: 10),
      countdownDuration: Duration(seconds: 5),
      targetRunDuration: Duration(seconds: 20),
      minimumCooldownGuidanceDuration: Duration(seconds: 10),
      musicDuringWarmup: false,
      musicDuringCooldown: false,
    );
  }

  void _createRunSessionController(bool debug) {
    // Dispose existing controller/ticker safely
    _runSessionTicker?.cancel();
    _runSessionController?.dispose();

    // Dispose previous cue service if present.
    _sessionCueService?.dispose();
    _sessionCueService = AssetSessionCueService();

    final config =
        debug ? _debugRunSessionConfig() : _productionRunSessionConfig();

    _runSessionController = RunSessionController(config: config);
    _runSessionTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      _runSessionController?.tickOneSecond();
    });
    // create adaptive controller from settings
    _adaptiveController?.reset();
    _adaptiveController =
        AdaptiveTempoController(config: _buildAdaptiveConfigFromSettings());
    // subscribe to selected HR and cadence updates
    unawaited(_selectedHrSubscription?.cancel());
    unawaited(_cadenceSubscription?.cancel());
    _selectedHrSubscription = _selectedHeartRateStream?.listen((reading) {
      // stream provides a non-null SelectedHeartRateReading
      _latestSelectedHeartRateReading = reading;
      _latestSelectedHrBpm = reading.beatsPerMinute;
      _latestSelectedHrValid = reading.isControllerEligible;
      final line =
          '[cadence selected hr] source=${reading.source.name}; bpm=${reading.beatsPerMinute?.toStringAsFixed(1) ?? 'null'}; eligible=${reading.isControllerEligible}; reason=${reading.reason}; open=${reading.openEarableReading?.beatsPerMinute?.toStringAsFixed(1) ?? 'null'}; polar=${reading.polarReading?.beatsPerMinute?.toStringAsFixed(1) ?? 'null'}';
      if (line != _lastSelectedHrDebugLine) {
        debugPrint(line);
        _lastSelectedHrDebugLine = line;
      }
    });
    _cadenceSubscription = _cadenceReadingStream?.listen((cr) {
      // stream provides a non-null CadenceReading
      _latestMeasuredCadenceSpm = cr.stepsPerMinute;
      _latestCadenceQuality = cr.quality;
    });
    // subscribe to run session state to drive controller decisions
    unawaited(_runSessionStateSub?.cancel());
    _runSessionStateSub =
        _runSessionController?.stateStream.listen(_onRunSessionSnapshot);
    if (mounted) setState(() {});
  }

  CadenceDetector _createCadenceDetector(double ticksPerSecond) {
    return switch (_settings.cadenceDetectorMode) {
      CadenceDetectorMode.legacy => CadenceEstimator(
          config: const CadenceEstimatorConfig(),
          ticksPerSecond: ticksPerSecond,
        ),
      CadenceDetectorMode.optimizedEarableJerk =>
        OptimizedEarableJerkCadenceDetector(
          ticksPerSecond: ticksPerSecond,
        ),
    };
  }

  void _clearCadenceState() {
    unawaited(_cadenceMotionSubscription?.cancel());
    unawaited(_cadenceGyroSubscription?.cancel());
    unawaited(_cadenceSubscription?.cancel());
    unawaited(_cadenceReadingController?.close());
    _cadenceMotionSubscription = null;
    _cadenceGyroSubscription = null;
    _cadenceSubscription = null;
    _cadenceReadingController = null;
    _cadenceReadingStream = null;
    _cadenceDetector?.reset();
    _cadenceDetector = null;
    _latestMeasuredCadenceSpm = null;
    _latestCadenceQuality = null;
    _latestCadenceDetectorLabel = null;
  }

  void _configureCadencePipeline() {
    final accelerometerSensor = widget.accelerometerSensor;
    final accelerometerStream = _cadenceAccelerometerStream;
    if (accelerometerSensor == null || accelerometerStream == null) {
      _clearCadenceState();
      if (mounted) setState(() {});
      return;
    }

    _clearCadenceState();

    final ticksPerSecond =
        pow(10, -accelerometerSensor.timestampExponent).toDouble();
    final detector = _createCadenceDetector(ticksPerSecond);
    _cadenceDetector = detector;
    _latestCadenceDetectorLabel = _settings.cadenceDetectorMode.label;

    final cadenceReadingController =
        StreamController<CadenceReading>.broadcast();
    PpgMotionSample? latestGyroSample;
    DateTime? latestGyroReceivedAt;
    final gyroScaleToRadPerSecond =
        _gyroScaleToRadPerSecond(widget.gyroscopeSensor);

    if (widget.gyroscopeSensor != null && _cadenceGyroscopeStream != null) {
    if (widget.gyroscopeSensor != null && _cadenceGyroscopeStream != null) {
      _cadenceGyroSubscription = _cadenceGyroscopeStream!.listen((sample) {
        latestGyroSample = sample;
        latestGyroReceivedAt = DateTime.now();
      });
    }

    // ignore: cancel_subscriptions
    _cadenceMotionSubscription = accelerometerStream.listen((sample) {
      final gyroSample = latestGyroSample;
      final gyroReceivedAt = latestGyroReceivedAt;
      final gyroIsFresh = gyroSample != null &&
          gyroReceivedAt != null &&
          DateTime.now().difference(gyroReceivedAt) <=
              const Duration(milliseconds: 250);
      final reading = detector.addSample(
        CadenceImuSample(
          timestamp: sample.timestamp,
          ax: sample.x,
          ay: sample.y,
          az: sample.z,
          gx: gyroIsFresh ? gyroSample.x * gyroScaleToRadPerSecond : null,
          gy: gyroIsFresh ? gyroSample.y * gyroScaleToRadPerSecond : null,
          gz: gyroIsFresh ? gyroSample.z * gyroScaleToRadPerSecond : null,
        ),
      );
      if (reading != null && !cadenceReadingController.isClosed) {
        cadenceReadingController.add(reading);
      }
    });

    _cadenceReadingController = cadenceReadingController;
    _cadenceReadingStream = cadenceReadingController.stream.asBroadcastStream();
    unawaited(_cadenceSubscription?.cancel());
    _cadenceSubscription = _cadenceReadingStream?.listen((cr) {
      _latestMeasuredCadenceSpm = cr.stepsPerMinute;
      _latestCadenceQuality = cr.quality;
    });
    if (mounted) setState(() {});
  }}

  double _gyroScaleToRadPerSecond(Sensor? sensor) {
    if (sensor == null) {
      return 1.0;
    }
    final units = sensor.axisUnits.join(' ').toLowerCase();
    if (units.contains('10^2')) {
      return 0.01;
    }
    if (units.contains('deg') ||
        units.contains('dps') ||
        units.contains('\u00b0')) {
      return pi / 180.0;
    }
    return 1.0;
  }

  AdaptiveTempoConfig _buildAdaptiveConfigFromSettings() {
    final s = _settings;
    return AdaptiveTempoConfig(
      method: s.adaptiveControlMethod,
      hrSmoothingWindow: Duration(seconds: s.hrSmoothingWindowSeconds),
      hrTrendWindow: Duration(seconds: s.hrSmoothingWindowSeconds),
      outsideZoneMarginBpm: s.outsideZoneMarginBpm,
      enableHrTrendAssist: true,
      continuousStepPercentOfBaseBpm: s.continuousStepPercent,
      continuousEvaluationInterval: const Duration(seconds: 10),
      jumpStepPercentOfBaseBpm: s.jumpStepPercent,
      jumpEvaluationInterval: const Duration(seconds: 60),
      settlingGate: Duration(seconds: s.settlingGateSeconds),
      nonResponseWindow: const Duration(seconds: 60),
      maxIneffectiveIncreases: 2,
      comfortClampPercentFromWarmupCadence: s.comfortClampPercent,
      maxComfortClampPercent: s.comfortClampPercent,
      minEffectiveMusicBpm: 90,
      maxEffectiveMusicBpm: 200,
      beatMapping: BeatMapping.oneBeatPerStep,
      manualOverrideAllowed: false,
      adaptDuringCooldown: s.sessionAdaptDuringCooldown,
    );
  }

  void _onRunSessionSnapshot(RunSessionStateSnapshot snap) async {
    try {
      await _startTrialRecordingIfNeeded(snap);
    } catch (error) {
      debugPrint('[trial recording] start failed: $error');
    }

    try {
      await _recordTrialTick(snap);
    } catch (error) {
      debugPrint('[trial recording] tick failed: $error');
    }

    if (snap.phase == RunSessionPhase.earlyStopped) {
      try {
        await _stopTrialRecordingEarly('early_stopped');
      } catch (error) {
        debugPrint('[trial recording] stop early failed: $error');
      }
      return;
    }

    if (snap.phase == RunSessionPhase.completed) {
      try {
        await _stopTrialRecordingCompleted();
      } catch (error) {
        debugPrint('[trial recording] stop completed failed: $error');
      }
      return;
    }

    // Reset adaptive controller when entering targetRun for the first time.
    if (_lastAdaptivePhase != snap.phase &&
        snap.phase == RunSessionPhase.targetRun) {
      _adaptiveController?.reset();
    }
    _lastAdaptivePhase = snap.phase;
    // Only evaluate during targetRun (or cooldown if enabled)
    final isTarget = snap.phase == RunSessionPhase.targetRun ||
        (snap.phase == RunSessionPhase.cooldown &&
            _settings.sessionAdaptDuringCooldown);
    if (!isTarget) {
      debugPrint(
        '[cadence adaptive] skipped phase=${snap.phase.name}; reason=notTargetPhase',
      );
      return;
    }

    // Only adaptive conditions
    if (snap.condition != StudyCondition.adaptiveContinuous &&
        snap.condition != StudyCondition.adaptiveJump) {
      debugPrint(
        '[cadence adaptive] skipped condition=${snap.condition.name}; reason=notAdaptiveCondition',
      );
      return;
    }

    final audio = _audioController;
    if (audio == null) return;

    final target = _adaptiveTargetBounds();

    // Determine warmup natural cadence fallback for comfort clamp and whether
    // cadence will be used for adaptive clamp / non-response logic.
    final cadenceUsableForAdaptiveClamp = _isCadenceUsableForAdaptiveClamp(
      _latestMeasuredCadenceSpm,
      _latestCadenceQuality,
    );

    final naturalCadenceForClamp = cadenceUsableForAdaptiveClamp
        ? (_latestMeasuredCadenceSpm ?? _audioEffectiveBpm.toDouble())
        : (_audioEffectiveBpm.toDouble()).clamp(90.0, 200.0).toDouble();

    final measuredCadenceForController =
        cadenceUsableForAdaptiveClamp ? _latestMeasuredCadenceSpm : null;

    final cadenceQualityForController = cadenceUsableForAdaptiveClamp
        ? (_latestCadenceQuality ?? CadenceQuality.unavailable)
        : CadenceQuality.unavailable;

    final input = AdaptiveTempoInput(
      timestamp: DateTime.now().toUtc(),
      phase: snap.phase,
      condition: snap.condition,
      selectedHeartRateBpm: _latestSelectedHrBpm,
      selectedHeartRateValid: _latestSelectedHrValid,
      measuredCadenceSpm: measuredCadenceForController,
      cadenceQuality: cadenceQualityForController,
      targetHrLow: target.low,
      targetHrHigh: target.high,
      targetHrCenter: target.center,
      warmupNaturalCadenceSpm: naturalCadenceForClamp.toDouble(),
      currentEffectiveMusicBpm: _audioEffectiveBpm.toDouble(),
      currentBaseTrackBpm: _currentAudioTrack?.baseBpm.toDouble() ??
          _audioEffectiveBpm.toDouble(),
    );

    _adaptiveController ??=
        AdaptiveTempoController(config: _buildAdaptiveConfigFromSettings());
    final decision = _adaptiveController!.decide(input);
    _lastAdaptiveDecision = decision;

    debugPrint(
      '[cadence adaptive] '
      'phase=${snap.phase.name}; '
      'condition=${snap.condition.name}; '
      'hr=${_latestSelectedHrBpm ?? 'null'}; '
      'hrValid=$_latestSelectedHrValid; '
      'cadence=${_latestMeasuredCadenceSpm ?? 'null'}; '
      'cadenceQuality=${_latestCadenceQuality?.name ?? 'null'}; '
      'cadenceUsedForClamp=$cadenceUsableForAdaptiveClamp; '
      'targetSource=${target.sourceLabel}; '
      'targetLow=${target.low.toStringAsFixed(1)}; '
      'targetHigh=${target.high.toStringAsFixed(1)}; '
      'targetCenter=${target.center.toStringAsFixed(1)}; '
      'currentEffective=$_audioEffectiveBpm; '
      'base=${_currentAudioTrack?.baseBpm ?? 'null'}; '
      'action=${decision.action.name}; '
      'reason=${decision.reason}; '
      'requested=${decision.requestedEffectiveBpm.toStringAsFixed(1)}; '
      'clamped=${decision.clampedEffectiveBpm.toStringAsFixed(1)}',
    );

    bool? adaptationSuccess;

    // apply decision if required
    if ((decision.action == AdaptiveTempoAction.increase ||
            decision.action == AdaptiveTempoAction.decrease) &&
        decision.clampedEffectiveBpm != _audioEffectiveBpm &&
        snap.phase == RunSessionPhase.targetRun) {
      final target = decision.clampedEffectiveBpm.round();
      final success = await audio.selectTrackForTargetBpm(target);
      adaptationSuccess = success;
      debugPrint(
        '[cadence adaptive apply] '
        'target=$target; '
        'success=$success; '
        'before=$_audioEffectiveBpm; '
        'after=${audio.effectiveBpm}; '
        'track=${audio.currentTrack?.id ?? 'null'}',
      );
      if (!success) {
        debugPrint('[cadence adaptive apply] failed to apply target=$target');
      }
    } else if (decision.action != AdaptiveTempoAction.hold) {
      adaptationSuccess = true;
    }

    try {
      await _recordTrialTick(
        snap,
        adaptationSuccess: adaptationSuccess,
      );
    } catch (error) {
      debugPrint('[trial recording] tick failed: $error');
    }

    if (mounted) setState(() {});
  }

  Future<void> _initializeAudioPlayback() async {
    final controller = AudioController(
      initialManualTempoStepBpm: _settings.manualTempoStepBpm,
    );
    _audioController = controller;
    controller.initialize();
    await controller.setVolumePercent(_settings.assetAudioVolumePercent);
    cadenceMediaHandler.attach(controller);
    _syncCadenceMediaRecordingMode();
    _subscribeEarableButtonEvents();

    _audioTrackSubscription = controller.currentTrackStream.listen((track) {
      if (!mounted) {
        return;
      }
      setState(() {
        _currentAudioTrack = track;
      });
    });
    _audioSpeedSubscription = controller.playbackSpeedStream.listen((speed) {
      if (!mounted) {
        return;
      }
      setState(() {
        _audioPlaybackSpeed = speed;
      });
    });
    _audioEffectiveBpmSubscription =
        controller.effectiveBpmStream.listen((bpm) {
      if (!mounted) {
        return;
      }
      unawaited(_metronomeController?.updateBpm(bpm));
      setState(() {
        _audioEffectiveBpm = bpm;
        _metronomeBpm = bpm;
      });
    });
    _audioStateSubscription = controller.stateStream.listen((state) {
      debugPrint(
        '[cadence audio] emitted=${state.name}; '
        'getter=${controller.state.name}; '
        'track=${controller.currentTrack?.id}; '
        'speed=${controller.playbackSpeed.toStringAsFixed(3)}',
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _audioPlaybackState = state;
      });
      _syncCadenceMediaRecordingMode();
    });

    final initialTrack = AudioTrackCatalog.allTracks.first;
    await controller.selectTrack(initialTrack);
    await _initializeMetronome(controller.effectiveBpm);

    if (!mounted) {
      return;
    }

    setState(() {
      _currentAudioTrack = controller.currentTrack;
      _audioPlaybackSpeed = controller.playbackSpeed;
      _audioEffectiveBpm = controller.effectiveBpm;
      _audioPlaybackState = controller.state;
      _metronomeBpm = controller.effectiveBpm;
    });
  }

  Future<void> _initializeMetronome(int initialBpm) async {
    final mainAsset = MetronomeSoundCatalog.byIdOrDefault(
      _settings.metronomeMainAssetId,
      accent: false,
    );
    final accentAsset = MetronomeSoundCatalog.byIdOrDefault(
      _settings.metronomeAccentAssetId,
      accent: true,
    );
    final controller = MetronomeController(
      config: MetronomeControllerConfig(
        bpm: initialBpm > 0 ? initialBpm : 120,
        volumePercent: _settings.metronomeVolumePercent,
        timeSignature: _settings.metronomeTimeSignature,
        mainAsset: mainAsset,
        accentAsset: accentAsset,
        tickLoggingEnabled: _settings.metronomeTickLoggingEnabled,
      ),
    );
    _metronomeController = controller;
    await controller.initialize();
    _metronomeTickSubscription = controller.tickStream.listen(
      _onMetronomeTick,
    );
    _metronomePlayingSubscription = controller.isPlayingStream.listen(
      (isPlaying) {
        if (!mounted) return;
        setState(() {
          _metronomePlaying = isPlaying;
        });
      },
    );
  }

  bool get _isTrialRecordingActive =>
      _trialRecorder?.state.phase == TrialRecordingPhase.recording;

  void _syncCadenceMediaRecordingMode() {
    cadenceMediaHandler.setSessionRecording(_isTrialRecordingActive);
  }

  void _subscribeEarableButtonEvents() {
    final buttonManager = widget.wearable.getCapability<ButtonManager>();
    if (buttonManager == null) {
      return;
    }

    unawaited(_earableButtonSubscription?.cancel());
    _earableButtonSubscription = buttonManager.buttonEvents.listen(
      _handleEarableButtonEvent,
      onError: (error) {
        debugPrint('[earable button] subscription error: $error');
      },
    );
  }

  void _handleEarableButtonEvent(ButtonEvent event) {
    if (event == ButtonEvent.pressed) {
      _earableButtonEdgeFilter.registerPressed();
      return;
    }

    if (!_earableButtonEdgeFilter.registerReleased()) {
      return;
    }

    _earableButtonPendingClicks += 1;
    _earableButtonClickTimer?.cancel();
    _earableButtonClickTimer = Timer(const Duration(milliseconds: 320), () {
      final clicks = _earableButtonPendingClicks;
      _earableButtonPendingClicks = 0;
      _earableButtonClickTimer = null;

      if (clicks >= 2) {
        unawaited(_handleEarableButtonClick(EarableButtonClick.doubleClick));
      } else if (clicks == 1) {
        unawaited(_handleEarableButtonClick(EarableButtonClick.single));
      }
    });
  }

  Future<void> _handleEarableButtonClick(EarableButtonClick click) async {
    final command = EarableButtonControlPolicy.commandForClick(
      click: click,
      isSessionRecording: _isTrialRecordingActive,
    );

    switch (command) {
      case EarableButtonAudioCommand.deferToMediaSession:
        // Android's media session handles play/pause for this same physical
        // press. Do not process the duplicate BLE event outside a session.
        break;
      case EarableButtonAudioCommand.nextTrack:
        await cadenceMediaHandler.skipToNext();
        break;
      case EarableButtonAudioCommand.previousTrack:
        await cadenceMediaHandler.skipToPrevious();
        break;
    }
  }

  void _initializePipeline() {
    final configProvider =
        Provider.of<SensorConfigurationProvider>(context, listen: false);
    _sensorConfigProvider = configProvider;
    final ppgSensor = widget.ppgSensor;
    final accelerometerSensor = widget.accelerometerSensor;
    final gyroscopeSensor = widget.gyroscopeSensor;
    final opticalTemperatureSensor = widget.opticalTemperatureSensor;
    _trialOpenEarablePpgStream = null;
    _trialOpenEarableAccelerometerStream = null;
    _trialOpenEarableGyroscopeStream = null;
    _trialPolarHeartRateStream = null;
    unawaited(_openEarableHrSubscription?.cancel());
    _openEarableHrSubscription = null;
    _latestOpenEarableHrBpm = null;

    // If no PPG sensor, we can only display HR data (no cadence, no PPG signal)
    if (ppgSensor == null) {
      // Polar-only mode: setup dual HR service only
      Stream<HeartRateReading>? polarHrReadingStream;
      DualHrService? dualHrService;
      Stream<SelectedHeartRateReading>? selectedHeartRateStream;

      if (widget.polarCompanionWearable != null) {
        polarHrReadingStream =
            _buildPolarHeartRateStream(widget.polarCompanionWearable!);
        _trialPolarHeartRateStream = polarHrReadingStream;
        dualHrService = DualHrService(
          openEarableHrStream:
              Stream.empty(), // No OpenEarable HR in Polar-only mode
          polarHrStream: polarHrReadingStream,
          priority: _settings.controllerHrSourcePriority,
        );
        selectedHeartRateStream = dualHrService.selectedControllerHr;
      }

      setState(() {
        _selectedHeartRateStream = selectedHeartRateStream;
        _dualHrService = dualHrService;
      });
      return;
    }

    // PPG available: full pipeline with cadence estimation and dual HR
    final sampleFreq = _configureSensorForStreaming(
      ppgSensor,
      configProvider,
      fallbackFrequency: 50.0,
      targetFrequencyHz: 50,
    );
    if (accelerometerSensor != null) {
      _configureSensorForStreaming(
        accelerometerSensor,
        configProvider,
        fallbackFrequency: 50.0,
        targetFrequencyHz: 50,
      );
    }
    if (gyroscopeSensor != null) {
      _configureSensorForStreaming(
        gyroscopeSensor,
        configProvider,
        fallbackFrequency: 50.0,
        targetFrequencyHz: 50,
      );
    }
    if (opticalTemperatureSensor != null) {
      _configureSensorForStreaming(
        opticalTemperatureSensor,
        configProvider,
        fallbackFrequency: 5.0,
        targetFrequencyHz: 5,
      );
    }

    final ppgStream = ppgSensor.sensorStream
        .map<PpgOpticalSample?>((data) {
          final values = _sensorValuesAsDoubles(data);
          if (values == null) {
            return null;
          }
          return _extractPpgOpticalSample(ppgSensor, data, values);
        })
        .where((sample) => sample != null)
        .cast<PpgOpticalSample>()
        .asBroadcastStream();
    _trialOpenEarablePpgStream = ppgStream;

    Stream<PpgMotionSample>? accelerometerMotionStream;
    if (accelerometerSensor != null) {
      accelerometerMotionStream = accelerometerSensor.sensorStream
          .map<PpgMotionSample?>((data) {
            final values = _sensorValuesAsDoubles(data);
            if (values == null) {
              return null;
            }
            return _extractImuMotionSample(
              accelerometerSensor,
              data,
              values,
            );
          })
          .where((sample) => sample != null)
          .cast<PpgMotionSample>()
          .asBroadcastStream();
      _trialOpenEarableAccelerometerStream = accelerometerMotionStream;
    }

    Stream<PpgMotionSample>? gyroscopeMotionStream;
    if (gyroscopeSensor != null) {
      gyroscopeMotionStream = gyroscopeSensor.sensorStream
          .map<PpgMotionSample?>((data) {
            final values = _sensorValuesAsDoubles(data);
            if (values == null) {
              return null;
            }
            return _extractImuMotionSample(
              gyroscopeSensor,
              data,
              values,
            );
          })
          .where((sample) => sample != null)
          .cast<PpgMotionSample>()
          .asBroadcastStream();
      _trialOpenEarableGyroscopeStream = gyroscopeMotionStream;
    }

    _cadenceAccelerometerStream = accelerometerMotionStream;
    _cadenceGyroscopeStream = gyroscopeMotionStream;
    _configureCadencePipeline();

    Stream<PpgTemperatureSample>? opticalTemperatureStream;
    if (opticalTemperatureSensor != null) {
      opticalTemperatureStream = opticalTemperatureSensor.sensorStream
          .map<PpgTemperatureSample?>((data) {
            final values = _sensorValuesAsDoubles(data);
            if (values == null) {
              return null;
            }
            return _extractOpticalTemperatureSample(
              opticalTemperatureSensor,
              data,
              values,
            );
          })
          .where((sample) => sample != null)
          .cast<PpgTemperatureSample>()
          .asBroadcastStream();
    }

    final ppgFilter = PpgFilter(
      inputStream: ppgStream,
      motionStream: accelerometerMotionStream,
      opticalTemperatureStream: opticalTemperatureStream,
      sampleFreq: sampleFreq,
      timestampExponent: ppgSensor.timestampExponent,
    );
    ppgFilter.initialize();
    if (!mounted) {
      ppgFilter.dispose();
      return;
    }

    final rawHeartRateStream = ppgFilter.heartRateStream.asBroadcastStream();
    unawaited(_openEarableHrSubscription?.cancel());
    _openEarableHrSubscription = rawHeartRateStream.listen((bpm) {
      if (bpm != null && bpm.isFinite) {
        _latestOpenEarableHrBpm = bpm;
      }
    });
    Stream<HeartRateReading>? openEarableHrReadingStream;
    Stream<HeartRateReading>? polarHrReadingStream;
    DualHrService? dualHrService;
    Stream<SelectedHeartRateReading>? selectedHeartRateStream;
    if (widget.polarCompanionWearable != null) {
      openEarableHrReadingStream = rawHeartRateStream
          .map(
            (bpm) => _buildHeartRateReading(
              bpm,
              sourceTimestamp: DateTime.now().millisecondsSinceEpoch,
              highQuality: bpm != null && bpm.isFinite,
            ),
          )
          .asBroadcastStream();

      // Wire the real Polar H10 HeartRateSensor stream
      polarHrReadingStream =
          _buildPolarHeartRateStream(widget.polarCompanionWearable!);
      _trialPolarHeartRateStream = polarHrReadingStream;

      dualHrService = DualHrService(
        openEarableHrStream: openEarableHrReadingStream,
        polarHrStream: polarHrReadingStream,
        priority: _settings.controllerHrSourcePriority,
      );
      selectedHeartRateStream = dualHrService.selectedControllerHr;
    }
    setState(() {
      _displayPpgSignalStream = ppgFilter.displaySignalStream;
      _heartRateStream = rawHeartRateStream;
      _signalQualityStream = ppgFilter.signalQualityStream;
      _selectedHeartRateStream = selectedHeartRateStream;
      _dualHrService = dualHrService;
      _ppgFilter = ppgFilter;
    });
  }

  void _handleNewSession() {
    final recorder = _trialRecorder;
    _trialRecorder = null;
    _syncCadenceMediaRecordingMode();
    _lastRecordedEpochSecond = null;
    _lastAdaptivePhase = null;
    _trialExternalQuestionnaireStatus = null;
    _trialFeedback = null;
    _restingHeartRateSnapshotBpm = null;
    _restingHeartRateSnapshotSource = null;
    _restingHeartRateSnapshotAtUtc = null;
    _trialInterviewAudioMetadata = null;
    _interviewAudioConsentConfirmed = false;
    _cancelTrialRawSubscriptions();
    if (recorder != null) {
      unawaited(recorder.reset());
    }
    final interviewRecorder = _interviewAudioRecorder;
    if (interviewRecorder != null) {
      unawaited(interviewRecorder.cancel());
    }
    unawaited(_interviewAudioSub?.cancel());
    _interviewAudioSub = null;
    _interviewAudioRecorder = null;
    _createRunSessionController(_debugSessionMode);
  }

  Future<Directory> _cadenceRecordingBaseDirectory() async {
    switch (_settings.recordingFileLocation) {
      case CadenceRecordingFileLocation.platformDefault:
        if (Platform.isAndroid) {
          return (await getExternalStorageDirectory()) ??
              getApplicationDocumentsDirectory();
        }
        return getApplicationDocumentsDirectory();
      case CadenceRecordingFileLocation.appDocuments:
        return getApplicationDocumentsDirectory();
      case CadenceRecordingFileLocation.temporaryDirectory:
        return getTemporaryDirectory();
    }
  }

  TrialParticipantRef _currentParticipantRef() {
    final existing = _trialParticipantRef;
    if (existing != null && existing.participantId == _settings.participantId) {
      return existing;
    }

    final String participantId = _settings.participantId.trim().isNotEmpty
        ? _settings.participantId.trim()
        : TrialParticipantRef.generateRandomShortId();

    final TrialParticipantRef next = TrialParticipantRef(
      participantId: participantId,
      participantIdMode: TrialParticipantIdMode.sequential,
      createdAtUtc: DateTime.now().toUtc(),
    );
    _trialParticipantRef = next;
    return next;
  }

  TrialInterviewAudioMetadata? _currentInterviewAudioMetadata() {
    final TrialInterviewAudioMetadata? recorderState =
        _trialInterviewAudioMetadata ?? _interviewAudioRecorder?.state;
    if (recorderState != null) {
      return recorderState;
    }
    if (!_settings.interviewAudioEnabled) {
      return TrialInterviewAudioMetadata(
        enabled: false,
        consentConfirmed: false,
        status: TrialInterviewAudioStatus.disabled,
      );
    }
    return TrialInterviewAudioMetadata(
      enabled: true,
      consentConfirmed: false,
      status: TrialInterviewAudioStatus.ready,
    );
  }

  String? _restingHeartRateSnapshotLabel() {
    final bpm = _restingHeartRateSnapshotBpm;
    final capturedAt = _restingHeartRateSnapshotAtUtc;
    if (bpm == null || capturedAt == null) {
      return null;
    }
    final source = _restingHeartRateSnapshotSource ?? 'unknown';
    final localTime = capturedAt.toLocal().toString().split('.').first;
    return 'Resting HR snapshot: $bpm BPM ($source, $localTime)';
  }

  Future<int?> _captureRestingHeartRateSnapshot() async {
    final reading = _latestSelectedHeartRateReading;
    final bpm = reading?.beatsPerMinute ??
        _latestSelectedHrBpm ??
        _latestOpenEarableHrBpm;
    if (bpm == null || !bpm.isFinite) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No valid heart-rate reading yet.')),
      );
      return null;
    }

    setState(() {
      _restingHeartRateSnapshotBpm = bpm.round();
      _restingHeartRateSnapshotSource = reading?.source.name ?? 'openEarable';
      _restingHeartRateSnapshotAtUtc = DateTime.now().toUtc();
    });
    return bpm.round();
  }

  Future<void> _recordRestingHeartRateSnapshot() async {
    await _captureRestingHeartRateSnapshot();
  }

  TrialSessionMetadata _buildTrialSessionMetadata(
    RunSessionStateSnapshot snap,
  ) {
    final DateTime now = DateTime.now().toUtc();
    final TrialParticipantRef participantRef = _currentParticipantRef();
    final TrialSessionId sessionId = TrialSessionId.create(
      participantId: participantRef.participantId,
      sessionSequenceNumber: _trialSessionSequenceNumber,
      startedAtUtc: now,
      condition: snap.condition.name,
    );
    final target = _adaptiveTargetBounds();
    final bool externalFeedbackEnabled =
        _settings.feedbackMode == TrialFeedbackMode.externalQuestionnaire ||
            _settings.feedbackMode == TrialFeedbackMode.inAppAndExternal;
    final questionnaireConfig = _settings.externalQuestionnaireConfig;
    final Uri? questionnaireUri = externalFeedbackEnabled
        ? questionnaireConfig.buildGeneratedUri(
            sessionId: sessionId.sessionId,
            participantId: participantRef.participantId,
            condition: snap.condition.name,
            sessionSequence: _trialSessionSequenceNumber,
          )
        : null;
    final TrialExternalQuestionnaireStatus questionnaireStatus =
        TrialExternalQuestionnaireStatus(
      provider: externalFeedbackEnabled
          ? questionnaireConfig.provider
          : ExternalQuestionnaireProvider.none,
      generatedUrl: questionnaireUri?.toString(),
      externalReference: sessionId.sessionId,
      status: externalFeedbackEnabled
          ? questionnaireUri == null
              ? ExternalQuestionnaireStatusValue.error
              : ExternalQuestionnaireStatusValue.ready
          : ExternalQuestionnaireStatusValue.notConfigured,
      error: externalFeedbackEnabled && questionnaireUri == null
          ? 'External questionnaire URL is not configured.'
          : null,
    );
    _trialExternalQuestionnaireStatus = questionnaireStatus;

    return TrialSessionMetadata(
      participantId: participantRef.participantId,
      sessionId: sessionId.sessionId,
      date: now,
      startTime: now,
      condition: snap.condition.name,
      conditionOrderPosition: null,
      age: _settings.age,
      genderCategory: _settings.gender.name,
      heightCm: _settings.heightCm,
      weightKg: _settings.weightKg,
      restingHeartRateBpm: _settings.restingHeartRateBpm,
      restingHeartRateSnapshotBpm: _restingHeartRateSnapshotBpm,
      restingHeartRateSnapshotSource: _restingHeartRateSnapshotSource,
      restingHeartRateSnapshotAtUtc: _restingHeartRateSnapshotAtUtc,
      enteredHrMax: _settings.measuredMaxHeartRate,
      estimatedHrMax: _settings.estimatedMaxHeartRate,
      usedHrMax: _settings.effectiveMaxHeartRate,
      hrMaxSource: _settings.hrMaxSource.serializedLabel,
      measuredHrMaxSource: _settings.measuredHrMaxSource?.name,
      usuallyRunsWithMusic: _settings.usuallyRunsWithMusic,
      weeklyRunningKm: _settings.weeklyRunningKm,
      runningExperienceCategory: _settings.runningExperienceCategory,
      treadmillOrOutdoor: null,
      routeIdOrTreadmillId: null,
      surface: _settings.runningSurface?.name,
      ambientTemperatureIfAvailable: _settings.ambientTemperatureCelsius,
      weatherCondition: _settings.weatherCondition?.name,
      windSpeedKmh: _settings.windSpeedKmh,
      weatherNoteIfOutdoor: null,
      targetHeartRateZone: _settings.targetHeartRateZone.name,
      warmupDuration: _settings.sessionWarmupDurationSeconds,
      targetDuration: _settings.sessionTargetRunDurationSeconds,
      cooldownDuration: _settings.sessionCooldownGuidanceSeconds,
      feedbackModeSnapshot: _settings.feedbackMode,
      externalQuestionnaireConfigSnapshot: questionnaireConfig,
      externalQuestionnaireStatus: questionnaireStatus,
      interviewAudioEnabled: _settings.interviewAudioEnabled,
      interviewAudioMetadata: _currentInterviewAudioMetadata(),
      controllerSettingsSnapshot: <String, dynamic>{
        'adaptive_control_method': _settings.adaptiveControlMethod.name,
        'hr_smoothing_window_seconds': _settings.hrSmoothingWindowSeconds,
        'outside_zone_margin_bpm': _settings.outsideZoneMarginBpm,
        'continuous_step_percent': _settings.continuousStepPercent,
        'jump_step_percent': _settings.jumpStepPercent,
        'settling_gate_seconds': _settings.settlingGateSeconds,
        'comfort_clamp_percent': _settings.comfortClampPercent,
        'controller_hr_source_priority':
            _settings.controllerHrSourcePriority.name,
        'recording_file_location':
            _settings.recordingFileLocation.serializedLabel,
        'target_hr_low': target.low,
        'target_hr_high': target.high,
        'target_heart_rate_zone': _settings.targetHeartRateZone.name,
      },
      audioSettingsSnapshot: <String, dynamic>{
        'audio_output_mode': _settings.audioOutputMode.serializedLabel,
        'track_id': _currentAudioTrack?.id,
        'track_base_bpm': _currentAudioTrack?.baseBpm,
        'playback_speed': _audioPlaybackSpeed,
        'effective_music_bpm': _audioEffectiveBpm,
        'asset_audio_volume_percent': _settings.assetAudioVolumePercent,
        'metronome_volume_percent': _settings.metronomeVolumePercent,
        'metronome_bpm_source': 'effective_music_bpm',
        'metronome_bpm': _metronomeBpm,
        'metronome_time_signature': _settings.metronomeTimeSignature,
        'metronome_main_asset_id': _settings.metronomeMainAssetId,
        'metronome_main_asset_path': MetronomeSoundCatalog.byIdOrDefault(
          _settings.metronomeMainAssetId,
          accent: false,
        ).assetPath,
        'metronome_accent_asset_id': _settings.metronomeAccentAssetId,
        'metronome_accent_asset_path': MetronomeSoundCatalog.byIdOrDefault(
          _settings.metronomeAccentAssetId,
          accent: true,
        ).assetPath,
        'metronome_tick_logging_enabled': _settings.metronomeTickLoggingEnabled,
        'metronome_package_version': metronomePackageVersion,
      },
      deviceIdsPseudonymized: <String>[
        'OE_${widget.wearable.deviceId.hashCode.abs()}',
        if (widget.polarCompanionWearable != null)
          'PO_${widget.polarCompanionWearable!.deviceId.hashCode.abs()}',
      ],
      deviceFirmwareVersions: null,
      appCommitSha: null,
      libraryCommitSha: null,
      earlyStop: false,
      earlyStopReason: null,
      createdAtUtc: now,
    );
  }

  TrialDerivedTimelineSample _buildCurrentDerivedSample(
    RunSessionStateSnapshot snap,
  ) {
    final target = _adaptiveTargetBounds();
    final reading = _latestSelectedHeartRateReading;
    final openearableHr = reading?.openEarableReading?.beatsPerMinute;
    final polarHr = reading?.polarReading?.beatsPerMinute;

    return TrialDerivedTimelineSample(
      utcTimestamp: DateTime.now().toUtc(),
      appMonotonicTimestampUs: DateTime.now().microsecondsSinceEpoch,
      sessionElapsedMs: snap.elapsed.inMilliseconds,
      participantId: _currentParticipantRef().participantId,
      sessionId: _trialRecorder?.metadata?.sessionId ?? '',
      phase: snap.phase.name,
      condition: snap.condition.name,
      strategy: _settings.adaptiveControlMethod.name,
      targetHrLow: target.low,
      targetHrHigh: target.high,
      targetHrCenter: target.center,
      openearableHr: openearableHr,
      openearableHrAgeMs: null,
      openearablePpgQuality: null,
      openearableHrControllerEligible: _latestSelectedHrValid,
      polarHr: polarHr,
      polarHrAgeMs: null,
      polarConnected: widget.polarCompanionWearable != null,
      polarRmssdMs: reading?.polarReading?.rmssdMs,
      polarSdnnMs: reading?.polarReading?.sdnnMs,
      selectedHrSource: reading?.source.name,
      selectedHr: reading?.beatsPerMinute,
      openearableMinusPolarHr:
          reading?.hrDifferenceBpm != null ? -reading!.hrDifferenceBpm! : null,
      cadenceEarable: _latestMeasuredCadenceSpm,
      cadenceEarableQuality: _latestCadenceQuality?.name,
      cadencePolar: null,
      cadencePolarQuality: null,
      selectedCadenceSource:
          _latestMeasuredCadenceSpm != null ? 'openEarable' : null,
      naturalCadenceWarmup: snap.phase == RunSessionPhase.warmup
          ? _latestMeasuredCadenceSpm
          : null,
      musicMode: snap.condition.name,
      musicBaseBpm: _currentAudioTrack?.baseBpm.toDouble(),
      playbackSpeed: _audioPlaybackSpeed,
      effectiveMusicBpm: _audioEffectiveBpm.toDouble(),
      trackId: _currentAudioTrack?.id,
      audioRoute: null,
      adaptationAction: _lastAdaptiveDecision?.action.name,
      adaptationReason: _lastAdaptiveDecision?.reason,
      hrError: _lastAdaptiveDecision?.hrErrorFromCenter,
      hrTrendBpmPerMin: _lastAdaptiveDecision?.hrTrendBpmPerMinute,
      userOverride: false,
      sensorConnectionState: widget.polarCompanionWearable == null
          ? 'openearable_only'
          : 'openearable_polar',
      earlyStop: snap.earlyStopped,
    );
  }

  TrialAdaptationEvent? _buildAdaptationEventIfChanged(
    RunSessionStateSnapshot snap, {
    required bool? success,
  }) {
    final decision = _lastAdaptiveDecision;
    if (decision == null) return null;
    if (decision.action == AdaptiveTempoAction.hold) return null;

    return TrialAdaptationEvent(
      utcTimestamp: DateTime.now().toUtc(),
      appMonotonicTimestampUs: DateTime.now().microsecondsSinceEpoch,
      sessionElapsedMs: snap.elapsed.inMilliseconds,
      participantId: _currentParticipantRef().participantId,
      sessionId: _trialRecorder?.metadata?.sessionId ?? '',
      phase: snap.phase.name,
      condition: snap.condition.name,
      strategy: _settings.adaptiveControlMethod.name,
      previousEffectiveMusicBpm: _audioEffectiveBpm.toDouble(),
      requestedEffectiveMusicBpm: decision.requestedEffectiveBpm,
      clampedEffectiveMusicBpm: decision.clampedEffectiveBpm,
      newEffectiveMusicBpm: decision.clampedEffectiveBpm,
      previousTrackId: _currentAudioTrack?.id,
      newTrackId: _currentAudioTrack?.id,
      action: decision.action.name,
      reason: decision.reason,
      selectedHr: _latestSelectedHrBpm,
      targetHrLow: _adaptiveTargetBounds().low,
      targetHrHigh: _adaptiveTargetBounds().high,
      targetHrCenter: _adaptiveTargetBounds().center,
      cadence: _latestMeasuredCadenceSpm,
      cadenceQuality: _latestCadenceQuality?.name,
      success: success,
    );
  }

  Future<void> _startTrialRecordingIfNeeded(
    RunSessionStateSnapshot snap,
  ) async {
    if (!_trialRecordingEnabled) return;
    if (snap.phase != RunSessionPhase.warmup || !snap.started) {
      return;
    }

    final existingRecorder = _trialRecorder;
    if (existingRecorder != null &&
        existingRecorder.state.phase == TrialRecordingPhase.recording) {
      return;
    }

    final TrialRecorderService recorder = TrialRecorderService();
    final TrialSessionMetadata metadata = _buildTrialSessionMetadata(snap);
    final Directory baseDirectory = await _cadenceRecordingBaseDirectory();

    await recorder.start(
      participantRef: _currentParticipantRef(),
      metadata: metadata,
      baseDirectory: baseDirectory,
    );

    _trialRecorder = recorder;
    _trialSessionSequenceNumber += 1;
    _lastRecordedEpochSecond = null;
    _startTrialRawSubscriptions(recorder);
    _syncCadenceMediaRecordingMode();
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _recordTrialTick(
    RunSessionStateSnapshot snap, {
    bool? adaptationSuccess,
  }) async {
    final recorder = _trialRecorder;
    if (recorder == null ||
        recorder.state.phase != TrialRecordingPhase.recording) {
      return;
    }
    if (snap.phase != RunSessionPhase.warmup &&
        snap.phase != RunSessionPhase.targetRun &&
        snap.phase != RunSessionPhase.cooldown) {
      return;
    }

    final int epochSecond =
        DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
    if (_lastRecordedEpochSecond != epochSecond) {
      _lastRecordedEpochSecond = epochSecond;
      await recorder.addDerivedSample(_buildCurrentDerivedSample(snap));
    }

    final TrialAdaptationEvent? adaptation = _buildAdaptationEventIfChanged(
      snap,
      success: adaptationSuccess,
    );
    if (adaptation != null) {
      await recorder.addAdaptationEvent(adaptation);
    }

    if (mounted) {
      setState(() {});
    }
  }

  void _onMetronomeTick(MetronomeTickEvent event) {
    final recorder = _trialRecorder;
    final metadata = recorder?.metadata;
    final snap = _runSessionController?.state;
    if (recorder == null || metadata == null || snap == null) {
      return;
    }
    unawaited(
      recorder
          .addMetronomeEvent(
        TrialMetronomeEvent(
          utcTimestamp: event.timestampUtc,
          sessionElapsedMs: snap.elapsed.inMilliseconds,
          participantId: metadata.participantId,
          sessionId: metadata.sessionId,
          phase: snap.phase.name,
          condition: snap.condition.name,
          eventType: TrialMetronomeEventType.tick,
          tick: event.tick,
          isAccent: event.isAccent,
          metronomeBpm: _metronomeBpm,
          timeSignature: _settings.metronomeTimeSignature,
          audioOutputMode: _settings.audioOutputMode.serializedLabel,
        ),
      )
          .catchError((error) {
        debugPrint('[metronome event] tick write failed: $error');
      }),
    );
  }

  void _recordMetronomeWarning(String message) {
    final recorder = _trialRecorder;
    final metadata = recorder?.metadata;
    final snap = _runSessionController?.state;
    if (recorder == null || metadata == null || snap == null) {
      return;
    }
    unawaited(
      recorder
          .addMetronomeEvent(
        TrialMetronomeEvent(
          utcTimestamp: DateTime.now().toUtc(),
          sessionElapsedMs: snap.elapsed.inMilliseconds,
          participantId: metadata.participantId,
          sessionId: metadata.sessionId,
          phase: snap.phase.name,
          condition: snap.condition.name,
          eventType: TrialMetronomeEventType.warning,
          metronomeBpm: _metronomeBpm,
          timeSignature: _settings.metronomeTimeSignature,
          audioOutputMode: _settings.audioOutputMode.serializedLabel,
          message: message,
        ),
      )
          .catchError((error) {
        debugPrint('[metronome event] warning write failed: $error');
      }),
    );
  }

  Future<void> _stopTrialRecordingCompleted([TrialFeedback? feedback]) async {
    final recorder = _trialRecorder;
    if (recorder == null ||
        recorder.state.phase != TrialRecordingPhase.recording) {
      return;
    }
    await recorder.stopCompleted(
      feedback: feedback ?? _trialFeedback,
      externalQuestionnaireStatus: _trialExternalQuestionnaireStatus,
    );
    _cancelTrialRawSubscriptions();
    _syncCadenceMediaRecordingMode();
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _stopTrialRecordingEarly(String? reason) async {
    final recorder = _trialRecorder;
    if (recorder == null ||
        recorder.state.phase != TrialRecordingPhase.recording) {
      return;
    }
    if (_currentInterviewAudioMetadata()?.status ==
        TrialInterviewAudioStatus.recording) {
      await _stopInterviewAudioRecording();
    }
    await recorder.stopEarly(
      earlyStopReason: reason,
      externalQuestionnaireStatus: _trialExternalQuestionnaireStatus,
    );
    _cancelTrialRawSubscriptions();
    _syncCadenceMediaRecordingMode();
    if (mounted) {
      setState(() {});
    }
  }

  Future<InterviewAudioRecorder?> _ensureInterviewAudioRecorder() async {
    if (!_settings.interviewAudioEnabled) {
      return null;
    }
    final existing = _interviewAudioRecorder;
    if (existing != null) {
      return existing;
    }

    final recorder = RecordInterviewAudioRecorder();
    _interviewAudioRecorder = recorder;
    _trialInterviewAudioMetadata = recorder.state;
    _interviewAudioSub = recorder.stateStream.listen((state) {
      _trialInterviewAudioMetadata = state;
      final trialRecorder = _trialRecorder;
      if (trialRecorder != null &&
          trialRecorder.state.phase == TrialRecordingPhase.recording) {
        unawaited(trialRecorder.updateInterviewAudioMetadata(state));
      }
      if (mounted) {
        setState(() {});
      }
    });
    return recorder;
  }

  Future<void> _startInterviewAudioRecording() async {
    if (!_settings.interviewAudioEnabled) {
      return;
    }
    if (!_interviewAudioConsentConfirmed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please confirm interview recording consent first.'),
        ),
      );
      return;
    }

    final recorder = await _ensureInterviewAudioRecorder();
    if (recorder == null) {
      return;
    }

    final recorderState = _trialInterviewAudioMetadata ?? recorder.state;
    if (recorderState.status == TrialInterviewAudioStatus.recording) {
      return;
    }

    final trialRecorder = _trialRecorder;
    final sessionDirectoryPath = trialRecorder?.state.sessionDirectoryPath;
    final sessionId = trialRecorder?.metadata?.sessionId;
    final sessionDirectory =
        sessionDirectoryPath == null ? null : Directory(sessionDirectoryPath);
    if (sessionDirectory == null || sessionId == null) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Session folder is not available yet.'),
        ),
      );
      return;
    }

    final state = await recorder.start(
      sessionId: sessionId,
      sessionDirectory: sessionDirectory,
      requestedFormat: 'mp3',
    );
    _trialInterviewAudioMetadata = state;
    final trialService = _trialRecorder;
    if (trialService != null &&
        trialService.state.phase == TrialRecordingPhase.recording) {
      await trialService.updateInterviewAudioMetadata(state);
    }
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _stopInterviewAudioRecording() async {
    final recorder = _interviewAudioRecorder;
    if (recorder == null) {
      return;
    }
    final state = await recorder.stop();
    _trialInterviewAudioMetadata = state;
    final trialService = _trialRecorder;
    if (trialService != null &&
        trialService.state.phase == TrialRecordingPhase.recording) {
      await trialService.updateInterviewAudioMetadata(state);
    }
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _cancelInterviewAudioRecording() async {
    final recorder = _interviewAudioRecorder;
    if (recorder == null) {
      return;
    }
    final state = await recorder.cancel();
    _trialInterviewAudioMetadata = state;
    final trialService = _trialRecorder;
    if (trialService != null &&
        trialService.state.phase == TrialRecordingPhase.recording) {
      await trialService.updateInterviewAudioMetadata(state);
    }
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _setExternalQuestionnaireStatus(
    TrialExternalQuestionnaireStatus status,
  ) async {
    _trialExternalQuestionnaireStatus = status;
    if (mounted) {
      setState(() {});
    }

    final recorder = _trialRecorder;
    if (recorder != null &&
        recorder.state.phase == TrialRecordingPhase.recording) {
      await recorder.updateExternalQuestionnaireStatus(status);
    }
  }

  Future<void> _openExternalQuestionnaire() async {
    final current = _trialExternalQuestionnaireStatus;
    final Uri? uri = Uri.tryParse(current?.generatedUrl ?? '');
    if (current == null || uri == null || !uri.hasScheme) {
      return;
    }

    try {
      final bool opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!opened) {
        throw StateError('No application could open the questionnaire URL.');
      }
      await _setExternalQuestionnaireStatus(
        current.copyWith(
          openedAtUtc: DateTime.now().toUtc(),
          status: ExternalQuestionnaireStatusValue.opened,
          error: null,
        ),
      );
    } catch (error) {
      await _setExternalQuestionnaireStatus(
        current.copyWith(
          status: ExternalQuestionnaireStatusValue.error,
          error: error.toString(),
        ),
      );
    }
  }

  Future<void> _markExternalQuestionnaireCompleted() async {
    final current = _trialExternalQuestionnaireStatus;
    if (current == null) {
      return;
    }
    await _setExternalQuestionnaireStatus(
      current.copyWith(
        markedCompletedAtUtc: DateTime.now().toUtc(),
        status: ExternalQuestionnaireStatusValue.manuallyMarkedCompleted,
        error: null,
      ),
    );
  }

  Future<void> _skipExternalQuestionnaire() async {
    final current = _trialExternalQuestionnaireStatus;
    if (current == null) {
      return;
    }
    await _setExternalQuestionnaireStatus(
      current.copyWith(
        status: ExternalQuestionnaireStatusValue.skipped,
        error: null,
      ),
    );
  }

  Future<void> _completeTrialSession(TrialFeedback? feedback) async {
    if (_currentInterviewAudioMetadata()?.status ==
        TrialInterviewAudioStatus.recording) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Stop interview recording before completing the session.'),
        ),
      );
      return;
    }
    _trialFeedback = feedback;
    _runSessionController?.completeSession();
    if (mounted) {
      setState(() {});
    }
  }

  Widget _buildInterviewAudioCard(
    BuildContext context,
    TrialInterviewAudioMetadata state,
  ) {
    final bool recording = state.status == TrialInterviewAudioStatus.recording;
    final bool readyToStart = state.status == TrialInterviewAudioStatus.ready ||
        state.status == TrialInterviewAudioStatus.permissionDenied ||
        state.status == TrialInterviewAudioStatus.skipped ||
        state.status == TrialInterviewAudioStatus.error ||
        state.status == TrialInterviewAudioStatus.saved ||
        state.status == TrialInterviewAudioStatus.stopped;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.mic_rounded,
                  size: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  'Interview audio',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('I confirm interview recording consent'),
              value: _interviewAudioConsentConfirmed,
              onChanged: recording
                  ? null
                  : (value) => setState(() {
                        _interviewAudioConsentConfirmed = value;
                      }),
            ),
            const SizedBox(height: 4),
            Text(
              'Status: ${state.status.serializedLabel}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (state.relativePath != null) ...[
              const SizedBox(height: 4),
              SelectableText(
                'File: ${state.relativePath}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (state.error != null) ...[
              const SizedBox(height: 4),
              Text(
                'Error: ${state.error}',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonal(
                  onPressed: readyToStart && _interviewAudioConsentConfirmed
                      ? _startInterviewAudioRecording
                      : null,
                  child: const Text('Start interview'),
                ),
                OutlinedButton(
                  onPressed: recording ? _stopInterviewAudioRecording : null,
                  child: const Text('Stop'),
                ),
                TextButton(
                  onPressed: recording ? _cancelInterviewAudioRecording : null,
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _startTrialRawSubscriptions(TrialRecorderService recorder) {
    _cancelTrialRawSubscriptions();

    final ppgStream = _trialOpenEarablePpgStream;
    if (ppgStream != null) {
      _trialOpenEarablePpgSubscription = ppgStream.listen((sample) {
        if (_trialRecorder != recorder ||
            recorder.state.phase != TrialRecordingPhase.recording) {
          return;
        }
        unawaited(_writeOpenEarablePpgRawSample(recorder, sample));
      });
    }

    final accelStream = _trialOpenEarableAccelerometerStream;
    if (accelStream != null) {
      _trialOpenEarableAccelerometerSubscription = accelStream.listen((sample) {
        if (_trialRecorder != recorder ||
            recorder.state.phase != TrialRecordingPhase.recording) {
          return;
        }
        unawaited(_writeOpenEarableAccelerometerRawSample(recorder, sample));
      });
    }

    final gyroStream = _trialOpenEarableGyroscopeStream;
    if (gyroStream != null) {
      _trialOpenEarableGyroscopeSubscription = gyroStream.listen((sample) {
        if (_trialRecorder != recorder ||
            recorder.state.phase != TrialRecordingPhase.recording) {
          return;
        }
        unawaited(_writeOpenEarableGyroscopeRawSample(recorder, sample));
      });
    }

    final polarStream = _trialPolarHeartRateStream;
    if (polarStream != null) {
      _trialPolarHeartRateSubscription = polarStream.listen((sample) {
        if (_trialRecorder != recorder ||
            recorder.state.phase != TrialRecordingPhase.recording) {
          return;
        }
        unawaited(_writePolarHeartRateRawSample(recorder, sample));
      });
    }
  }

  void _cancelTrialRawSubscriptions() {
    unawaited(_trialOpenEarablePpgSubscription?.cancel());
    unawaited(_trialOpenEarableAccelerometerSubscription?.cancel());
    unawaited(_trialOpenEarableGyroscopeSubscription?.cancel());
    unawaited(_trialPolarHeartRateSubscription?.cancel());
    _trialOpenEarablePpgSubscription = null;
    _trialOpenEarableAccelerometerSubscription = null;
    _trialOpenEarableGyroscopeSubscription = null;
    _trialPolarHeartRateSubscription = null;
  }

  Future<void> _writeOpenEarablePpgRawSample(
    TrialRecorderService recorder,
    PpgOpticalSample sample,
  ) async {
    try {
      await recorder.addOpenEarablePpgRawSample(sample);
    } catch (error) {
      debugPrint('[trial raw] openearable ppg failed: $error');
    }
  }

  Future<void> _writeOpenEarableAccelerometerRawSample(
    TrialRecorderService recorder,
    PpgMotionSample sample,
  ) async {
    try {
      await recorder.addOpenEarableAccelerometerRawSample(sample);
    } catch (error) {
      debugPrint('[trial raw] openearable accelerometer failed: $error');
    }
  }

  Future<void> _writeOpenEarableGyroscopeRawSample(
    TrialRecorderService recorder,
    PpgMotionSample sample,
  ) async {
    try {
      await recorder.addOpenEarableGyroscopeRawSample(sample);
    } catch (error) {
      debugPrint('[trial raw] openearable gyroscope failed: $error');
    }
  }

  Future<void> _writePolarHeartRateRawSample(
    TrialRecorderService recorder,
    HeartRateReading sample,
  ) async {
    try {
      await recorder.addPolarHrRawSample(sample);
    } catch (error) {
      debugPrint('[trial raw] polar hr failed: $error');
    }
  }

  @override
  void dispose() {
    final configProvider = _sensorConfigProvider;
    if (configProvider != null) {
      unawaited(configProvider.turnOffAllSensors());
    }
    unawaited(_cadenceMotionSubscription?.cancel());
    unawaited(_cadenceGyroSubscription?.cancel());
    unawaited(_cadenceReadingController?.close());
    _cadenceDetector?.reset();
    _dualHrService?.dispose();
    unawaited(_audioTrackSubscription?.cancel());
    unawaited(_audioSpeedSubscription?.cancel());
    unawaited(_audioEffectiveBpmSubscription?.cancel());
    unawaited(_audioStateSubscription?.cancel());
    unawaited(_metronomeTickSubscription?.cancel());
    unawaited(_metronomePlayingSubscription?.cancel());
    unawaited(_earableButtonSubscription?.cancel());
    _earableButtonClickTimer?.cancel();
    cadenceMediaHandler.detach();
    unawaited(_audioController?.dispose());
    unawaited(_metronomeController?.dispose());
    unawaited(_interviewAudioSub?.cancel());
    unawaited(_interviewAudioRecorder?.dispose());
    _ppgFilter?.dispose();
    _runSessionTicker?.cancel();
    _runSessionController?.dispose();
    _cancelTrialRawSubscriptions();
    unawaited(_selectedHrSubscription?.cancel());
    unawaited(_openEarableHrSubscription?.cancel());
    unawaited(_cadenceSubscription?.cancel());
    unawaited(_runSessionStateSub?.cancel());
    _adaptiveController = null;
    unawaited(_trialRecorder?.abandon(reason: 'page_disposed'));
    unawaited(_sessionCueService?.dispose());
    super.dispose();
  }

  double _configureSensorForStreaming(
    Sensor sensor,
    SensorConfigurationProvider configProvider, {
    required double fallbackFrequency,
    required int targetFrequencyHz,
  }) {
    final configuration = sensor.relatedConfigurations.firstOrNull;
    if (configuration == null) {
      return fallbackFrequency;
    }

    if (configuration is ConfigurableSensorConfiguration &&
        configuration.availableOptions.contains(StreamSensorConfigOption())) {
      configProvider.addSensorConfigurationOption(
        configuration,
        StreamSensorConfigOption(),
        markPending: false,
      );
    }

    final values = configProvider.getSensorConfigurationValues(
      configuration,
      distinct: true,
    );
    SensorConfigurationValue? appliedValue;
    if (values.isNotEmpty) {
      appliedValue = _selectBestConfigurationValue(
        values,
        targetFrequencyHz: targetFrequencyHz,
      );
      configProvider.addSensorConfiguration(
        configuration,
        appliedValue,
        markPending: false,
      );
    }

    final selectedValue =
        configProvider.getSelectedConfigurationValue(configuration) ??
            appliedValue;
    if (selectedValue != null) {
      configuration.setConfiguration(selectedValue);
    }

    if (selectedValue is SensorFrequencyConfigurationValue) {
      return selectedValue.frequencyHz;
    }

    return fallbackFrequency;
  }

  ({double low, double high, double center, String sourceLabel})
      _adaptiveTargetBounds() {
    final margin = _settings.outsideZoneMarginBpm;
    final manualTarget = _settings.manualTargetHeartRateBpm;

    if (manualTarget != null && manualTarget > 0 && manualTarget.isFinite) {
      return (
        low: (manualTarget - margin).clamp(0, double.infinity).toDouble(),
        high: (manualTarget + margin).toDouble(),
        center: manualTarget.toDouble(),
        sourceLabel: 'manual',
      );
    }

    final zone = _settings.targetHeartRateZone;
    final effectiveMaxHeartRate = _settings.effectiveMaxHeartRate;
    final restingHeartRateBpm = _settings.restingHeartRateBpm;
    final low = zone.lowerBpmBound(
          effectiveMaxHeartRate,
          restingHeartRateBpm: restingHeartRateBpm,
        ) -
        margin;
    final high = (zone.upperBpmBound(
              effectiveMaxHeartRate,
              restingHeartRateBpm: restingHeartRateBpm,
            ) ??
            effectiveMaxHeartRate.toDouble()) +
        margin;
    final center = zone.targetCenterBpm(
      effectiveMaxHeartRate,
      restingHeartRateBpm: restingHeartRateBpm,
    );

    return (
      low: low,
      high: high,
      center: center,
      sourceLabel: zone.label,
    );
  }

  bool _isCadenceUsableForAdaptiveClamp(
    double? cadenceSpm,
    CadenceQuality? quality,
  ) {
    if (cadenceSpm == null || !cadenceSpm.isFinite) return false;
    if (cadenceSpm < 70 || cadenceSpm > 240) return false;
    switch (quality) {
      case CadenceQuality.good:
      case CadenceQuality.fair:
        return true;
      default:
        return false;
    }
  }

  SensorConfigurationValue _selectBestConfigurationValue(
    List<SensorConfigurationValue> values, {
    required int targetFrequencyHz,
  }) {
    final frequencyValues =
        values.whereType<SensorFrequencyConfigurationValue>().toList();
    if (frequencyValues.isEmpty) {
      return values.first;
    }

    SensorFrequencyConfigurationValue? nextBigger;
    SensorFrequencyConfigurationValue? maxValue;
    for (final value in frequencyValues) {
      if (maxValue == null || value.frequencyHz > maxValue.frequencyHz) {
        maxValue = value;
      }
      if (value.frequencyHz >= targetFrequencyHz &&
          (nextBigger == null || value.frequencyHz < nextBigger.frequencyHz)) {
        nextBigger = value;
      }
    }

    return nextBigger ?? maxValue ?? values.first;
  }

  List<double>? _sensorValuesAsDoubles(SensorValue data) {
    if (data is SensorDoubleValue) {
      return data.values;
    }
    if (data is SensorIntValue) {
      return data.values
          .map((value) => value.toDouble())
          .toList(growable: false);
    }
    return null;
  }

  PpgOpticalSample? _extractPpgOpticalSample(
    Sensor sensor,
    SensorValue data,
    List<double> values,
  ) {
    if (values.isEmpty) {
      return null;
    }

    int? findAxisIndex(List<String> keywords) {
      for (var i = 0; i < sensor.axisNames.length; i++) {
        final axis = sensor.axisNames[i].toLowerCase();
        if (keywords.any(axis.contains)) {
          return i;
        }
      }
      return null;
    }

    double valueAt(int? index, double fallback) {
      if (index != null && index >= 0 && index < values.length) {
        return values[index];
      }
      return fallback;
    }

    final fallbackRed = values[0];
    final fallbackIr = values.length > 1 ? values[1] : fallbackRed;
    final fallbackGreen = values.length > 2 ? values[2] : fallbackRed;
    final fallbackAmbient = values.length > 3 ? values[3] : 0.0;

    // Usually channels are [red, ir, green, ambient], but we prefer axis-name
    // matching when available to avoid firmware-order mismatches.
    final red = valueAt(findAxisIndex(['red']), fallbackRed);
    final ir = valueAt(findAxisIndex(['ir', 'infrared']), fallbackIr);
    final green = valueAt(findAxisIndex(['green']), fallbackGreen);
    final ambient = valueAt(findAxisIndex(['ambient']), fallbackAmbient);

    return PpgOpticalSample(
      timestamp: data.timestamp,
      red: red,
      ir: ir,
      green: green,
      ambient: ambient,
    );
  }

  PpgMotionSample _extractImuMotionSample(
    Sensor sensor,
    SensorValue data,
    List<double> values,
  ) {
    int? findAxisIndex(List<String> keywords) {
      for (var i = 0; i < sensor.axisNames.length; i++) {
        final axis = sensor.axisNames[i].toLowerCase();
        if (keywords.any(axis.contains)) {
          return i;
        }
      }
      return null;
    }

    double valueAt(int? index, double fallback) {
      if (index != null && index >= 0 && index < values.length) {
        return values[index];
      }
      return fallback;
    }

    final fallbackX = values.isNotEmpty ? values[0] : 0.0;
    final fallbackY = values.length > 1 ? values[1] : 0.0;
    final fallbackZ = values.length > 2 ? values[2] : 0.0;

    final x = valueAt(findAxisIndex(['x']), fallbackX);
    final y = valueAt(findAxisIndex(['y']), fallbackY);
    final z = valueAt(findAxisIndex(['z']), fallbackZ);

    return PpgMotionSample(
      timestamp: data.timestamp,
      x: x,
      y: y,
      z: z,
    );
  }

  PpgTemperatureSample? _extractOpticalTemperatureSample(
    Sensor sensor,
    SensorValue data,
    List<double> values,
  ) {
    if (values.isEmpty) {
      return null;
    }

    int? findAxisIndex(List<String> keywords) {
      for (var i = 0; i < sensor.axisNames.length; i++) {
        final axis = sensor.axisNames[i].toLowerCase();
        if (keywords.any(axis.contains)) {
          return i;
        }
      }
      return null;
    }

    final axisIndex = findAxisIndex(['temp', 'temperature']) ?? 0;
    if (axisIndex < 0 || axisIndex >= values.length) {
      return null;
    }
    final celsius = values[axisIndex];
    if (!celsius.isFinite) {
      return null;
    }
    return PpgTemperatureSample(
      timestamp: data.timestamp,
      celsius: celsius,
    );
  }

  Future<void> _openSettings() async {
    final nextSettings =
        await Navigator.of(context).push<CadenceProfileSettings>(
      platformPageRoute<CadenceProfileSettings>(
        context: context,
        builder: (context) => CadenceSettingsPage(
          initialSettings: _settings,
          onRecordRestingHeartRateSnapshot:
              _captureRestingHeartRateSnapshot,
          restingHeartRateSnapshotLabel:
              _restingHeartRateSnapshotLabel(),
        ),
      ),
    );
    if (nextSettings == null || !mounted) {
      return;
    }
    final previousDetectorMode = _settings.cadenceDetectorMode;
    setState(() {
      _settings = nextSettings;
    });
    if (nextSettings.cadenceDetectorMode != previousDetectorMode) {
      _configureCadencePipeline();
    }
    // Update controller manual step without reconstructing player.
    _audioController?.updateManualTempoStepBpm(_settings.manualTempoStepBpm);
    unawaited(
      _audioController?.setVolumePercent(_settings.assetAudioVolumePercent),
    );
    unawaited(_syncMetronomeSettings());
    // Recreate run session controller if it's safe (not active).
    final phase = _runSessionController?.currentPhase;
    final canRecreate = phase == null ||
        phase == RunSessionPhase.setup ||
        phase == RunSessionPhase.completed ||
        phase == RunSessionPhase.earlyStopped;
    if (canRecreate) {
      _createRunSessionController(_debugSessionMode);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Session timings updated.')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Session timing changes apply to the next session.'),
        ),
      );
    }
  }

  Future<void> _syncMetronomeSettings() async {
    final controller = _metronomeController;
    if (controller == null) {
      return;
    }
    await controller
        .updateBpm(_audioEffectiveBpm > 0 ? _audioEffectiveBpm : 120);
    await controller.updateVolumePercent(_settings.metronomeVolumePercent);
    await controller.updateTimeSignature(_settings.metronomeTimeSignature);
    await controller.updateSoundAssets(
      mainAsset: MetronomeSoundCatalog.byIdOrDefault(
        _settings.metronomeMainAssetId,
        accent: false,
      ),
      accentAsset: MetronomeSoundCatalog.byIdOrDefault(
        _settings.metronomeAccentAssetId,
        accent: true,
      ),
    );
    controller.updateTickLoggingEnabled(_settings.metronomeTickLoggingEnabled);
    if (mounted) {
      setState(() {
        _metronomeBpm = controller.bpm;
        _metronomePlaying = controller.isPlaying;
      });
    }
  }

  Future<void> _openSessionAnalysis() async {
    if (_runSessionController?.state.started == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Session analysis is unavailable during an active session.'),
        ),
      );
      return;
    }
    final baseDirectory = await _cadenceRecordingBaseDirectory();
    if (!mounted) return;
    final selection =
        await Navigator.of(context).push<SessionAnalysisSelection>(
      platformPageRoute<SessionAnalysisSelection>(
        context: context,
        builder: (context) => SessionAnalysisPage(
          baseDirectory: baseDirectory,
          profileSettings: _settings,
        ),
      ),
    );
    if (selection == null || !mounted) return;
    setState(() {
      _settings = _settings.copyWith(
        targetHeartRateZone: selection.zone,
        manualTargetHeartRateBpm: selection.manualTargetHeartRateBpm,
      );
    });
    _createRunSessionController(_debugSessionMode);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Target applied to the next session.')),
    );
  }

  // Future<void> _playPauseAudio() async {
  //   final controller = _audioController;
  //   if (controller == null) {
  //     return;
  //   }
  //   if (_audioPlaybackState == AudioPlaybackState.playing) {
  //     await controller.pause();
  //   } else {
  //     await controller.play();
  //   }
  // }

  Future<void> _playAudio() async {
    await cadenceMediaHandler.play();
  }

  Future<void> _pauseAudio() async {
    await cadenceMediaHandler.pause();
  }

  Future<void> _stopAudio() async {
    await cadenceMediaHandler.stop();
  }

  Future<void> _nextAudioTrack() async {
    await cadenceMediaHandler.skipToNext();
  }

  Future<void> _previousAudioTrack() async {
    await cadenceMediaHandler.skipToPrevious();
  }

  Future<void> _slowerAudio() async {
    await cadenceMediaHandler.rewind();
  }

  Future<void> _fasterAudio() async {
    await cadenceMediaHandler.fastForward();
  }

  Future<void> _selectManualBaseBpm(int bpm) async {
    final controller = _audioController;
    if (controller == null) return;
    final group = AudioTrackCatalog.tracksByBpm(bpm);
    if (group.isEmpty) return;
    final first = group.first;
    // Controller._loadTrack preserves playing/paused intent; just select.
    await controller.selectTrackWithSpeed(first, 1.0);
  }

  String _formatBpmValue(double bpm) {
    final rounded = bpm.roundToDouble();
    if ((bpm - rounded).abs() < 0.05) {
      return rounded.toStringAsFixed(0);
    }
    return bpm.toStringAsFixed(1);
  }

  Widget _researchTargetCard(BuildContext context) {
    final targetZone = _settings.targetHeartRateZone;
    final effectiveMaxHeartRate = _settings.effectiveMaxHeartRate;
    final manualOverride = _settings.manualTargetHeartRateBpm;
    final restingHeartRateBpm = _settings.restingHeartRateBpm;
    final targetCenterBpm = targetZone.targetCenterBpm(
      effectiveMaxHeartRate,
      restingHeartRateBpm: restingHeartRateBpm,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.track_changes_rounded,
                  size: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  'Research Target',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Participant ID: ${_settings.participantId}'),
            Text(
              'Active HRmax: $effectiveMaxHeartRate BPM (${_settings.hrMaxSource.serializedLabel})',
            ),
            Text(
              'Resting HR: ${restingHeartRateBpm ?? 'not set'}${restingHeartRateBpm == null ? '' : ' BPM'}',
            ),
            Text(
              'Selected target zone: ${targetZone.label} (${targetZone.description})',
            ),
            Text('Zone percentage range: ${targetZone.percentageRangeLabel()}'),
            Text(
              'Calculated BPM bounds: ${targetZone.bpmRangeLabel(
                effectiveMaxHeartRate,
                restingHeartRateBpm: restingHeartRateBpm,
              )}',
            ),
            Text('Target center: ${_formatBpmValue(targetCenterBpm)} BPM'),
            const SizedBox(height: 4),
            Text(
              manualOverride != null && manualOverride > 0
                  ? 'Manual target override: $manualOverride BPM (research override, not medical advice)'
                  : 'Manual target override: none',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  (String, String, IconData, Color) _presentCadenceQuality(
    CadenceQuality quality,
    ColorScheme colors,
  ) {
    switch (quality) {
      case CadenceQuality.unavailable:
        return (
          'Unavailable',
          'No stable cadence estimate yet. Keep the wearable moving for a few seconds.',
          Icons.hourglass_empty_rounded,
          colors.onSurfaceVariant,
        );
      case CadenceQuality.poor:
        return (
          'Poor',
          'Cadence is too noisy or inconsistent to trust yet.',
          Icons.signal_cellular_connected_no_internet_4_bar_rounded,
          colors.error,
        );
      case CadenceQuality.fair:
        return (
          'Fair',
          'Cadence is usable for testing, but still somewhat noisy.',
          Icons.network_check_rounded,
          Colors.orange.shade700,
        );
      case CadenceQuality.good:
        return (
          'Good',
          'Cadence is stable enough for live testing.',
          Icons.check_circle_rounded,
          Colors.green.shade700,
        );
    }
  }

  HeartRateReading _buildHeartRateReading(
    double? bpm, {
    required int sourceTimestamp,
    required bool highQuality,
    List<int>? rrIntervalsMs,
    double? rmssdMs,
    double? sdnnMs,
  }) {
    final now = DateTime.now();
    if (bpm == null || !bpm.isFinite) {
      return HeartRateReading.unavailable(
        sourceTimestamp: sourceTimestamp,
        receivedAt: now,
      );
    }

    return HeartRateReading(
      beatsPerMinute: bpm,
      sourceTimestamp: sourceTimestamp,
      receivedAt: now,
      isFresh: true,
      isHighQuality: highQuality,
      rrIntervalsMs: rrIntervalsMs,
      rmssdMs: rmssdMs,
      sdnnMs: sdnnMs,
    );
  }

  /// Builds a Polar H10 heart rate reading stream by extracting the real
  /// HeartRateSensor from the Polar wearable and converting the sensor values.
  Stream<HeartRateReading> _buildPolarHeartRateStream(Wearable polarWearable) {
    try {
      // Extract the SensorManager capability from the Polar wearable
      if (!polarWearable.hasCapability<SensorManager>()) {
        return Stream.empty();
      }

      final sensorManager = polarWearable.requireCapability<SensorManager>();
      final sensors = sensorManager.sensors;

      // Find the HeartRateSensor among available sensors
      HeartRateSensor? hrSensor;
      HeartRateVariabilitySensor? hrvSensor;
      for (final sensor in sensors) {
        if (sensor is HeartRateSensor) {
          hrSensor = sensor;
        } else if (sensor is HeartRateVariabilitySensor) {
          hrvSensor = sensor;
        }
      }

      if (hrSensor == null) {
        return Stream.empty();
      }

      final controller = StreamController<HeartRateReading>.broadcast();
      StreamSubscription<HeartRateSensorValue>? hrSubscription;
      StreamSubscription<HeartRateVariabilitySensorValue>? hrvSubscription;
      HeartRateVariabilitySensorValue? latestHrv;

      controller.onListen = () {
        hrvSubscription = hrvSensor?.sensorStream.listen((value) {
          latestHrv = value;
        });
        hrSubscription = hrSensor!.sensorStream.listen(
          (sensorValue) {
            final bpm = sensorValue.heartRateBpm.toDouble();
            final hrv = latestHrv;
            controller.add(
              _buildHeartRateReading(
                bpm,
                sourceTimestamp: sensorValue.timestamp,
                highQuality: true,
                rrIntervalsMs: hrv?.rrIntervalsMs,
                rmssdMs: hrv?.rmssd,
                sdnnMs: hrv?.sdnn,
              ),
            );
          },
          onError: controller.addError,
        );
      };
      controller.onCancel = () async {
        await hrSubscription?.cancel();
        await hrvSubscription?.cancel();
      };
      return controller.stream;
    } catch (e) {
      // If sensor extraction fails, return empty stream
      return Stream.empty();
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayPpgSignalStream = _displayPpgSignalStream;
    final heartRateStream = _heartRateStream;
    final selectedHeartRateStream = _selectedHeartRateStream;
    final signalQualityStream = _signalQualityStream;
    final cadenceReadingStream = _cadenceReadingStream;
    // In Polar-only mode: only need heartRateStream and selectedHeartRateStream
    // In PPG mode: need all PPG-derived streams plus HR/cadence
    final isPolarOnlyMode = widget.ppgSensor == null;
    final isReady = isPolarOnlyMode
        ? heartRateStream != null && selectedHeartRateStream != null
        : displayPpgSignalStream != null &&
            heartRateStream != null &&
            signalQualityStream != null;

    return Scaffold(
      endDrawer: _buildCadenceMenuDrawer(context),
      appBar: AppBar(
        title: const Text('Cadence Control'),
        actions: [
          Builder(
            builder: (context) => IconButton(
              tooltip: 'Menu',
              icon: const Icon(Icons.menu),
              onPressed: () => Scaffold.of(context).openEndDrawer(),
            ),
          ),
        ],
      ),
      body: !isReady
          ? const Center(child: PlatformCircularProgressIndicator())
          : _buildContent(
              context,
              displayPpgSignalStream,
              heartRateStream,
              signalQualityStream,
              cadenceReadingStream,
              selectedHeartRateStream,
            ),
    );
  }

  Widget _buildCadenceMenuDrawer(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    colorScheme.primary,
                    colorScheme.primaryContainer,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Text(
                  'Cadence Control',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: colorScheme.onPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.tune_rounded),
              title: const Text('Settings'),
              subtitle: const Text('Adjust profile and controller options'),
              onTap: () {
                Navigator.of(context).pop();
                _openSettings();
              },
            ),
            ListTile(
              leading: const Icon(Icons.analytics_outlined),
              title: const Text('Session Analysis'),
              subtitle: const Text('Review stored trial sessions'),
              onTap: () {
                Navigator.of(context).pop();
                _openSessionAnalysis();
              },
            ),
            SwitchListTile.adaptive(
              secondary: const Icon(Icons.bug_report_outlined),
              title: const Text('Debug/Test Mode'),
              subtitle: Text(
                _debugSessionMode
                    ? 'Debug timings are enabled'
                    : 'Use production session timings',
              ),
              value: _debugSessionMode,
              onChanged: (value) {
                Navigator.of(context).pop();
                _toggleDebugSessionMode(value);
              },
            ),
            ListTile(
              leading: const Icon(Icons.info_outline_rounded),
              title: const Text('About'),
              subtitle: const Text('Research disclaimer and credits'),
              onTap: () {
                Navigator.of(context).pop();
                _showAboutDialog();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _toggleDebugSessionMode(bool enabled) {
    if (_runSessionController?.state.started == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Cannot toggle debug mode during an active session',
          ),
        ),
      );
      return;
    }

    setState(() {
      _debugSessionMode = enabled;
    });
    _createRunSessionController(_debugSessionMode);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _debugSessionMode
              ? 'Debug session timings enabled'
              : 'Debug session timings disabled',
        ),
      ),
    );
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('About'),
        content: const Text(
          'This app is part of a research study on cadence and heart rate control. \n\n'
          'Research prototype. Not a medical device. Use under supervision. \n\n'
          'Uses sound assets from following artists from Freesound.org under their respective licenses: \n'
          'Alban Gogh, dcpixelwelt, ceton, kamhunt, onu23, looksmusic, thisisbeatkitchen, topsecretmusicnetwork, beetpro, sounduniversestudio',
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    Stream<(int, double)>? displayPpgSignalStream,
    Stream<double?>? heartRateStream,
    Stream<PpgSignalQuality>? signalQualityStream,
    Stream<CadenceReading>? cadenceReadingStream,
    Stream<SelectedHeartRateReading>? selectedHeartRateStream,
  ) {
    final TrialInterviewAudioMetadata? interviewAudioState =
        _currentInterviewAudioMetadata();
    final bool interviewAudioRecording =
        interviewAudioState?.status == TrialInterviewAudioStatus.recording;

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
      children: [
        DeviceRow(
          group: WearableDisplayGroup.single(wearable: widget.wearable),
        ),
        const SizedBox(height: 12),
        _CompanionWearableCard(
          primaryWearableName: widget.wearable.name,
          polarCompanionWearableName: widget.polarCompanionWearable?.name,
        ),
        const SizedBox(height: 12),
        const SizedBox(height: 12),
        _researchTargetCard(context),
        const SizedBox(height: 12),
        if (_runSessionController != null && _sessionCueService != null) ...[
          if (_debugSessionMode)
            const Padding(
              padding: EdgeInsets.only(bottom: 8.0),
              child: Text(
                'Debug session timings enabled',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.orange,
                ),
              ),
            ),
          RunSessionCard(
            controller: _runSessionController!,
            cueService: _sessionCueService!,
            audioController: _audioController,
            metronomeController: _metronomeController,
            onAudioWarning: _recordMetronomeWarning,
            profileSettings: _settings,
            debugMode: _debugSessionMode,
            onNewSession: _handleNewSession,
            canCompleteSession: !interviewAudioRecording,
            externalQuestionnaireUrl:
                _trialExternalQuestionnaireStatus?.generatedUrl,
            externalQuestionnaireStatus: _trialExternalQuestionnaireStatus,
            onOpenExternalQuestionnaire: _openExternalQuestionnaire,
            onMarkExternalQuestionnaireCompleted:
                _markExternalQuestionnaireCompleted,
            onSkipExternalQuestionnaire: _skipExternalQuestionnaire,
            onCompleteSession: _completeTrialSession,
            onRecordRestingHeartRateSnapshot: _recordRestingHeartRateSnapshot,
            restingHeartRateSnapshotLabel: _restingHeartRateSnapshotLabel(),
          ),
          if (_settings.interviewAudioEnabled &&
              (interviewAudioState != null &&
                  (_runSessionController?.currentPhase ==
                          RunSessionPhase.feedback ||
                      _runSessionController?.currentPhase ==
                          RunSessionPhase.completed ||
                      _runSessionController?.currentPhase ==
                          RunSessionPhase.earlyStopped ||
                      interviewAudioRecording))) ...[
            const SizedBox(height: 8),
            _buildInterviewAudioCard(context, interviewAudioState),
          ],
          const SizedBox(height: 8),
          Builder(
            builder: (context) {
              final TrialRecordingState recorderState =
                  _trialRecorder?.state ?? const TrialRecordingState.idle();
              return Text(
                'Recording: ${recorderState.phase.name} | '
                'Folder: ${recorderState.sessionDirectoryPath ?? '--'} | '
                'Samples: ${recorderState.sampleCount}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              );
            },
          ),
          const SizedBox(height: 8),
          if (_settings.showAdaptiveDebug)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Controller: ${_lastAdaptiveDecision?.action.name ?? 'waiting'}',
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Reason: ${_lastAdaptiveDecision?.reason ?? 'no decision yet'}',
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Phase: ${_runSessionController?.currentPhase.name ?? 'unknown'}',
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Condition: ${_runSessionController?.studyCondition.name ?? 'unknown'}',
                    ),
                    const SizedBox(height: 4),
                    // Text(
                    //     'Smoothed HR: ${_lastAdaptiveDecision!.smoothedHr?.toStringAsFixed(1) ?? '--'}',),
                    // const SizedBox(height: 4),
                    // Text(
                    //     'HR error: ${_lastAdaptiveDecision!.hrErrorFromCenter?.toStringAsFixed(1) ?? '--'}',),
                    // const SizedBox(height: 4),
                    // Text(
                    //     'Trend: ${_lastAdaptiveDecision!.hrTrendBpmPerMinute?.toStringAsFixed(2) ?? '--'} bpm/min',),
                    // const SizedBox(height: 4),
                    // Text(
                    //     'Requested BPM: ${_lastAdaptiveDecision!.requestedEffectiveBpm.toStringAsFixed(1)}',),
                    // const SizedBox(height: 4),
                    Text(
                      'Selected HR: ${_latestSelectedHrBpm?.toStringAsFixed(1) ?? '--'}',
                    ),
                    const SizedBox(height: 4),
                    Text('HR valid: $_latestSelectedHrValid'),
                    const SizedBox(height: 4),
                    Text(
                      'Cadence: ${_latestMeasuredCadenceSpm?.toStringAsFixed(1) ?? '--'}',
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Cadence quality: ${_latestCadenceQuality?.name ?? '--'}',
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Cadence detector: ${_latestCadenceDetectorLabel ?? _settings.cadenceDetectorMode.label}',
                    ),
                    const SizedBox(height: 4),
                    Text('Current effective BPM: $_audioEffectiveBpm'),
                    const SizedBox(height: 4),
                    Text(
                      'Current base BPM: ${_currentAudioTrack?.baseBpm ?? '--'}',
                    ),
                  ],
                ),
              ),
            ),
        ],
        const SizedBox(height: 8),
        _CadenceCard(
          cadenceStream: cadenceReadingStream,
          hasAccelerometer: widget.accelerometerSensor != null,
        ),
        const SizedBox(height: 12),
        if (selectedHeartRateStream != null)
          _DualHrCard(
            selectedHeartRateStream: selectedHeartRateStream,
            hasPolarCompanion: widget.polarCompanionWearable != null,
          ),
        const SizedBox(height: 12),
        StreamBuilder<PpgSignalQuality>(
          stream: signalQualityStream,
          initialData: PpgSignalQuality.unavailable,
          builder: (context, snapshot) {
            final quality = snapshot.data ?? PpgSignalQuality.unavailable;
            return _SignalQualityCard(quality: quality);
          },
        ),
        const SizedBox(height: 12),
        if (heartRateStream != null)
          StreamBuilder<double?>(
            stream: heartRateStream,
            builder: (context, snapshot) {
              final bpm = snapshot.data;
              final zone = bpm != null && bpm.isFinite
                  ? classifyHeartRateZone(
                      bpm,
                      _settings.effectiveMaxHeartRate,
                      restingHeartRateBpm: _settings.restingHeartRateBpm,
                    )
                      .label
                  : '--';
              return _MetricCard(
                title: 'Heart-Rate Zone',
                icon: Icons.flag_rounded,
                value: zone,
                unit: '',
                subtitle: 'Heart-Rate Zone',
              );
            },
          ),
        const SizedBox(height: 12),
        StreamBuilder<double?>(
          stream: heartRateStream,
          builder: (context, snapshot) {
            final bpm = snapshot.data;
            return _MetricCard(
              title: 'OpenEarable Heart Rate',
              subtitle: 'Beats Per Minute (BPM)',
              icon: Icons.favorite_rounded,
              value:
                  bpm != null && bpm.isFinite ? bpm.toStringAsFixed(0) : '--',
              unit: 'BPM',
            );
          },
        ),
        const SizedBox(height: 12),
        if (displayPpgSignalStream != null) ...[
          const SizedBox(height: 12),
          _SignalPanelCard(
            title: 'OpenEarable PPG Baseline (filtered)',
            subtitle:
                'Live PPG, with band-pass filter (0.5-3.2 Hz); baseline optical heart-rate signal',
            icon: Icons.show_chart_rounded,
            chartStream: displayPpgSignalStream,
            timestampExponent: widget.ppgSensor!.timestampExponent,
            fixedMeasureMin: null,
            fixedMeasureMax: null,
          ),
          const SizedBox(height: 12),
        ],
        _BundledAudioControlCard(
          track: _currentAudioTrack,
          playbackSpeed: _audioPlaybackSpeed,
          effectiveBpm: _audioEffectiveBpm,
          playbackState: _audioPlaybackState,
          audioOutputMode: _settings.audioOutputMode,
          assetAudioVolumePercent: _settings.assetAudioVolumePercent,
          metronomeVolumePercent: _settings.metronomeVolumePercent,
          metronomeBpm: _metronomeBpm,
          metronomeTimeSignature: _settings.metronomeTimeSignature,
          metronomePlaying: _metronomePlaying,
          onPrevious: _previousAudioTrack,
          // onPlayPause: _playPauseAudio,
          onPlay: _playAudio,
          onPause: _pauseAudio,
          onStop: _stopAudio,
          onNext: _nextAudioTrack,
          onSlower: _slowerAudio,
          onFaster: _fasterAudio,
          onSelectBaseBpm: _selectManualBaseBpm,
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.warning_amber_rounded,
                size: 13,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'This view is for demonstration purposes only. It is not a medical device and must not be used for diagnosis, treatment, or emergency decisions.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BundledAudioControlCard extends StatelessWidget {
  final AudioTrack? track;
  final double playbackSpeed;
  final int effectiveBpm;
  final AudioPlaybackState playbackState;
  final CadenceAudioOutputMode audioOutputMode;
  final int assetAudioVolumePercent;
  final int metronomeVolumePercent;
  final int metronomeBpm;
  final int metronomeTimeSignature;
  final bool metronomePlaying;
  final VoidCallback onPrevious;
  // final VoidCallback onPlayPause;
  final VoidCallback onPlay;
  final VoidCallback onPause;
  final VoidCallback onStop;
  final VoidCallback onNext;
  final VoidCallback onSlower;
  final VoidCallback onFaster;
  final ValueChanged<int>? onSelectBaseBpm;

  const _BundledAudioControlCard({
    required this.track,
    required this.playbackSpeed,
    required this.effectiveBpm,
    required this.playbackState,
    required this.audioOutputMode,
    required this.assetAudioVolumePercent,
    required this.metronomeVolumePercent,
    required this.metronomeBpm,
    required this.metronomeTimeSignature,
    required this.metronomePlaying,
    required this.onPrevious,
    // required this.onPlayPause,
    required this.onPlay,
    required this.onPause,
    required this.onStop,
    required this.onNext,
    required this.onSlower,
    required this.onFaster,
    this.onSelectBaseBpm,
  });

  @override
  Widget build(BuildContext context) {
    final trackLabel = track?.displayName ?? 'No bundled track loaded';
    final baseBpmLabel = track?.baseBpm.toString() ?? '--';
    final speedLabel = playbackSpeed.toStringAsFixed(2);
    final effectiveLabel = effectiveBpm > 0 ? effectiveBpm.toString() : '--';
    // final playPauseLabel =
    //     playbackState == AudioPlaybackState.playing ? 'Pause' : 'Play';
    // final playPauseIcon = playbackState == AudioPlaybackState.playing
    //     ? Icons.pause_rounded
    //     : Icons.play_arrow_rounded;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.library_music_rounded,
                  size: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  'Bundled Audio',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(trackLabel),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _AudioStatChip(label: 'Base BPM', value: baseBpmLabel),
                _AudioStatChip(label: 'Speed', value: '$speedLabel x'),
                _AudioStatChip(label: 'Effective BPM', value: effectiveLabel),
                _AudioStatChip(label: 'Mode', value: audioOutputMode.label),
                _AudioStatChip(
                  label: 'Music volume',
                  value: '$assetAudioVolumePercent%',
                ),
                _AudioStatChip(
                  label: 'Metronome',
                  value: metronomePlaying ? 'playing' : 'paused',
                ),
                _AudioStatChip(
                  label: 'Metronome BPM',
                  value: metronomeBpm > 0 ? metronomeBpm.toString() : '--',
                ),
                _AudioStatChip(
                  label: 'Click volume',
                  value: '$metronomeVolumePercent%',
                ),
                _AudioStatChip(
                  label: 'Signature',
                  value: metronomeTimeSignature < 2
                      ? 'no accents'
                      : '$metronomeTimeSignature',
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Compact base-BPM selector derived from bundled catalog. Selecting
            // a bucket picks the first track in that BPM and sets speed 1.0x.
            Builder(
              builder: (context) {
                final bpms = AudioTrackCatalog.allTracks
                    .map((t) => t.baseBpm)
                    .toSet()
                    .toList()
                  ..sort();
                if (bpms.isEmpty) return const SizedBox.shrink();
                final selected = track?.baseBpm ?? bpms.first;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Text('Base BPM:'),
                    const SizedBox(width: 8),
                    DropdownButton<int>(
                      value: selected,
                      items: bpms
                          .map(
                            (b) => DropdownMenuItem<int>(
                              value: b,
                              child: Text(b.toString()),
                            ),
                          )
                          .toList(growable: false),
                      onChanged: onSelectBaseBpm == null
                          ? null
                          : (v) {
                              if (v != null) onSelectBaseBpm?.call(v);
                            },
                    ),
                    _AudioStatChip(
                      label: 'State',
                      value: playbackState.name,
                    ),
                  ],
                );
              },
            ),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: onPlay,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Play'),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: onPause,
                      icon: const Icon(Icons.pause_rounded),
                      label: const Text('Pause'),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: onStop,
                      icon: const Icon(Icons.stop_rounded),
                      label: const Text('Stop'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: onPrevious,
                      icon: const Icon(Icons.skip_previous_rounded),
                      label: const Text('Previous'),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: onNext,
                      icon: const Icon(Icons.skip_next_rounded),
                      label: const Text('Next'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: onSlower,
                      icon: const Icon(Icons.remove_rounded),
                      label: const Text('Slower'),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: onFaster,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Faster'),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AudioStatChip extends StatelessWidget {
  final String label;
  final String value;

  const _AudioStatChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Text(
        '$label: $value',
        style: Theme.of(context).textTheme.labelMedium,
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final String value;
  final String unit;

  const _MetricCard({
    required this.title,
    required this.icon,
    required this.value,
    required this.unit,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  value,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                if (unit.isNotEmpty) ...[
                  const SizedBox(width: 4),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(
                      unit,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CadenceCard extends StatelessWidget {
  final Stream<CadenceReading>? cadenceStream;
  final bool hasAccelerometer;

  const _CadenceCard({
    required this.cadenceStream,
    required this.hasAccelerometer,
  });

  @override
  Widget build(BuildContext context) {
    final state = context.findAncestorStateOfType<_CadenceControlPageState>();
    final colorScheme = Theme.of(context).colorScheme;

    return StreamBuilder<CadenceReading>(
      stream: cadenceStream,
      builder: (context, snapshot) {
        final reading = snapshot.data;
        final quality = reading?.quality ?? CadenceQuality.unavailable;
        final (label, hint, icon, color) = state != null
            ? state._presentCadenceQuality(quality, colorScheme)
            : (
                'Unavailable',
                'No stable cadence estimate yet.',
                Icons.hourglass_empty_rounded,
                colorScheme.onSurfaceVariant,
              );
        final cadenceText = reading?.stepsPerMinute?.isFinite == true
            ? reading!.stepsPerMinute!.toStringAsFixed(0)
            : '--';
        final sampleRateText = reading?.estimatedSampleRateHz.isFinite == true
            ? reading!.estimatedSampleRateHz.toStringAsFixed(1)
            : '--';
        final periodicityText = reading?.periodicityScore.isFinite == true
            ? reading!.periodicityScore.toStringAsFixed(2)
            : '--';
        final activityText = reading?.signalActivityLevel.isFinite == true
            ? reading!.signalActivityLevel.toStringAsFixed(3)
            : '--';
        final peakErrorText = reading?.peakAgreementErrorSpm.isFinite == true
            ? reading!.peakAgreementErrorSpm.toStringAsFixed(1)
            : '--';
        final showJerkDiagnostics = state?._settings.cadenceDetectorMode ==
            CadenceDetectorMode.optimizedEarableJerk;

        return Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.directions_run_rounded,
                      size: 18,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Cadence (OpenEarable IMU)',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Cadence detector: ${state?._latestCadenceDetectorLabel ?? state?._settings.cadenceDetectorMode.label ?? 'Legacy detector'}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 8),
                if (!hasAccelerometer) ...[
                  Text(
                    'Connect an accelerometer to test live cadence estimation.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
                ] else ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cadenceText,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'Steps Per Minute (SPM)',
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        child: Text(
                          label,
                          style:
                              Theme.of(context).textTheme.labelLarge?.copyWith(
                                    color: color,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    hint,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _CadenceMetricChip(
                        label: 'Sample rate',
                        value: '$sampleRateText Hz',
                      ),
                      _CadenceMetricChip(
                        label: 'Periodicity',
                        value: periodicityText,
                      ),
                      _CadenceMetricChip(
                        label: 'Activity',
                        value: activityText,
                      ),
                      _CadenceMetricChip(
                        label: 'Peak error',
                        value: '$peakErrorText SPM',
                      ),
                      if (showJerkDiagnostics) ...[
                        _CadenceMetricChip(
                          label: 'Events',
                          value: '${reading?.acceptedEventCount ?? 0}',
                        ),
                        _CadenceMetricChip(
                          label: 'Gyro gate',
                          value: reading?.headMotionArtifactActive == true
                              ? 'Active'
                              : 'Clear',
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    reading == null
                        ? 'Warming up the rolling window...'
                        : 'Source timestamp: ${reading.sourceTimestamp}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CadenceMetricChip extends StatelessWidget {
  final String label;
  final String value;

  const _CadenceMetricChip({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _DualHrCard extends StatelessWidget {
  final Stream<SelectedHeartRateReading>? selectedHeartRateStream;
  final bool hasPolarCompanion;

  const _DualHrCard({
    required this.selectedHeartRateStream,
    required this.hasPolarCompanion,
  });

  String _sourceLabel(HrSource source) {
    switch (source) {
      case HrSource.none:
        return 'None';
      case HrSource.openEarable:
        return 'OpenEarable';
      case HrSource.polar:
        return 'Polar';
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.compare_arrows_rounded,
                  size: 18,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  'Dual HR',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              hasPolarCompanion
                  ? 'OpenEarable PPG and a Polar H10 ECG are connected through the dual-HR selector.'
                  : 'Polar companion not connected yet; dual-HR testing is unavailable.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 10),
            StreamBuilder<SelectedHeartRateReading>(
              stream: selectedHeartRateStream,
              initialData: const SelectedHeartRateReading.holdNoValidHr(
                reason: 'Waiting for HR streams...',
              ),
              builder: (context, snapshot) {
                final selected = snapshot.data;
                if (selected == null) {
                  return const SizedBox.shrink();
                }

                final bpm = selected.beatsPerMinute;
                final sourceLabel = _sourceLabel(selected.source);
                final sourceColor = selected.source == HrSource.polar
                    ? Colors.green.shade700
                    : selected.source == HrSource.openEarable
                        ? Colors.blue.shade700
                        : colorScheme.onSurfaceVariant;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              bpm != null && bpm.isFinite
                                  ? bpm.toStringAsFixed(0)
                                  : '--',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              'Selected heart rate',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                        Container(
                          decoration: BoxDecoration(
                            color: sourceColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          child: Text(
                            sourceLabel,
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                                  color: sourceColor,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      selected.reason,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _CadenceMetricChip(
                          label: 'OpenEarable',
                          value: selected.openEarableReading?.beatsPerMinute
                                  ?.toStringAsFixed(0) ??
                              '--',
                        ),
                        _CadenceMetricChip(
                          label: 'Polar',
                          value: selected.polarReading?.beatsPerMinute
                                  ?.toStringAsFixed(0) ??
                              '--',
                        ),
                        _CadenceMetricChip(
                          label: 'Delta',
                          value: selected.hrDifferenceBpm != null
                              ? '${selected.hrDifferenceBpm!.toStringAsFixed(1)} BPM'
                              : '--',
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SignalPanelCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Stream<(int, double)> chartStream;
  final int timestampExponent;
  final double? fixedMeasureMin;
  final double? fixedMeasureMax;

  const _SignalPanelCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.chartStream,
    required this.timestampExponent,
    this.fixedMeasureMin,
    this.fixedMeasureMax,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 88,
              child: RollingChart(
                dataSteam: chartStream,
                timestampExponent: timestampExponent,
                timeWindow: 5,
                showXAxis: false,
                showYAxis: false,
                fixedMeasureMin: fixedMeasureMin,
                fixedMeasureMax: fixedMeasureMax,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SignalQualityCard extends StatelessWidget {
  final PpgSignalQuality quality;

  const _SignalQualityCard({
    required this.quality,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final (label, hint, icon, color) = _presentQuality(colorScheme);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      icon,
                      size: 18,
                      color: color,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Heartbeat Signal',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
                Container(
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: color,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              hint,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  (String, String, IconData, Color) _presentQuality(ColorScheme colors) {
    switch (quality) {
      case PpgSignalQuality.unavailable:
        return (
          'Unavailable',
          'No stable heartbeat waveform yet. Ensure stable wearable placement.',
          Icons.portable_wifi_off_rounded,
          colors.onSurfaceVariant,
        );
      case PpgSignalQuality.bad:
        return (
          'Bad',
          'Signal is noisy. Reduce motion and improve wearable contact.',
          Icons.signal_cellular_connected_no_internet_4_bar_rounded,
          colors.error,
        );
      case PpgSignalQuality.fair:
        return (
          'Fair',
          'Heartbeat is partially visible. Hold still for a clearer reading.',
          Icons.network_check_rounded,
          Colors.orange.shade700,
        );
      case PpgSignalQuality.good:
        return (
          'Good',
          'Signal quality is good for heart-rate estimation.',
          Icons.check_circle_rounded,
          Colors.green.shade700,
        );
    }
  }
}

class _CompanionWearableCard extends StatelessWidget {
  final String primaryWearableName;
  final String? polarCompanionWearableName;

  const _CompanionWearableCard({
    required this.primaryWearableName,
    required this.polarCompanionWearableName,
  });

  @override
  Widget build(BuildContext context) {
    final hasPolar = polarCompanionWearableName != null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  hasPolar
                      ? Icons.bluetooth_connected
                      : Icons.bluetooth_searching,
                  size: 18,
                  color: hasPolar
                      ? Colors.green.shade700
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Text(
                  'Wearable Sources',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Primary PPG/IMU: $primaryWearableName'),
            const SizedBox(height: 4),
            Text(
              hasPolar
                  ? 'Companion chest HR: $polarCompanionWearableName'
                  : 'Companion chest HR: not connected (optional Polar H10)',
            ),
          ],
        ),
      ),
    );
  }
}
