import 'trial_external_questionnaire_status.dart';
import 'trial_feedback_mode.dart';
import 'trial_adaptation_event.dart';
import 'trial_csv_utils.dart';
import 'trial_derived_timeline_sample.dart';
import 'trial_feedback.dart';
import 'trial_interview_audio_metadata.dart';
import 'trial_session_metadata.dart';

class TrialSessionSummary {
  static const List<String> csvHeader = <String>[
    'participant_id',
    'session_id',
    'time_to_first_target_zone',
    'total_time_in_zone',
    'percent_time_in_zone',
    'time_below_zone',
    'time_above_zone',
    'mean_selected_hr',
    'mean_openearable_hr',
    'mean_polar_hr',
    'openearable_hr_mae_vs_polar',
    'openearable_hr_mae_vs_polar_good_quality_only',
    'mean_cadence',
    'mean_music_bpm',
    'cadence_to_music_error_mean_abs',
    'number_of_tempo_changes',
    'number_of_source_switches',
    'early_stop',
    'early_stop_reason',
    'feeling_scale',
    'felt_arousal_scale',
    'rpe_cr10',
    'music_helpfulness_likert',
    'discomfort_likert',
    'tempo_change_noticeability_likert',
    'beat_synchronization_likert',
    'perceived_control_likert',
    'motivation_likert',
    'enjoyment_likert',
    'feedback_text',
    'feedback_source',
    'feedback_completed',
    'external_questionnaire_status',
    'interview_audio_recorded',
    'interview_audio_relative_path',
    'interview_audio_duration_ms',
    'interview_audio_format',
    'min_selected_hr',
    'max_selected_hr',
    'min_selected_cadence',
    'max_selected_cadence',
    'mean_polar_rmssd_ms',
    'mean_polar_sdnn_ms',
    'resting_heart_rate_snapshot_bpm',
  ];

  static const Object _unset = Object();

  final String participantId;
  final String sessionId;
  final int? timeToFirstTargetZone;
  final int totalTimeInZone;
  final double percentTimeInZone;
  final int timeBelowZone;
  final int timeAboveZone;
  final double? meanSelectedHr;
  final double? meanOpenearableHr;
  final double? meanPolarHr;
  final double? openearableHrMaeVsPolar;
  final double? openearableHrMaeVsPolarGoodQualityOnly;
  final double? meanCadence;
  final double? meanMusicBpm;
  final double? cadenceToMusicErrorMeanAbs;
  final int numberOfTempoChanges;
  final int numberOfSourceSwitches;
  final bool earlyStop;
  final String? earlyStopReason;
  final int? feelingScale;
  final int? feltArousalScale;
  final double? rpeCr10;
  final int? musicHelpfulnessLikert;
  final int? discomfortLikert;
  final int? tempoChangeNoticeabilityLikert;
  final int? beatSynchronizationLikert;
  final int? perceivedControlLikert;
  final int? motivationLikert;
  final int? enjoymentLikert;
  final String? feedbackText;
  final String? feedbackSource;
  final bool? feedbackCompleted;
  final String? externalQuestionnaireStatus;
  final bool? interviewAudioRecorded;
  final String? interviewAudioRelativePath;
  final int? interviewAudioDurationMs;
  final String? interviewAudioFormat;
  final double? minSelectedHr;
  final double? maxSelectedHr;
  final double? minSelectedCadence;
  final double? maxSelectedCadence;
  final double? meanPolarRmssdMs;
  final double? meanPolarSdnnMs;
  final int? restingHeartRateSnapshotBpm;

  const TrialSessionSummary({
    required this.participantId,
    required this.sessionId,
    required this.totalTimeInZone,
    required this.percentTimeInZone,
    required this.timeBelowZone,
    required this.timeAboveZone,
    required this.numberOfTempoChanges,
    required this.numberOfSourceSwitches,
    required this.earlyStop,
    this.timeToFirstTargetZone,
    this.meanSelectedHr,
    this.meanOpenearableHr,
    this.meanPolarHr,
    this.openearableHrMaeVsPolar,
    this.openearableHrMaeVsPolarGoodQualityOnly,
    this.meanCadence,
    this.meanMusicBpm,
    this.cadenceToMusicErrorMeanAbs,
    this.earlyStopReason,
    this.feelingScale,
    this.feltArousalScale,
    this.rpeCr10,
    this.musicHelpfulnessLikert,
    this.discomfortLikert,
    this.tempoChangeNoticeabilityLikert,
    this.beatSynchronizationLikert,
    this.perceivedControlLikert,
    this.motivationLikert,
    this.enjoymentLikert,
    this.feedbackText,
    this.feedbackSource,
    this.feedbackCompleted,
    this.externalQuestionnaireStatus,
    this.interviewAudioRecorded,
    this.interviewAudioRelativePath,
    this.interviewAudioDurationMs,
    this.interviewAudioFormat,
    this.minSelectedHr,
    this.maxSelectedHr,
    this.minSelectedCadence,
    this.maxSelectedCadence,
    this.meanPolarRmssdMs,
    this.meanPolarSdnnMs,
    this.restingHeartRateSnapshotBpm,
  });

  factory TrialSessionSummary.fromSamples({
    required TrialSessionMetadata metadata,
    required List<TrialDerivedTimelineSample> samples,
    required List<TrialAdaptationEvent> adaptationEvents,
    TrialFeedback? feedback,
    TrialExternalQuestionnaireStatus? externalQuestionnaireStatus,
    TrialInterviewAudioMetadata? interviewAudioMetadata,
    String? feedbackSource,
    bool? feedbackCompleted,
  }) {
    int inZone = 0;
    int below = 0;
    int above = 0;
    int? firstInZoneSecond;

    final List<double> selectedHrValues = <double>[];
    final List<double> openearableHrValues = <double>[];
    final List<double> polarHrValues = <double>[];
    final List<double> polarRmssdValues = <double>[];
    final List<double> polarSdnnValues = <double>[];
    final List<double> openearablePolarAbsError = <double>[];
    final List<double> openearablePolarAbsErrorGoodQuality = <double>[];
    final List<double> cadenceValues = <double>[];
    final List<double> musicBpmValues = <double>[];
    final List<double> cadenceMusicAbsError = <double>[];

    String? previousHrSource;
    int sourceSwitches = 0;

    for (int index = 0; index < samples.length; index++) {
      final TrialDerivedTimelineSample sample = samples[index];
      final double? selectedHr = sample.selectedHr;
      final double? targetLow = sample.targetHrLow;
      final double? targetHigh = sample.targetHrHigh;

      if (selectedHr != null) {
        selectedHrValues.add(selectedHr);
      }
      if (sample.openearableHr != null) {
        openearableHrValues.add(sample.openearableHr!);
      }
      if (sample.polarHr != null) {
        polarHrValues.add(sample.polarHr!);
      }
      if (sample.polarRmssdMs != null) {
        polarRmssdValues.add(sample.polarRmssdMs!);
      }
      if (sample.polarSdnnMs != null) {
        polarSdnnValues.add(sample.polarSdnnMs!);
      }

      if (sample.openearableHr != null && sample.polarHr != null) {
        final double error = (sample.openearableHr! - sample.polarHr!).abs();
        openearablePolarAbsError.add(error);

        if (_isGoodOpenearablePpgQuality(sample.openearablePpgQuality)) {
          openearablePolarAbsErrorGoodQuality.add(error);
        }
      }

      final double? selectedCadence = _resolveSelectedCadence(sample);
      if (selectedCadence != null) {
        cadenceValues.add(selectedCadence);
      }
      if (sample.effectiveMusicBpm != null) {
        musicBpmValues.add(sample.effectiveMusicBpm!);
      }
      if (selectedCadence != null && sample.effectiveMusicBpm != null) {
        cadenceMusicAbsError
            .add((selectedCadence - sample.effectiveMusicBpm!).abs());
      }

      if (selectedHr != null && targetLow != null && targetHigh != null) {
        if (selectedHr < targetLow) {
          below += 1;
        } else if (selectedHr > targetHigh) {
          above += 1;
        } else {
          inZone += 1;
          firstInZoneSecond ??= _sampleSecond(sample, index);
        }
      }

      final String? currentSource = sample.selectedHrSource;
      if (currentSource != null && currentSource.isNotEmpty) {
        if (previousHrSource != null && currentSource != previousHrSource) {
          sourceSwitches += 1;
        }
        previousHrSource = currentSource;
      }
    }

    int tempoChanges = 0;
    for (final TrialAdaptationEvent event in adaptationEvents) {
      final double? previous = event.previousEffectiveMusicBpm;
      final double? next = event.newEffectiveMusicBpm;
      if (previous != null && next != null && previous != next) {
        tempoChanges += 1;
      }
    }

    final int sampleCount = samples.length;
    final double percentInZone =
        sampleCount == 0 ? 0.0 : (inZone / sampleCount) * 100.0;

    final TrialInterviewAudioMetadata? resolvedInterviewAudioMetadata =
        interviewAudioMetadata ?? metadata.interviewAudioMetadata;
    final TrialExternalQuestionnaireStatus?
        resolvedExternalQuestionnaireStatus =
        externalQuestionnaireStatus ?? metadata.externalQuestionnaireStatus;
    final String? derivedFeedbackSource = feedbackSource ??
        _deriveFeedbackSource(
          metadata.feedbackModeSnapshot,
          feedback,
          resolvedExternalQuestionnaireStatus,
        );
    final bool derivedFeedbackCompleted = feedbackCompleted ??
        (feedback != null ||
            _isExternalQuestionnaireComplete(
              resolvedExternalQuestionnaireStatus,
            ));
    final String? derivedExternalQuestionnaireStatus =
        _deriveExternalQuestionnaireStatus(
      metadata,
      resolvedExternalQuestionnaireStatus,
    );

    return TrialSessionSummary(
      participantId: metadata.participantId,
      sessionId: metadata.sessionId,
      timeToFirstTargetZone: firstInZoneSecond,
      totalTimeInZone: inZone,
      percentTimeInZone: percentInZone,
      timeBelowZone: below,
      timeAboveZone: above,
      meanSelectedHr: _mean(selectedHrValues),
      meanOpenearableHr: _mean(openearableHrValues),
      meanPolarHr: _mean(polarHrValues),
      openearableHrMaeVsPolar: _mean(openearablePolarAbsError),
      openearableHrMaeVsPolarGoodQualityOnly:
          _mean(openearablePolarAbsErrorGoodQuality),
      meanCadence: _mean(cadenceValues),
      meanMusicBpm: _mean(musicBpmValues),
      cadenceToMusicErrorMeanAbs: _mean(cadenceMusicAbsError),
      numberOfTempoChanges: tempoChanges,
      numberOfSourceSwitches: sourceSwitches,
      earlyStop: metadata.earlyStop ?? false,
      earlyStopReason: metadata.earlyStopReason,
      feelingScale: feedback?.feelingScale,
      feltArousalScale: feedback?.feltArousalScale,
      rpeCr10: feedback?.rpeCr10,
      musicHelpfulnessLikert: feedback?.musicHelpfulnessLikert,
      discomfortLikert: feedback?.discomfortLikert,
      tempoChangeNoticeabilityLikert: feedback?.tempoChangeNoticeabilityLikert,
      beatSynchronizationLikert: feedback?.beatSynchronizationLikert,
      perceivedControlLikert: feedback?.perceivedControlLikert,
      motivationLikert: feedback?.motivationLikert,
      enjoymentLikert: feedback?.enjoymentLikert,
      feedbackText: feedback?.feedbackText,
      feedbackSource: derivedFeedbackSource,
      feedbackCompleted: derivedFeedbackCompleted,
      externalQuestionnaireStatus: derivedExternalQuestionnaireStatus,
      interviewAudioRecorded: _deriveInterviewAudioRecorded(
        metadata.interviewAudioEnabled,
        resolvedInterviewAudioMetadata,
      ),
      interviewAudioRelativePath: resolvedInterviewAudioMetadata?.relativePath,
      interviewAudioDurationMs: resolvedInterviewAudioMetadata?.durationMs,
      interviewAudioFormat: resolvedInterviewAudioMetadata?.actualFormat ??
          resolvedInterviewAudioMetadata?.requestedFormat,
      minSelectedHr: _minimum(selectedHrValues),
      maxSelectedHr: _maximum(selectedHrValues),
      minSelectedCadence: _minimum(cadenceValues),
      maxSelectedCadence: _maximum(cadenceValues),
      meanPolarRmssdMs: _mean(polarRmssdValues),
      meanPolarSdnnMs: _mean(polarSdnnValues),
      restingHeartRateSnapshotBpm: metadata.restingHeartRateSnapshotBpm,
    );
  }

  TrialSessionSummary copyWith({
    Object? participantId = _unset,
    Object? sessionId = _unset,
    Object? timeToFirstTargetZone = _unset,
    Object? totalTimeInZone = _unset,
    Object? percentTimeInZone = _unset,
    Object? timeBelowZone = _unset,
    Object? timeAboveZone = _unset,
    Object? meanSelectedHr = _unset,
    Object? meanOpenearableHr = _unset,
    Object? meanPolarHr = _unset,
    Object? openearableHrMaeVsPolar = _unset,
    Object? openearableHrMaeVsPolarGoodQualityOnly = _unset,
    Object? meanCadence = _unset,
    Object? meanMusicBpm = _unset,
    Object? cadenceToMusicErrorMeanAbs = _unset,
    Object? numberOfTempoChanges = _unset,
    Object? numberOfSourceSwitches = _unset,
    Object? earlyStop = _unset,
    Object? earlyStopReason = _unset,
    Object? feelingScale = _unset,
    Object? feltArousalScale = _unset,
    Object? rpeCr10 = _unset,
    Object? musicHelpfulnessLikert = _unset,
    Object? discomfortLikert = _unset,
    Object? tempoChangeNoticeabilityLikert = _unset,
    Object? beatSynchronizationLikert = _unset,
    Object? perceivedControlLikert = _unset,
    Object? motivationLikert = _unset,
    Object? enjoymentLikert = _unset,
    Object? feedbackText = _unset,
    Object? feedbackSource = _unset,
    Object? feedbackCompleted = _unset,
    Object? externalQuestionnaireStatus = _unset,
    Object? interviewAudioRecorded = _unset,
    Object? interviewAudioRelativePath = _unset,
    Object? interviewAudioDurationMs = _unset,
    Object? interviewAudioFormat = _unset,
    Object? minSelectedHr = _unset,
    Object? maxSelectedHr = _unset,
    Object? minSelectedCadence = _unset,
    Object? maxSelectedCadence = _unset,
    Object? meanPolarRmssdMs = _unset,
    Object? meanPolarSdnnMs = _unset,
    Object? restingHeartRateSnapshotBpm = _unset,
  }) {
    return TrialSessionSummary(
      participantId: participantId == _unset
          ? this.participantId
          : participantId as String,
      sessionId: sessionId == _unset ? this.sessionId : sessionId as String,
      timeToFirstTargetZone: timeToFirstTargetZone == _unset
          ? this.timeToFirstTargetZone
          : timeToFirstTargetZone as int?,
      totalTimeInZone: totalTimeInZone == _unset
          ? this.totalTimeInZone
          : totalTimeInZone as int,
      percentTimeInZone: percentTimeInZone == _unset
          ? this.percentTimeInZone
          : percentTimeInZone as double,
      timeBelowZone:
          timeBelowZone == _unset ? this.timeBelowZone : timeBelowZone as int,
      timeAboveZone:
          timeAboveZone == _unset ? this.timeAboveZone : timeAboveZone as int,
      meanSelectedHr: meanSelectedHr == _unset
          ? this.meanSelectedHr
          : meanSelectedHr as double?,
      meanOpenearableHr: meanOpenearableHr == _unset
          ? this.meanOpenearableHr
          : meanOpenearableHr as double?,
      meanPolarHr:
          meanPolarHr == _unset ? this.meanPolarHr : meanPolarHr as double?,
      openearableHrMaeVsPolar: openearableHrMaeVsPolar == _unset
          ? this.openearableHrMaeVsPolar
          : openearableHrMaeVsPolar as double?,
      openearableHrMaeVsPolarGoodQualityOnly:
          openearableHrMaeVsPolarGoodQualityOnly == _unset
              ? this.openearableHrMaeVsPolarGoodQualityOnly
              : openearableHrMaeVsPolarGoodQualityOnly as double?,
      meanCadence:
          meanCadence == _unset ? this.meanCadence : meanCadence as double?,
      meanMusicBpm:
          meanMusicBpm == _unset ? this.meanMusicBpm : meanMusicBpm as double?,
      cadenceToMusicErrorMeanAbs: cadenceToMusicErrorMeanAbs == _unset
          ? this.cadenceToMusicErrorMeanAbs
          : cadenceToMusicErrorMeanAbs as double?,
      numberOfTempoChanges: numberOfTempoChanges == _unset
          ? this.numberOfTempoChanges
          : numberOfTempoChanges as int,
      numberOfSourceSwitches: numberOfSourceSwitches == _unset
          ? this.numberOfSourceSwitches
          : numberOfSourceSwitches as int,
      earlyStop: earlyStop == _unset ? this.earlyStop : earlyStop as bool,
      earlyStopReason: earlyStopReason == _unset
          ? this.earlyStopReason
          : earlyStopReason as String?,
      feelingScale:
          feelingScale == _unset ? this.feelingScale : feelingScale as int?,
      feltArousalScale: feltArousalScale == _unset
          ? this.feltArousalScale
          : feltArousalScale as int?,
      rpeCr10: rpeCr10 == _unset ? this.rpeCr10 : rpeCr10 as double?,
      musicHelpfulnessLikert: musicHelpfulnessLikert == _unset
          ? this.musicHelpfulnessLikert
          : musicHelpfulnessLikert as int?,
      discomfortLikert: discomfortLikert == _unset
          ? this.discomfortLikert
          : discomfortLikert as int?,
      tempoChangeNoticeabilityLikert: tempoChangeNoticeabilityLikert == _unset
          ? this.tempoChangeNoticeabilityLikert
          : tempoChangeNoticeabilityLikert as int?,
      beatSynchronizationLikert: beatSynchronizationLikert == _unset
          ? this.beatSynchronizationLikert
          : beatSynchronizationLikert as int?,
      perceivedControlLikert: perceivedControlLikert == _unset
          ? this.perceivedControlLikert
          : perceivedControlLikert as int?,
      motivationLikert: motivationLikert == _unset
          ? this.motivationLikert
          : motivationLikert as int?,
      enjoymentLikert: enjoymentLikert == _unset
          ? this.enjoymentLikert
          : enjoymentLikert as int?,
      feedbackText:
          feedbackText == _unset ? this.feedbackText : feedbackText as String?,
      feedbackSource: feedbackSource == _unset
          ? this.feedbackSource
          : feedbackSource as String?,
      feedbackCompleted: feedbackCompleted == _unset
          ? this.feedbackCompleted
          : feedbackCompleted as bool?,
      externalQuestionnaireStatus: externalQuestionnaireStatus == _unset
          ? this.externalQuestionnaireStatus
          : externalQuestionnaireStatus as String?,
      interviewAudioRecorded: interviewAudioRecorded == _unset
          ? this.interviewAudioRecorded
          : interviewAudioRecorded as bool?,
      interviewAudioRelativePath: interviewAudioRelativePath == _unset
          ? this.interviewAudioRelativePath
          : interviewAudioRelativePath as String?,
      interviewAudioDurationMs: interviewAudioDurationMs == _unset
          ? this.interviewAudioDurationMs
          : interviewAudioDurationMs as int?,
      interviewAudioFormat: interviewAudioFormat == _unset
          ? this.interviewAudioFormat
          : interviewAudioFormat as String?,
      minSelectedHr: minSelectedHr == _unset
          ? this.minSelectedHr
          : minSelectedHr as double?,
      maxSelectedHr: maxSelectedHr == _unset
          ? this.maxSelectedHr
          : maxSelectedHr as double?,
      minSelectedCadence: minSelectedCadence == _unset
          ? this.minSelectedCadence
          : minSelectedCadence as double?,
      maxSelectedCadence: maxSelectedCadence == _unset
          ? this.maxSelectedCadence
          : maxSelectedCadence as double?,
      meanPolarRmssdMs: meanPolarRmssdMs == _unset
          ? this.meanPolarRmssdMs
          : meanPolarRmssdMs as double?,
      meanPolarSdnnMs: meanPolarSdnnMs == _unset
          ? this.meanPolarSdnnMs
          : meanPolarSdnnMs as double?,
      restingHeartRateSnapshotBpm: restingHeartRateSnapshotBpm == _unset
          ? this.restingHeartRateSnapshotBpm
          : restingHeartRateSnapshotBpm as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'participant_id': participantId,
      'session_id': sessionId,
      'time_to_first_target_zone': timeToFirstTargetZone,
      'total_time_in_zone': totalTimeInZone,
      'percent_time_in_zone': percentTimeInZone,
      'time_below_zone': timeBelowZone,
      'time_above_zone': timeAboveZone,
      'mean_selected_hr': meanSelectedHr,
      'mean_openearable_hr': meanOpenearableHr,
      'mean_polar_hr': meanPolarHr,
      'openearable_hr_mae_vs_polar': openearableHrMaeVsPolar,
      'openearable_hr_mae_vs_polar_good_quality_only':
          openearableHrMaeVsPolarGoodQualityOnly,
      'mean_cadence': meanCadence,
      'mean_music_bpm': meanMusicBpm,
      'cadence_to_music_error_mean_abs': cadenceToMusicErrorMeanAbs,
      'number_of_tempo_changes': numberOfTempoChanges,
      'number_of_source_switches': numberOfSourceSwitches,
      'early_stop': earlyStop,
      'early_stop_reason': earlyStopReason,
      'feeling_scale': feelingScale,
      'felt_arousal_scale': feltArousalScale,
      'rpe_cr10': rpeCr10,
      'music_helpfulness_likert': musicHelpfulnessLikert,
      'discomfort_likert': discomfortLikert,
      'tempo_change_noticeability_likert': tempoChangeNoticeabilityLikert,
      'beat_synchronization_likert': beatSynchronizationLikert,
      'perceived_control_likert': perceivedControlLikert,
      'motivation_likert': motivationLikert,
      'enjoyment_likert': enjoymentLikert,
      'feedback_text': feedbackText,
      'feedback_source': feedbackSource,
      'feedback_completed': feedbackCompleted,
      'external_questionnaire_status': externalQuestionnaireStatus,
      'interview_audio_recorded': interviewAudioRecorded,
      'interview_audio_relative_path': interviewAudioRelativePath,
      'interview_audio_duration_ms': interviewAudioDurationMs,
      'interview_audio_format': interviewAudioFormat,
      'min_selected_hr': minSelectedHr,
      'max_selected_hr': maxSelectedHr,
      'min_selected_cadence': minSelectedCadence,
      'max_selected_cadence': maxSelectedCadence,
      'mean_polar_rmssd_ms': meanPolarRmssdMs,
      'mean_polar_sdnn_ms': meanPolarSdnnMs,
      'resting_heart_rate_snapshot_bpm': restingHeartRateSnapshotBpm,
    };
  }

  factory TrialSessionSummary.fromJson(Map<String, dynamic> json) {
    return TrialSessionSummary(
      participantId: json['participant_id'] as String,
      sessionId: json['session_id'] as String,
      timeToFirstTargetZone: _toInt(json['time_to_first_target_zone']),
      totalTimeInZone: _toInt(json['total_time_in_zone']) ?? 0,
      percentTimeInZone: _toDouble(json['percent_time_in_zone']) ?? 0,
      timeBelowZone: _toInt(json['time_below_zone']) ?? 0,
      timeAboveZone: _toInt(json['time_above_zone']) ?? 0,
      meanSelectedHr: _toDouble(json['mean_selected_hr']),
      meanOpenearableHr: _toDouble(json['mean_openearable_hr']),
      meanPolarHr: _toDouble(json['mean_polar_hr']),
      openearableHrMaeVsPolar: _toDouble(json['openearable_hr_mae_vs_polar']),
      openearableHrMaeVsPolarGoodQualityOnly:
          _toDouble(json['openearable_hr_mae_vs_polar_good_quality_only']),
      meanCadence: _toDouble(json['mean_cadence']),
      meanMusicBpm: _toDouble(json['mean_music_bpm']),
      cadenceToMusicErrorMeanAbs:
          _toDouble(json['cadence_to_music_error_mean_abs']),
      numberOfTempoChanges: _toInt(json['number_of_tempo_changes']) ?? 0,
      numberOfSourceSwitches: _toInt(json['number_of_source_switches']) ?? 0,
      earlyStop: json['early_stop'] as bool? ?? false,
      earlyStopReason: json['early_stop_reason'] as String?,
      feelingScale: _toInt(json['feeling_scale']),
      feltArousalScale: _toInt(json['felt_arousal_scale']),
      rpeCr10: _toDouble(json['rpe_cr10']),
      musicHelpfulnessLikert: _toInt(json['music_helpfulness_likert']),
      discomfortLikert: _toInt(json['discomfort_likert']),
      tempoChangeNoticeabilityLikert:
          _toInt(json['tempo_change_noticeability_likert']),
      beatSynchronizationLikert: _toInt(json['beat_synchronization_likert']),
      perceivedControlLikert: _toInt(json['perceived_control_likert']),
      motivationLikert: _toInt(json['motivation_likert']),
      enjoymentLikert: _toInt(json['enjoyment_likert']),
      feedbackText: json['feedback_text'] as String?,
      feedbackSource: json['feedback_source'] as String?,
      feedbackCompleted: json['feedback_completed'] as bool?,
      externalQuestionnaireStatus:
          json['external_questionnaire_status'] as String?,
      interviewAudioRecorded: json['interview_audio_recorded'] as bool?,
      interviewAudioRelativePath:
          json['interview_audio_relative_path'] as String?,
      interviewAudioDurationMs: _toInt(json['interview_audio_duration_ms']),
      interviewAudioFormat: json['interview_audio_format'] as String?,
      minSelectedHr: _toDouble(json['min_selected_hr']),
      maxSelectedHr: _toDouble(json['max_selected_hr']),
      minSelectedCadence: _toDouble(json['min_selected_cadence']),
      maxSelectedCadence: _toDouble(json['max_selected_cadence']),
      meanPolarRmssdMs: _toDouble(json['mean_polar_rmssd_ms']),
      meanPolarSdnnMs: _toDouble(json['mean_polar_sdnn_ms']),
      restingHeartRateSnapshotBpm:
          _toInt(json['resting_heart_rate_snapshot_bpm']),
    );
  }

  List<String> toCsvRow() {
    return <Object?>[
      participantId,
      sessionId,
      timeToFirstTargetZone,
      totalTimeInZone,
      percentTimeInZone,
      timeBelowZone,
      timeAboveZone,
      meanSelectedHr,
      meanOpenearableHr,
      meanPolarHr,
      openearableHrMaeVsPolar,
      openearableHrMaeVsPolarGoodQualityOnly,
      meanCadence,
      meanMusicBpm,
      cadenceToMusicErrorMeanAbs,
      numberOfTempoChanges,
      numberOfSourceSwitches,
      earlyStop,
      earlyStopReason,
      feelingScale,
      feltArousalScale,
      rpeCr10,
      musicHelpfulnessLikert,
      discomfortLikert,
      tempoChangeNoticeabilityLikert,
      beatSynchronizationLikert,
      perceivedControlLikert,
      motivationLikert,
      enjoymentLikert,
      feedbackText,
      feedbackSource,
      feedbackCompleted,
      externalQuestionnaireStatus,
      interviewAudioRecorded,
      interviewAudioRelativePath,
      interviewAudioDurationMs,
      interviewAudioFormat,
      minSelectedHr,
      maxSelectedHr,
      minSelectedCadence,
      maxSelectedCadence,
      meanPolarRmssdMs,
      meanPolarSdnnMs,
      restingHeartRateSnapshotBpm,
    ].map(TrialCsvUtils.escapeCsvValue).toList(growable: false);
  }

  static String? _deriveFeedbackSource(
    TrialFeedbackMode? feedbackModeSnapshot,
    TrialFeedback? feedback,
    TrialExternalQuestionnaireStatus? externalQuestionnaireStatus,
  ) {
    if (feedback != null) {
      return 'in_app';
    }
    if (externalQuestionnaireStatus != null) {
      return 'external_questionnaire';
    }
    return feedbackModeSnapshot?.serializedLabel;
  }

  static String? _deriveExternalQuestionnaireStatus(
    TrialSessionMetadata metadata,
    TrialExternalQuestionnaireStatus? externalQuestionnaireStatus,
  ) {
    if (externalQuestionnaireStatus != null) {
      return externalQuestionnaireStatus.status.serializedLabel;
    }
    final ExternalQuestionnaireProvider provider =
        metadata.externalQuestionnaireConfigSnapshot?.provider ??
            ExternalQuestionnaireProvider.none;
    return switch (provider) {
      ExternalQuestionnaireProvider.none =>
        ExternalQuestionnaireStatusValue.notConfigured.serializedLabel,
      ExternalQuestionnaireProvider.sosciSurvey =>
        ExternalQuestionnaireStatusValue.ready.serializedLabel,
      ExternalQuestionnaireProvider.customUrl =>
        ExternalQuestionnaireStatusValue.ready.serializedLabel,
    };
  }

  static bool _isExternalQuestionnaireComplete(
    TrialExternalQuestionnaireStatus? externalQuestionnaireStatus,
  ) {
    final ExternalQuestionnaireStatusValue? status =
        externalQuestionnaireStatus?.status;
    return status == ExternalQuestionnaireStatusValue.returned ||
        status == ExternalQuestionnaireStatusValue.manuallyMarkedCompleted;
  }

  static bool _deriveInterviewAudioRecorded(
    bool? interviewAudioEnabled,
    TrialInterviewAudioMetadata? interviewAudioMetadata,
  ) {
    if (interviewAudioMetadata == null) {
      return false;
    }
    if (interviewAudioMetadata.status == TrialInterviewAudioStatus.disabled) {
      return false;
    }
    if (interviewAudioEnabled == false) {
      return false;
    }
    return interviewAudioMetadata.status == TrialInterviewAudioStatus.saved ||
        interviewAudioMetadata.status == TrialInterviewAudioStatus.stopped ||
        interviewAudioMetadata.status == TrialInterviewAudioStatus.recording;
  }

  static int _sampleSecond(TrialDerivedTimelineSample sample, int index) {
    if (sample.sessionElapsedMs != null) {
      return (sample.sessionElapsedMs! / 1000).floor();
    }
    return index;
  }

  static bool _isGoodOpenearablePpgQuality(String? quality) {
    final String normalized = quality?.trim().toLowerCase() ?? '';
    return normalized == 'good' ||
        normalized == 'usable' ||
        normalized == 'excellent';
  }

  static double? _resolveSelectedCadence(TrialDerivedTimelineSample sample) {
    final String source = sample.selectedCadenceSource?.toLowerCase() ?? '';
    if (source.contains('polar')) {
      return sample.cadencePolar;
    }
    if (source.contains('earable') || source.contains('open')) {
      return sample.cadenceEarable;
    }
    return sample.cadenceEarable ?? sample.cadencePolar;
  }

  static double? _mean(List<double> values) {
    if (values.isEmpty) {
      return null;
    }
    final double sum = values.fold<double>(
      0,
      (double previous, double value) => previous + value,
    );
    return sum / values.length;
  }

  static double? _minimum(List<double> values) {
    if (values.isEmpty) return null;
    return values.reduce((a, b) => a < b ? a : b);
  }

  static double? _maximum(List<double> values) {
    if (values.isEmpty) return null;
    return values.reduce((a, b) => a > b ? a : b);
  }

  static int? _toInt(Object? value) {
    if (value is num) {
      return value.toInt();
    }
    return null;
  }

  static double? _toDouble(Object? value) {
    if (value is num) {
      return value.toDouble();
    }
    return null;
  }
}
