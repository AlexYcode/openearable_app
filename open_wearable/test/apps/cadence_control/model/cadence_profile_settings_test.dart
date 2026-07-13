import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_audio_settings.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_detector_mode.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_profile_settings.dart';
import 'package:open_wearable/apps/cadence_control/model/heart_rate_zone.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_external_questionnaire_status.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_feedback_mode.dart';

void main() {
  test('Tanaka fallback age 25 gives 190.5 BPM estimated HRmax', () {
    const settings = CadenceProfileSettings(
      age: 25,
      gender: AthleteGender.other,
    );

    expect(settings.estimatedMaxHeartRate, 190.5);
    expect(settings.effectiveMaxHeartRate, 191);
    expect(settings.hrMaxSource, HrMaxSource.tanakaEstimate);
    expect(settings.hrMaxSource.serializedLabel, 'tanaka_estimate');
  });

  test('measured HRmax overrides estimate and source label is entered', () {
    const settings = CadenceProfileSettings(
      age: 25,
      gender: AthleteGender.other,
      measuredMaxHeartRate: 195,
    );

    expect(settings.estimatedMaxHeartRate, 190.5);
    expect(settings.effectiveMaxHeartRate, 195);
    expect(settings.hrMaxSource, HrMaxSource.entered);
    expect(settings.hrMaxSource.serializedLabel, 'entered');
  });

  test('default manualTempoStepBpm is 3', () {
    const settings = CadenceProfileSettings(
      age: 25,
      gender: AthleteGender.other,
    );

    expect(settings.manualTempoStepBpm, 3);
    expect(settings.cadenceDetectorMode, CadenceDetectorMode.legacy);
  });

  test('default metronome audio settings are reproducible', () {
    const settings = CadenceProfileSettings(
      age: 25,
      gender: AthleteGender.other,
    );

    expect(settings.audioOutputMode, CadenceAudioOutputMode.assetAudioOnly);
    expect(settings.audioOutputMode.serializedLabel, 'asset_audio_only');
    expect(settings.assetAudioVolumePercent, 100);
    expect(settings.metronomeVolumePercent, 50);
    expect(settings.metronomeTimeSignature, 2);
    expect(
      settings.metronomeMainAssetId,
      MetronomeSoundCatalog.defaultMainAssetId,
    );
    expect(
      settings.metronomeAccentAssetId,
      MetronomeSoundCatalog.defaultAccentAssetId,
    );
    expect(settings.metronomeTickLoggingEnabled, isTrue);
  });

  test('default recording file location is platform default', () {
    const settings = CadenceProfileSettings(
      age: 25,
      gender: AthleteGender.other,
    );

    expect(
      settings.recordingFileLocation,
      CadenceRecordingFileLocation.platformDefault,
    );
    expect(
      settings.recordingFileLocation.serializedLabel,
      'platform_default',
    );
  });

  test(
      'default feedback mode is in app & external and interview audio is enabled',
      () {
    const settings = CadenceProfileSettings(
      age: 25,
      gender: AthleteGender.other,
    );

    expect(settings.feedbackMode, TrialFeedbackMode.inAppAndExternal);
    expect(settings.feedbackMode.serializedLabel, 'in_app_and_external');
    expect(
      settings.externalQuestionnaireConfig.provider,
      ExternalQuestionnaireProvider.sosciSurvey,
    );
    expect(settings.interviewAudioEnabled, true);
  });

  test('manual target BPM override is preserved', () {
    const settings = CadenceProfileSettings(
      age: 25,
      gender: AthleteGender.other,
      manualTargetHeartRateBpm: 148,
    );

    expect(settings.manualTargetHeartRateBpm, 148);
    expect(settings.hasManualTargetHeartRateOverride, true);
  });

  test('copyWith preserves unchanged fields and manualTempoStepBpm', () {
    const settings = CadenceProfileSettings(
      participantId: 'participant-001',
      age: 25,
      gender: AthleteGender.other,
      measuredMaxHeartRate: 190,
      weeklyRunningKm: 24.5,
      runningExperienceCategory: 'regular',
      manualTargetHeartRateBpm: 145,
      manualTempoStepBpm: 4,
      recordingFileLocation: CadenceRecordingFileLocation.temporaryDirectory,
    );

    final next = settings.copyWith(age: 31);

    expect(next.participantId, 'participant-001');
    expect(next.age, 31);
    expect(next.gender, AthleteGender.other);
    expect(next.measuredMaxHeartRate, 190);
    expect(next.weeklyRunningKm, 24.5);
    expect(next.runningExperienceCategory, 'regular');
    expect(next.manualTargetHeartRateBpm, 145);
    expect(next.manualTempoStepBpm, 4);
    expect(
      next.recordingFileLocation,
      CadenceRecordingFileLocation.temporaryDirectory,
    );
  });

  test('copyWith updates participant fields', () {
    const settings = CadenceProfileSettings(
      participantId: 'participant-001',
      age: 25,
      gender: AthleteGender.other,
    );

    final next = settings.copyWith(
      participantId: 'participant-002',
      age: 31,
      gender: AthleteGender.female,
      measuredMaxHeartRate: 192,
      weeklyRunningKm: 18.0,
      runningExperienceCategory: 'experienced',
      manualTargetHeartRateBpm: 151,
    );

    expect(next.participantId, 'participant-002');
    expect(next.age, 31);
    expect(next.gender, AthleteGender.female);
    expect(next.measuredMaxHeartRate, 192);
    expect(next.weeklyRunningKm, 18.0);
    expect(next.runningExperienceCategory, 'experienced');
    expect(next.manualTargetHeartRateBpm, 151);
  });

  test('copyWith updates cadence detector mode', () {
    const settings = CadenceProfileSettings(
      participantId: 'participant-001',
      age: 30,
      gender: AthleteGender.other,
    );

    final next = settings.copyWith(
      cadenceDetectorMode: CadenceDetectorMode.optimizedEarableJerk,
    );

    expect(next.cadenceDetectorMode, CadenceDetectorMode.optimizedEarableJerk);
  });

  test('copyWith updates metronome audio settings', () {
    const settings = CadenceProfileSettings.defaults();
    final next = settings.copyWith(
      audioOutputMode: CadenceAudioOutputMode.assetAudioWithMetronome,
      assetAudioVolumePercent: 80,
      metronomeVolumePercent: 35,
      metronomeTimeSignature: 3,
      metronomeMainAssetId: MetronomeSoundCatalog.defaultAccentAssetId,
      metronomeAccentAssetId: MetronomeSoundCatalog.defaultMainAssetId,
      metronomeTickLoggingEnabled: false,
    );

    expect(
      next.audioOutputMode,
      CadenceAudioOutputMode.assetAudioWithMetronome,
    );
    expect(next.assetAudioVolumePercent, 80);
    expect(next.metronomeVolumePercent, 35);
    expect(next.metronomeTimeSignature, 3);
    expect(
      next.metronomeMainAssetId,
      MetronomeSoundCatalog.defaultAccentAssetId,
    );
    expect(
      next.metronomeAccentAssetId,
      MetronomeSoundCatalog.defaultMainAssetId,
    );
    expect(next.metronomeTickLoggingEnabled, isFalse);
  });

  test('settings validation rejects empty participant ID', () {
    expect(CadenceProfileSettings.validateParticipantId('   '), isNotNull);
    expect(CadenceProfileSettings.validateParticipantId('P-001'), isNull);
  });

  test('settings validation constrains manualTempoStepBpm to 1 to 10', () {
    expect(CadenceProfileSettings.validateManualTempoStepBpm('0'), isNotNull);
    expect(CadenceProfileSettings.validateManualTempoStepBpm('11'), isNotNull);
    expect(CadenceProfileSettings.validateManualTempoStepBpm('5'), isNull);
  });

  test('settings validation constrains audio volume and time signature', () {
    expect(CadenceProfileSettings.validateAudioVolumePercent('-1'), isNotNull);
    expect(CadenceProfileSettings.validateAudioVolumePercent('101'), isNotNull);
    expect(CadenceProfileSettings.validateAudioVolumePercent('50'), isNull);
    expect(
      CadenceProfileSettings.validateMetronomeTimeSignature('0'),
      isNotNull,
    );
    expect(
      CadenceProfileSettings.validateMetronomeTimeSignature('17'),
      isNotNull,
    );
    expect(
      CadenceProfileSettings.validateMetronomeTimeSignature('2'),
      isNull,
    );
  });

  test('research profile defaults include survey, audio, and zone three', () {
    const settings = CadenceProfileSettings.defaults();

    expect(settings.targetHeartRateZone, HeartRateZone.zone3);
    expect(settings.interviewAudioEnabled, isTrue);
    expect(
      settings.externalQuestionnaireConfig.provider,
      ExternalQuestionnaireProvider.sosciSurvey,
    );
  });

  test('copyWith preserves participant and environment settings', () {
    const settings = CadenceProfileSettings.defaults();
    final updated = settings.copyWith(
      heightCm: 178.5,
      weightKg: 72.3,
      restingHeartRateBpm: 54,
      measuredHrMaxSource: HrMaxMeasurementSource.lab,
      usuallyRunsWithMusic: true,
      targetHeartRateZone: HeartRateZone.zone4,
      weatherCondition: WeatherCondition.sunny,
      ambientTemperatureCelsius: 21.5,
      windSpeedKmh: 8.0,
      runningSurface: RunningSurface.forest,
    );

    expect(updated.heightCm, 178.5);
    expect(updated.weightKg, 72.3);
    expect(updated.restingHeartRateBpm, 54);
    expect(updated.measuredHrMaxSource, HrMaxMeasurementSource.lab);
    expect(updated.usuallyRunsWithMusic, isTrue);
    expect(updated.targetHeartRateZone, HeartRateZone.zone4);
    expect(updated.weatherCondition, WeatherCondition.sunny);
    expect(updated.ambientTemperatureCelsius, 21.5);
    expect(updated.windSpeedKmh, 8.0);
    expect(updated.runningSurface, RunningSurface.forest);
  });
}
