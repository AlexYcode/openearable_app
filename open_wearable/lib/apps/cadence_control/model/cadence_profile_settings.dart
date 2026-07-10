import 'trial_external_questionnaire_status.dart';
import 'trial_external_questionnaire_config.dart';
import 'trial_feedback_mode.dart';
import 'run_session_config.dart';
import 'adaptive_tempo_config.dart';
import 'controller_hr_source_priority.dart';
import 'heart_rate_zone.dart';
import 'cadence_detector_mode.dart';
import 'cadence_audio_settings.dart';

enum HrMaxMeasurementSource { lab, watch, other }

enum WeatherCondition { sunny, partlyCloudy, cloudy, rain, snow, other }

enum RunningSurface { track, street, forest, hillMountainTrail }

enum AthleteGender {
  female,
  male,
  other,
}

const List<String> runningFrequencyCategories = <String>[
  'once/week', // beginner
  '2-3 times/week', // recreational
  '4-5 times/week', // regular
  '>5 times/week', // experienced
];

enum HrMaxSource {
  entered,
  tanakaEstimate,
}

extension HrMaxSourceLabel on HrMaxSource {
  String get serializedLabel => switch (this) {
        HrMaxSource.entered => 'entered',
        HrMaxSource.tanakaEstimate => 'tanaka_estimate',
      };
}

enum CadenceRecordingFileLocation {
  platformDefault,
  appDocuments,
  temporaryDirectory,
}

extension CadenceRecordingFileLocationLabel on CadenceRecordingFileLocation {
  String get serializedLabel => switch (this) {
        CadenceRecordingFileLocation.platformDefault => 'platform_default',
        CadenceRecordingFileLocation.appDocuments => 'app_documents',
        CadenceRecordingFileLocation.temporaryDirectory =>
          'temporary_directory',
      };

  String get label => switch (this) {
        CadenceRecordingFileLocation.platformDefault => 'Auto (recommended)',
        CadenceRecordingFileLocation.appDocuments => 'App documents (internal)',
        CadenceRecordingFileLocation.temporaryDirectory =>
          'Temporary directory',
      };
}

class CadenceProfileSettings {
  static const String defaultParticipantId = 'participant-001';
  static const String defaultSosciSurveyBaseUrl =
      'https://soscisurvey.scc.kit.edu/cadence/';
  static const String defaultRunningExperienceCategory = 'once/week';
  static const Object _unset = Object();

  final String participantId;
  final int age;
  final AthleteGender gender;
  final double? heightCm;
  final double? weightKg;
  final int? restingHeartRateBpm;
  final int? measuredMaxHeartRate;
  final HrMaxMeasurementSource? measuredHrMaxSource;
  final bool usuallyRunsWithMusic;
  final double weeklyRunningKm;
  final String runningExperienceCategory;
  final int? manualTargetHeartRateBpm;
  final HeartRateZone targetHeartRateZone;
  final WeatherCondition? weatherCondition;
  final double? ambientTemperatureCelsius;
  final double? windSpeedKmh;
  final RunningSurface? runningSurface;
  final int manualTempoStepBpm;
  final CadenceDetectorMode cadenceDetectorMode;
  final AdaptiveControlMethod adaptiveControlMethod;
  final int hrSmoothingWindowSeconds;
  final double outsideZoneMarginBpm;
  final double continuousStepPercent;
  final double jumpStepPercent;
  final int settlingGateSeconds;
  final double comfortClampPercent;
  final bool showAdaptiveDebug;
  final bool sessionAdaptDuringCooldown;
  final ControllerHrSourcePriority controllerHrSourcePriority;
  final CadenceRecordingFileLocation recordingFileLocation;
  final TrialFeedbackMode feedbackMode;
  final TrialExternalQuestionnaireConfig externalQuestionnaireConfig;
  final bool interviewAudioEnabled;
  final int sessionWarmupDurationSeconds;
  final int sessionTargetRunDurationSeconds;
  final int sessionCooldownGuidanceSeconds;
  final StudyCondition sessionCondition;
  final bool sessionMusicDuringWarmup;
  final bool sessionMusicDuringCooldown;
  final CadenceAudioOutputMode audioOutputMode;
  final int assetAudioVolumePercent;
  final int metronomeVolumePercent;
  final int metronomeTimeSignature;
  final String metronomeMainAssetId;
  final String metronomeAccentAssetId;
  final bool metronomeTickLoggingEnabled;

  const CadenceProfileSettings({
    this.participantId = defaultParticipantId,
    required this.age,
    required this.gender,
    this.heightCm,
    this.weightKg,
    this.restingHeartRateBpm,
    int? measuredMaxHeartRate,
    this.measuredHrMaxSource,
    this.usuallyRunsWithMusic = false,
    this.weeklyRunningKm = 0,
    this.runningExperienceCategory = defaultRunningExperienceCategory,
    this.manualTargetHeartRateBpm,
    this.targetHeartRateZone = defaultTargetHeartRateZone,
    this.weatherCondition,
    this.ambientTemperatureCelsius,
    this.windSpeedKmh,
    this.runningSurface,
    this.manualTempoStepBpm = 3,
    this.cadenceDetectorMode = CadenceDetectorMode.optimizedEarableJerk,
    int? maxHeartRate,
    this.sessionWarmupDurationSeconds = 180,
    this.sessionTargetRunDurationSeconds = 900,
    this.sessionCooldownGuidanceSeconds = 120,
    this.sessionCondition = StudyCondition.noAudio,
    this.sessionMusicDuringWarmup = false,
    this.sessionMusicDuringCooldown = false,
    this.audioOutputMode = CadenceAudioOutputMode.assetAudioOnly,
    this.assetAudioVolumePercent = 100,
    this.metronomeVolumePercent = 50,
    this.metronomeTimeSignature = 4,
    this.metronomeMainAssetId = MetronomeSoundCatalog.defaultMainAssetId,
    this.metronomeAccentAssetId = MetronomeSoundCatalog.defaultAccentAssetId,
    this.metronomeTickLoggingEnabled = true,
    this.adaptiveControlMethod = AdaptiveControlMethod.conservativeGated,
    this.hrSmoothingWindowSeconds = 25,
    this.outsideZoneMarginBpm = 5,
    this.continuousStepPercent = 0.03,
    this.jumpStepPercent = 0.06,
    this.settlingGateSeconds = 30,
    this.comfortClampPercent = 0.075,
    this.showAdaptiveDebug = false,
    this.sessionAdaptDuringCooldown = false,
    this.controllerHrSourcePriority = ControllerHrSourcePriority.polarFirst,
    this.recordingFileLocation = CadenceRecordingFileLocation.platformDefault,
    this.feedbackMode = TrialFeedbackMode.inAppAndExternal,
    this.externalQuestionnaireConfig = const TrialExternalQuestionnaireConfig(
      provider: ExternalQuestionnaireProvider.sosciSurvey,
    ),
    this.interviewAudioEnabled = true,
  }) : measuredMaxHeartRate = measuredMaxHeartRate ?? maxHeartRate;

  const CadenceProfileSettings.defaults()
      : participantId = defaultParticipantId,
        age = 25,
        gender = AthleteGender.other,
        heightCm = null,
        weightKg = null,
        restingHeartRateBpm = null,
        measuredMaxHeartRate = null,
        measuredHrMaxSource = null,
        usuallyRunsWithMusic = false,
        weeklyRunningKm = 0,
        runningExperienceCategory = defaultRunningExperienceCategory,
        manualTargetHeartRateBpm = null,
        targetHeartRateZone = defaultTargetHeartRateZone,
        weatherCondition = null,
        ambientTemperatureCelsius = null,
        windSpeedKmh = null,
        runningSurface = null,
        manualTempoStepBpm = 3,
        cadenceDetectorMode = CadenceDetectorMode.optimizedEarableJerk,
        sessionWarmupDurationSeconds = 180,
        sessionTargetRunDurationSeconds = 900,
        sessionCooldownGuidanceSeconds = 120,
        sessionCondition = StudyCondition.noAudio,
        sessionMusicDuringWarmup = false,
        sessionMusicDuringCooldown = false,
        audioOutputMode = CadenceAudioOutputMode.assetAudioOnly,
        assetAudioVolumePercent = 100,
        metronomeVolumePercent = 50,
        metronomeTimeSignature = 4,
        metronomeMainAssetId = MetronomeSoundCatalog.defaultMainAssetId,
        metronomeAccentAssetId = MetronomeSoundCatalog.defaultAccentAssetId,
        metronomeTickLoggingEnabled = true,
        adaptiveControlMethod = AdaptiveControlMethod.conservativeGated,
        hrSmoothingWindowSeconds = 25,
        outsideZoneMarginBpm = 5,
        continuousStepPercent = 0.03,
        jumpStepPercent = 0.06,
        settlingGateSeconds = 30,
        comfortClampPercent = 0.075,
        showAdaptiveDebug = false,
        sessionAdaptDuringCooldown = false,
        controllerHrSourcePriority = ControllerHrSourcePriority.polarFirst,
        recordingFileLocation = CadenceRecordingFileLocation.platformDefault,
        feedbackMode = TrialFeedbackMode.inAppAndExternal,
        externalQuestionnaireConfig = const TrialExternalQuestionnaireConfig(
          provider: ExternalQuestionnaireProvider.sosciSurvey,
        ),
        interviewAudioEnabled = true;

  static const List<int> allowedWarmupOptionsSeconds = <int>[
    120,
    150,
    180,
    210,
    240,
    270,
    300,
  ];
  static const List<int> allowedTargetRunOptionsSeconds = <int>[
    300,
    600,
    900,
    1200,
    1500,
    1800,
  ];
  static const List<int> allowedCooldownGuidanceOptionsSeconds = <int>[
    60,
    120,
    180,
    240,
    300,
  ];

  double get estimatedMaxHeartRate => 208 - (0.7 * age);

  int get effectiveMaxHeartRate {
    final measured = measuredMaxHeartRate;
    if (measured != null && measured > 0) {
      return measured;
    }
    return estimatedMaxHeartRate.round();
  }

  HrMaxSource get hrMaxSource {
    final measured = measuredMaxHeartRate;
    if (measured != null && measured > 0) {
      return HrMaxSource.entered;
    }
    return HrMaxSource.tanakaEstimate;
  }

  int get maxHeartRate => effectiveMaxHeartRate;

  bool get hasManualTargetHeartRateOverride =>
      manualTargetHeartRateBpm != null && manualTargetHeartRateBpm! > 0;

  CadenceProfileSettings copyWith({
    Object? participantId = _unset,
    Object? age = _unset,
    Object? gender = _unset,
    Object? heightCm = _unset,
    Object? weightKg = _unset,
    Object? restingHeartRateBpm = _unset,
    Object? measuredMaxHeartRate = _unset,
    Object? measuredHrMaxSource = _unset,
    Object? usuallyRunsWithMusic = _unset,
    Object? maxHeartRate = _unset,
    Object? weeklyRunningKm = _unset,
    Object? runningExperienceCategory = _unset,
    Object? manualTargetHeartRateBpm = _unset,
    Object? targetHeartRateZone = _unset,
    Object? weatherCondition = _unset,
    Object? ambientTemperatureCelsius = _unset,
    Object? windSpeedKmh = _unset,
    Object? runningSurface = _unset,
    Object? manualTempoStepBpm = _unset,
    Object? cadenceDetectorMode = _unset,
    Object? sessionWarmupDurationSeconds = _unset,
    Object? sessionTargetRunDurationSeconds = _unset,
    Object? sessionCooldownGuidanceSeconds = _unset,
    Object? sessionCondition = _unset,
    Object? sessionMusicDuringWarmup = _unset,
    Object? sessionMusicDuringCooldown = _unset,
    Object? audioOutputMode = _unset,
    Object? assetAudioVolumePercent = _unset,
    Object? metronomeVolumePercent = _unset,
    Object? metronomeTimeSignature = _unset,
    Object? metronomeMainAssetId = _unset,
    Object? metronomeAccentAssetId = _unset,
    Object? metronomeTickLoggingEnabled = _unset,
    Object? adaptiveControlMethod = _unset,
    Object? hrSmoothingWindowSeconds = _unset,
    Object? outsideZoneMarginBpm = _unset,
    Object? continuousStepPercent = _unset,
    Object? jumpStepPercent = _unset,
    Object? settlingGateSeconds = _unset,
    Object? comfortClampPercent = _unset,
    Object? showAdaptiveDebug = _unset,
    Object? sessionAdaptDuringCooldown = _unset,
    Object? controllerHrSourcePriority = _unset,
    Object? recordingFileLocation = _unset,
    Object? feedbackMode = _unset,
    Object? externalQuestionnaireConfig = _unset,
    Object? interviewAudioEnabled = _unset,
  }) {
    return CadenceProfileSettings(
      participantId: participantId == _unset
          ? this.participantId
          : participantId as String,
      age: age == _unset ? this.age : age as int,
      gender: gender == _unset ? this.gender : gender as AthleteGender,
      heightCm: heightCm == _unset ? this.heightCm : heightCm as double?,
      weightKg: weightKg == _unset ? this.weightKg : weightKg as double?,
      restingHeartRateBpm: restingHeartRateBpm == _unset
          ? this.restingHeartRateBpm
          : restingHeartRateBpm as int?,
      measuredMaxHeartRate: measuredMaxHeartRate != _unset
          ? measuredMaxHeartRate as int?
          : maxHeartRate != _unset
              ? maxHeartRate as int?
              : this.measuredMaxHeartRate,
      measuredHrMaxSource: measuredHrMaxSource == _unset
          ? this.measuredHrMaxSource
          : measuredHrMaxSource as HrMaxMeasurementSource?,
      usuallyRunsWithMusic: usuallyRunsWithMusic == _unset
          ? this.usuallyRunsWithMusic
          : usuallyRunsWithMusic as bool,
      weeklyRunningKm: weeklyRunningKm == _unset
          ? this.weeklyRunningKm
          : weeklyRunningKm as double,
      runningExperienceCategory: runningExperienceCategory == _unset
          ? this.runningExperienceCategory
          : runningExperienceCategory as String,
      manualTargetHeartRateBpm: manualTargetHeartRateBpm == _unset
          ? this.manualTargetHeartRateBpm
          : manualTargetHeartRateBpm as int?,
      targetHeartRateZone: targetHeartRateZone == _unset
          ? this.targetHeartRateZone
          : targetHeartRateZone as HeartRateZone,
      weatherCondition: weatherCondition == _unset
          ? this.weatherCondition
          : weatherCondition as WeatherCondition?,
      ambientTemperatureCelsius: ambientTemperatureCelsius == _unset
          ? this.ambientTemperatureCelsius
          : ambientTemperatureCelsius as double?,
      windSpeedKmh:
          windSpeedKmh == _unset ? this.windSpeedKmh : windSpeedKmh as double?,
      runningSurface: runningSurface == _unset
          ? this.runningSurface
          : runningSurface as RunningSurface?,
      manualTempoStepBpm: manualTempoStepBpm == _unset
          ? this.manualTempoStepBpm
          : manualTempoStepBpm as int,
      cadenceDetectorMode: cadenceDetectorMode == _unset
          ? this.cadenceDetectorMode
          : cadenceDetectorMode as CadenceDetectorMode,
      sessionWarmupDurationSeconds: sessionWarmupDurationSeconds == _unset
          ? this.sessionWarmupDurationSeconds
          : sessionWarmupDurationSeconds as int,
      sessionTargetRunDurationSeconds: sessionTargetRunDurationSeconds == _unset
          ? this.sessionTargetRunDurationSeconds
          : sessionTargetRunDurationSeconds as int,
      sessionCooldownGuidanceSeconds: sessionCooldownGuidanceSeconds == _unset
          ? this.sessionCooldownGuidanceSeconds
          : sessionCooldownGuidanceSeconds as int,
      sessionCondition: sessionCondition == _unset
          ? this.sessionCondition
          : sessionCondition as StudyCondition,
      sessionMusicDuringWarmup: sessionMusicDuringWarmup == _unset
          ? this.sessionMusicDuringWarmup
          : sessionMusicDuringWarmup as bool,
      sessionMusicDuringCooldown: sessionMusicDuringCooldown == _unset
          ? this.sessionMusicDuringCooldown
          : sessionMusicDuringCooldown as bool,
      audioOutputMode: audioOutputMode == _unset
          ? this.audioOutputMode
          : audioOutputMode as CadenceAudioOutputMode,
      assetAudioVolumePercent: assetAudioVolumePercent == _unset
          ? this.assetAudioVolumePercent
          : assetAudioVolumePercent as int,
      metronomeVolumePercent: metronomeVolumePercent == _unset
          ? this.metronomeVolumePercent
          : metronomeVolumePercent as int,
      metronomeTimeSignature: metronomeTimeSignature == _unset
          ? this.metronomeTimeSignature
          : metronomeTimeSignature as int,
      metronomeMainAssetId: metronomeMainAssetId == _unset
          ? this.metronomeMainAssetId
          : metronomeMainAssetId as String,
      metronomeAccentAssetId: metronomeAccentAssetId == _unset
          ? this.metronomeAccentAssetId
          : metronomeAccentAssetId as String,
      metronomeTickLoggingEnabled: metronomeTickLoggingEnabled == _unset
          ? this.metronomeTickLoggingEnabled
          : metronomeTickLoggingEnabled as bool,
      adaptiveControlMethod: adaptiveControlMethod == _unset
          ? this.adaptiveControlMethod
          : adaptiveControlMethod as AdaptiveControlMethod,
      hrSmoothingWindowSeconds: hrSmoothingWindowSeconds == _unset
          ? this.hrSmoothingWindowSeconds
          : hrSmoothingWindowSeconds as int,
      outsideZoneMarginBpm: outsideZoneMarginBpm == _unset
          ? this.outsideZoneMarginBpm
          : outsideZoneMarginBpm as double,
      continuousStepPercent: continuousStepPercent == _unset
          ? this.continuousStepPercent
          : continuousStepPercent as double,
      jumpStepPercent: jumpStepPercent == _unset
          ? this.jumpStepPercent
          : jumpStepPercent as double,
      settlingGateSeconds: settlingGateSeconds == _unset
          ? this.settlingGateSeconds
          : settlingGateSeconds as int,
      comfortClampPercent: comfortClampPercent == _unset
          ? this.comfortClampPercent
          : comfortClampPercent as double,
      showAdaptiveDebug: showAdaptiveDebug == _unset
          ? this.showAdaptiveDebug
          : showAdaptiveDebug as bool,
      sessionAdaptDuringCooldown: sessionAdaptDuringCooldown == _unset
          ? this.sessionAdaptDuringCooldown
          : sessionAdaptDuringCooldown as bool,
      controllerHrSourcePriority: controllerHrSourcePriority == _unset
          ? this.controllerHrSourcePriority
          : controllerHrSourcePriority as ControllerHrSourcePriority,
      recordingFileLocation: recordingFileLocation == _unset
          ? this.recordingFileLocation
          : recordingFileLocation as CadenceRecordingFileLocation,
      feedbackMode: feedbackMode == _unset
          ? this.feedbackMode
          : feedbackMode as TrialFeedbackMode,
      externalQuestionnaireConfig: externalQuestionnaireConfig == _unset
          ? this.externalQuestionnaireConfig
          : externalQuestionnaireConfig as TrialExternalQuestionnaireConfig,
      interviewAudioEnabled: interviewAudioEnabled == _unset
          ? this.interviewAudioEnabled
          : interviewAudioEnabled as bool,
    );
  }

  static String? validateParticipantId(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Participant ID is required.';
    }
    return null;
  }

  static String? validateAge(String? value) {
    final parsed = int.tryParse(value?.trim() ?? '');
    if (parsed == null) {
      return 'Age is required.';
    }
    if (parsed <= 0) {
      return 'Age must be positive.';
    }
    return null;
  }

  static String? validateMeasuredMaxHeartRate(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return null;
    }
    final parsed = int.tryParse(text);
    if (parsed == null || parsed <= 0) {
      return 'Measured HRmax must be positive.';
    }
    return null;
  }

  static String? validateRestingHeartRate(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final parsed = int.tryParse(text);
    if (parsed == null || parsed <= 0) {
      return 'Resting heart rate must be positive.';
    }
    return null;
  }

  static String? validateOptionalPositiveNumber(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final parsed = double.tryParse(text);
    if (parsed == null || parsed <= 0) return 'Enter a positive number.';
    return null;
  }

  static String? validateOptionalNonNegativeNumber(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final parsed = double.tryParse(text);
    if (parsed == null || parsed < 0) return 'Enter zero or a positive number.';
    return null;
  }

  static String? validateWeeklyRunningKm(String? value) {
    final parsed = double.tryParse(value?.trim() ?? '');
    if (parsed == null) {
      return 'Weekly running distance is required.';
    }
    if (parsed < 0) {
      return 'Weekly running distance must be non-negative.';
    }
    return null;
  }

  static String? validateManualTargetHeartRateBpm(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return null;
    }
    final parsed = int.tryParse(text);
    if (parsed == null || parsed <= 0) {
      return 'Manual target BPM must be positive.';
    }
    return null;
  }

  static String? validateManualTempoStepBpm(String? value) {
    final parsed = int.tryParse(value?.trim() ?? '');
    if (parsed == null) {
      return 'Manual tempo step is required.';
    }
    if (parsed < 1 || parsed > 10) {
      return 'Manual tempo step must be between 1 and 10 BPM.';
    }
    return null;
  }

  static String? validateAudioVolumePercent(String? value) {
    final parsed = int.tryParse(value?.trim() ?? '');
    if (parsed == null) {
      return 'Volume is required.';
    }
    if (parsed < 0 || parsed > 100) {
      return 'Volume must be between 0 and 100%.';
    }
    return null;
  }

  static String? validateMetronomeTimeSignature(String? value) {
    final parsed = int.tryParse(value?.trim() ?? '');
    if (parsed == null) {
      return 'Time signature is required.';
    }
    if (parsed < 1 || parsed > 16) {
      return 'Time signature must be between 1 and 16.';
    }
    return null;
  }
}
