import 'package:flutter/material.dart';
import 'package:flutter_platform_widgets/flutter_platform_widgets.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_detector_mode.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_audio_settings.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_profile_settings.dart';
import 'package:open_wearable/apps/cadence_control/model/run_session_config.dart';
import 'package:open_wearable/apps/cadence_control/model/heart_rate_zone.dart';
import 'package:open_wearable/apps/cadence_control/model/adaptive_tempo_config.dart';
import 'package:open_wearable/apps/cadence_control/model/controller_hr_source_priority.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_external_questionnaire_config.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_external_questionnaire_status.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_feedback_mode.dart';

class CadenceSettingsPage extends StatefulWidget {
  final CadenceProfileSettings initialSettings;
  final Future<int?> Function()? onRecordRestingHeartRateSnapshot;
  final String? restingHeartRateSnapshotLabel;

  const CadenceSettingsPage({
    super.key,
    required this.initialSettings,
    this.onRecordRestingHeartRateSnapshot,
    this.restingHeartRateSnapshotLabel,
  });

  @override
  State<CadenceSettingsPage> createState() => _CadenceSettingsPageState();
}

class _CadenceSettingsPageState extends State<CadenceSettingsPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _participantIdController;
  late final TextEditingController _ageController;
  late final TextEditingController _heightController;
  late final TextEditingController _weightController;
  late final TextEditingController _restingHeartRateController;
  late final TextEditingController _measuredMaxHeartRateController;
  late HrMaxMeasurementSource? _measuredHrMaxSource;
  late bool _usuallyRunsWithMusic;
  late final TextEditingController _weeklyRunningKmController;
  late final TextEditingController _manualTargetHeartRateController;
  late HeartRateZone _targetHeartRateZone;
  late WeatherCondition? _weatherCondition;
  late final TextEditingController _temperatureController;
  late final TextEditingController _windSpeedController;
  late RunningSurface? _runningSurface;
  late final TextEditingController _manualTempoController;
  late AthleteGender _selectedGender;
  late String _selectedExperienceCategory;
  late int _selectedWarmupSeconds;
  late int _selectedTargetRunSeconds;
  late int _selectedCooldownSeconds;
  late StudyCondition _selectedCondition;
  late bool _musicDuringWarmup;
  late bool _musicDuringCooldown;
  late CadenceAudioOutputMode _audioOutputMode;
  late int _assetAudioVolumePercent;
  late int _metronomeVolumePercent;
  late int _metronomeTimeSignature;
  late String _metronomeMainAssetId;
  late String _metronomeAccentAssetId;
  late bool _metronomeTickLoggingEnabled;
  late CadenceDetectorMode _selectedDetectorMode;
  // adaptive controller UI fields
  late AdaptiveControlMethod _adaptiveMethod;
  late TextEditingController _hrSmoothingWindowController;
  late TextEditingController _outsideZoneMarginController;
  late TextEditingController _continuousStepPercentController;
  late TextEditingController _jumpStepPercentController;
  late TextEditingController _settlingGateController;
  late TextEditingController _comfortClampController;
  late bool _showAdaptiveDebug;
  late bool _adaptDuringCooldown;
  late ControllerHrSourcePriority _controllerPriority;
  late CadenceRecordingFileLocation _recordingFileLocation;
  late TrialFeedbackMode _feedbackMode;
  late ExternalQuestionnaireProvider _questionnaireProvider;
  late final TextEditingController _questionnaireBaseUrlController;
  late final TextEditingController _questionnaireIdController;
  late final TextEditingController _questionnaireLanguageController;
  late bool _includeQuestionnaireParticipantId;
  late bool _includeQuestionnaireSessionId;
  late bool _includeQuestionnaireCondition;
  late bool _includeQuestionnaireSessionSequence;
  late bool _interviewAudioEnabled;

  @override
  void initState() {
    super.initState();
    _participantIdController = TextEditingController(
      text: widget.initialSettings.participantId,
    );
    _selectedGender = widget.initialSettings.gender;
    _selectedExperienceCategory =
        widget.initialSettings.runningExperienceCategory;
    _ageController =
        TextEditingController(text: widget.initialSettings.age.toString());
    _heightController = TextEditingController(
      text: widget.initialSettings.heightCm?.toString() ?? '',
    );
    _weightController = TextEditingController(
      text: widget.initialSettings.weightKg?.toString() ?? '',
    );
    _restingHeartRateController = TextEditingController(
      text: widget.initialSettings.restingHeartRateBpm?.toString() ?? '',
    );
    _measuredMaxHeartRateController = TextEditingController(
      text: widget.initialSettings.measuredMaxHeartRate?.toString() ?? '',
    );
    _measuredHrMaxSource = widget.initialSettings.measuredHrMaxSource;
    _usuallyRunsWithMusic = widget.initialSettings.usuallyRunsWithMusic;
    _targetHeartRateZone = widget.initialSettings.targetHeartRateZone;
    _weatherCondition = widget.initialSettings.weatherCondition;
    _temperatureController = TextEditingController(
      text: widget.initialSettings.ambientTemperatureCelsius?.toString() ?? '',
    );
    _windSpeedController = TextEditingController(
      text: widget.initialSettings.windSpeedKmh?.toString() ?? '',
    );
    _runningSurface = widget.initialSettings.runningSurface;
    _weeklyRunningKmController = TextEditingController(
      text: widget.initialSettings.weeklyRunningKm.toString(),
    );
    _manualTargetHeartRateController = TextEditingController(
      text: widget.initialSettings.manualTargetHeartRateBpm?.toString() ?? '',
    );
    _manualTempoController = TextEditingController(
      text: widget.initialSettings.manualTempoStepBpm.toString(),
    );
    _selectedWarmupSeconds =
        widget.initialSettings.sessionWarmupDurationSeconds;
    _selectedTargetRunSeconds =
        widget.initialSettings.sessionTargetRunDurationSeconds;
    _selectedCooldownSeconds =
        widget.initialSettings.sessionCooldownGuidanceSeconds;
    _selectedCondition = widget.initialSettings.sessionCondition;
    _musicDuringWarmup = widget.initialSettings.sessionMusicDuringWarmup;
    _musicDuringCooldown = widget.initialSettings.sessionMusicDuringCooldown;
    _audioOutputMode = widget.initialSettings.audioOutputMode;
    _assetAudioVolumePercent = widget.initialSettings.assetAudioVolumePercent;
    _metronomeVolumePercent = widget.initialSettings.metronomeVolumePercent;
    _metronomeTimeSignature = widget.initialSettings.metronomeTimeSignature;
    _metronomeMainAssetId = widget.initialSettings.metronomeMainAssetId;
    _metronomeAccentAssetId = widget.initialSettings.metronomeAccentAssetId;
    _metronomeTickLoggingEnabled =
        widget.initialSettings.metronomeTickLoggingEnabled;
    _selectedDetectorMode = widget.initialSettings.cadenceDetectorMode;
    _adaptiveMethod = widget.initialSettings.adaptiveControlMethod;
    _hrSmoothingWindowController = TextEditingController(
      text: widget.initialSettings.hrSmoothingWindowSeconds.toString(),
    );
    _outsideZoneMarginController = TextEditingController(
      text: widget.initialSettings.outsideZoneMarginBpm.toString(),
    );
    _continuousStepPercentController = TextEditingController(
      text: widget.initialSettings.continuousStepPercent.toString(),
    );
    _jumpStepPercentController = TextEditingController(
      text: widget.initialSettings.jumpStepPercent.toString(),
    );
    _settlingGateController = TextEditingController(
      text: widget.initialSettings.settlingGateSeconds.toString(),
    );
    _comfortClampController = TextEditingController(
      text: widget.initialSettings.comfortClampPercent.toString(),
    );
    _showAdaptiveDebug = widget.initialSettings.showAdaptiveDebug;
    _adaptDuringCooldown = widget.initialSettings.sessionAdaptDuringCooldown;
    _controllerPriority = widget.initialSettings.controllerHrSourcePriority;
    _recordingFileLocation = widget.initialSettings.recordingFileLocation;
    final questionnaire = widget.initialSettings.externalQuestionnaireConfig;
    _feedbackMode = widget.initialSettings.feedbackMode;
    _questionnaireProvider = questionnaire.provider;
    _questionnaireBaseUrlController = TextEditingController(
      text: questionnaire.baseUrl ??
          (questionnaire.provider == ExternalQuestionnaireProvider.sosciSurvey
              ? CadenceProfileSettings.defaultSosciSurveyBaseUrl
              : ''),
    );
    _questionnaireIdController =
        TextEditingController(text: questionnaire.questionnaireId ?? '');
    _questionnaireLanguageController =
        TextEditingController(text: questionnaire.languageCode ?? '');
    _includeQuestionnaireParticipantId = questionnaire.includeParticipantId;
    _includeQuestionnaireSessionId = questionnaire.includeSessionId;
    _includeQuestionnaireCondition = questionnaire.includeCondition;
    _includeQuestionnaireSessionSequence = questionnaire.includeSessionSequence;
    _interviewAudioEnabled = widget.initialSettings.interviewAudioEnabled;
  }

  @override
  void dispose() {
    _participantIdController.dispose();
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _restingHeartRateController.dispose();
    _measuredMaxHeartRateController.dispose();
    _temperatureController.dispose();
    _windSpeedController.dispose();
    _weeklyRunningKmController.dispose();
    _manualTargetHeartRateController.dispose();
    _manualTempoController.dispose();
    _hrSmoothingWindowController.dispose();
    _outsideZoneMarginController.dispose();
    _continuousStepPercentController.dispose();
    _jumpStepPercentController.dispose();
    _settlingGateController.dispose();
    _comfortClampController.dispose();
    _questionnaireBaseUrlController.dispose();
    _questionnaireIdController.dispose();
    _questionnaireLanguageController.dispose();
    super.dispose();
  }

  TrialExternalQuestionnaireConfig _questionnaireConfig() {
    String? optionalText(TextEditingController controller) {
      final value = controller.text.trim();
      return value.isEmpty ? null : value;
    }

    final configuredBaseUrl = optionalText(_questionnaireBaseUrlController);
    return TrialExternalQuestionnaireConfig(
      provider: _questionnaireProvider,
      baseUrl: configuredBaseUrl ??
          (_questionnaireProvider == ExternalQuestionnaireProvider.sosciSurvey
              ? CadenceProfileSettings.defaultSosciSurveyBaseUrl
              : null),
      questionnaireId: optionalText(_questionnaireIdController),
      languageCode: optionalText(_questionnaireLanguageController),
      includeParticipantId: _includeQuestionnaireParticipantId,
      includeSessionId: _includeQuestionnaireSessionId,
      includeCondition: _includeQuestionnaireCondition,
      includeSessionSequence: _includeQuestionnaireSessionSequence,
    );
  }

  CadenceProfileSettings _previewSettings() {
    final participantId = _participantIdController.text.trim();
    final parsedAge =
        int.tryParse(_ageController.text.trim()) ?? widget.initialSettings.age;
    final parsedMeasuredMaxHeartRate = int.tryParse(
      _measuredMaxHeartRateController.text.trim(),
    );
    final parsedHeight = double.tryParse(_heightController.text.trim());
    final parsedWeight = double.tryParse(_weightController.text.trim());
    final parsedRestingHeartRate =
        int.tryParse(_restingHeartRateController.text.trim());
    final parsedTemperature =
        double.tryParse(_temperatureController.text.trim());
    final parsedWindSpeed = double.tryParse(_windSpeedController.text.trim());
    final parsedWeeklyRunningKm = double.tryParse(
      _weeklyRunningKmController.text.trim(),
    );
    final parsedManualTargetHeartRate = int.tryParse(
      _manualTargetHeartRateController.text.trim(),
    );
    final parsedManualTempo =
        int.tryParse(_manualTempoController.text.trim()) ??
            widget.initialSettings.manualTempoStepBpm;

    return widget.initialSettings.copyWith(
      participantId: participantId.isEmpty
          ? widget.initialSettings.participantId
          : participantId,
      age: parsedAge,
      gender: _selectedGender,
      heightCm: parsedHeight,
      weightKg: parsedWeight,
      restingHeartRateBpm: parsedRestingHeartRate,
      measuredMaxHeartRate: parsedMeasuredMaxHeartRate,
      measuredHrMaxSource: _measuredHrMaxSource,
      usuallyRunsWithMusic: _usuallyRunsWithMusic,
      weeklyRunningKm:
          parsedWeeklyRunningKm ?? widget.initialSettings.weeklyRunningKm,
      runningExperienceCategory: _selectedExperienceCategory,
      manualTargetHeartRateBpm: parsedManualTargetHeartRate,
      targetHeartRateZone: _targetHeartRateZone,
      weatherCondition: _weatherCondition,
      ambientTemperatureCelsius: parsedTemperature,
      windSpeedKmh: parsedWindSpeed,
      runningSurface: _runningSurface,
      manualTempoStepBpm: parsedManualTempo,
      sessionWarmupDurationSeconds: _selectedWarmupSeconds,
      sessionTargetRunDurationSeconds: _selectedTargetRunSeconds,
      sessionCooldownGuidanceSeconds: _selectedCooldownSeconds,
      sessionCondition: _selectedCondition,
      sessionMusicDuringWarmup: _musicDuringWarmup,
      sessionMusicDuringCooldown: _musicDuringCooldown,
      audioOutputMode: _audioOutputMode,
      assetAudioVolumePercent: _assetAudioVolumePercent,
      metronomeVolumePercent: _metronomeVolumePercent,
      metronomeTimeSignature: _metronomeTimeSignature,
      metronomeMainAssetId: _metronomeMainAssetId,
      metronomeAccentAssetId: _metronomeAccentAssetId,
      metronomeTickLoggingEnabled: _metronomeTickLoggingEnabled,
      cadenceDetectorMode: _selectedDetectorMode,
      adaptiveControlMethod: _adaptiveMethod,
      hrSmoothingWindowSeconds:
          int.tryParse(_hrSmoothingWindowController.text) ??
              widget.initialSettings.hrSmoothingWindowSeconds,
      outsideZoneMarginBpm:
          double.tryParse(_outsideZoneMarginController.text) ??
              widget.initialSettings.outsideZoneMarginBpm,
      continuousStepPercent:
          double.tryParse(_continuousStepPercentController.text) ??
              widget.initialSettings.continuousStepPercent,
      jumpStepPercent: double.tryParse(_jumpStepPercentController.text) ??
          widget.initialSettings.jumpStepPercent,
      settlingGateSeconds: int.tryParse(_settlingGateController.text) ??
          widget.initialSettings.settlingGateSeconds,
      comfortClampPercent: double.tryParse(_comfortClampController.text) ??
          widget.initialSettings.comfortClampPercent,
      controllerHrSourcePriority: _controllerPriority,
      recordingFileLocation: _recordingFileLocation,
      feedbackMode: _feedbackMode,
      externalQuestionnaireConfig: _questionnaireConfig(),
      interviewAudioEnabled: _interviewAudioEnabled,
      showAdaptiveDebug: _showAdaptiveDebug,
      sessionAdaptDuringCooldown: _adaptDuringCooldown,
    );
  }

  void _saveAndClose() {
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) {
      return;
    }

    final participantId = _participantIdController.text.trim();
    final parsedAge = int.parse(_ageController.text.trim());
    final parsedMeasuredMaxHeartRate =
        _measuredMaxHeartRateController.text.trim().isEmpty
            ? null
            : int.parse(_measuredMaxHeartRateController.text.trim());
    final parsedHeight = _heightController.text.trim().isEmpty
        ? null
        : double.parse(_heightController.text.trim());
    final parsedWeight = _weightController.text.trim().isEmpty
        ? null
        : double.parse(_weightController.text.trim());
    final parsedRestingHeartRate =
        _restingHeartRateController.text.trim().isEmpty
            ? null
            : int.parse(_restingHeartRateController.text.trim());
    final parsedTemperature = _temperatureController.text.trim().isEmpty
        ? null
        : double.parse(_temperatureController.text.trim());
    final parsedWindSpeed = _windSpeedController.text.trim().isEmpty
        ? null
        : double.parse(_windSpeedController.text.trim());
    final parsedWeeklyRunningKm =
        double.parse(_weeklyRunningKmController.text.trim());
    final parsedManualTargetHeartRate =
        _manualTargetHeartRateController.text.trim().isEmpty
            ? null
            : int.parse(_manualTargetHeartRateController.text.trim());
    final parsedManualTempo = int.parse(_manualTempoController.text.trim());

    final nextSettings = widget.initialSettings.copyWith(
      participantId: participantId,
      age: parsedAge,
      gender: _selectedGender,
      heightCm: parsedHeight,
      weightKg: parsedWeight,
      restingHeartRateBpm: parsedRestingHeartRate,
      measuredMaxHeartRate: parsedMeasuredMaxHeartRate,
      measuredHrMaxSource: _measuredHrMaxSource,
      usuallyRunsWithMusic: _usuallyRunsWithMusic,
      weeklyRunningKm: parsedWeeklyRunningKm,
      runningExperienceCategory: _selectedExperienceCategory,
      manualTargetHeartRateBpm: parsedManualTargetHeartRate,
      targetHeartRateZone: _targetHeartRateZone,
      weatherCondition: _weatherCondition,
      ambientTemperatureCelsius: parsedTemperature,
      windSpeedKmh: parsedWindSpeed,
      runningSurface: _runningSurface,
      manualTempoStepBpm: parsedManualTempo,
      sessionWarmupDurationSeconds: _selectedWarmupSeconds,
      sessionTargetRunDurationSeconds: _selectedTargetRunSeconds,
      sessionCooldownGuidanceSeconds: _selectedCooldownSeconds,
      sessionCondition: _selectedCondition,
      sessionMusicDuringWarmup: _musicDuringWarmup,
      sessionMusicDuringCooldown: _musicDuringCooldown,
      audioOutputMode: _audioOutputMode,
      assetAudioVolumePercent: _assetAudioVolumePercent,
      metronomeVolumePercent: _metronomeVolumePercent,
      metronomeTimeSignature: _metronomeTimeSignature,
      metronomeMainAssetId: _metronomeMainAssetId,
      metronomeAccentAssetId: _metronomeAccentAssetId,
      metronomeTickLoggingEnabled: _metronomeTickLoggingEnabled,
      cadenceDetectorMode: _selectedDetectorMode,
      adaptiveControlMethod: _adaptiveMethod,
      hrSmoothingWindowSeconds:
          int.tryParse(_hrSmoothingWindowController.text) ??
              widget.initialSettings.hrSmoothingWindowSeconds,
      outsideZoneMarginBpm:
          double.tryParse(_outsideZoneMarginController.text) ??
              widget.initialSettings.outsideZoneMarginBpm,
      continuousStepPercent:
          double.tryParse(_continuousStepPercentController.text) ??
              widget.initialSettings.continuousStepPercent,
      jumpStepPercent: double.tryParse(_jumpStepPercentController.text) ??
          widget.initialSettings.jumpStepPercent,
      settlingGateSeconds: int.tryParse(_settlingGateController.text) ??
          widget.initialSettings.settlingGateSeconds,
      comfortClampPercent: double.tryParse(_comfortClampController.text) ??
          widget.initialSettings.comfortClampPercent,
      controllerHrSourcePriority: _controllerPriority,
      recordingFileLocation: _recordingFileLocation,
      feedbackMode: _feedbackMode,
      externalQuestionnaireConfig: _questionnaireConfig(),
      interviewAudioEnabled: _interviewAudioEnabled,
      showAdaptiveDebug: _showAdaptiveDebug,
      sessionAdaptDuringCooldown: _adaptDuringCooldown,
    );

    Navigator.of(context).pop(nextSettings);
  }

  Widget _sectionCard(
    BuildContext context, {
    required String title,
    required List<Widget> children,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 6,
            child: Text(value),
          ),
        ],
      ),
    );
  }

  String _formatBpmValue(double bpm) {
    final rounded = bpm.roundToDouble();
    if ((bpm - rounded).abs() < 0.05) {
      return rounded.toStringAsFixed(0);
    }
    return bpm.toStringAsFixed(1);
  }

  Future<void> _recordRestingHeartRateSnapshot() async {
    final callback = widget.onRecordRestingHeartRateSnapshot;
    if (callback == null) {
      return;
    }
    final bpm = await callback();
    if (!mounted || bpm == null) {
      return;
    }
    setState(() {
      _restingHeartRateController.text = bpm.toString();
    });
  }

  @override
  Widget build(BuildContext context) {
    final previewSettings = _previewSettings();
    final targetZone = previewSettings.targetHeartRateZone;
    final activeMaxHeartRate = previewSettings.effectiveMaxHeartRate;
    final targetCenterBpm = targetZone.targetCenterBpm(
      activeMaxHeartRate,
      restingHeartRateBpm: previewSettings.restingHeartRateBpm,
    );

    return PlatformScaffold(
      appBar: PlatformAppBar(
        title: const Text('Cadence Settings'),
        trailingActions: [
          PlatformTextButton(
            onPressed: _saveAndClose,
            child: const Text('Save'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _sectionCard(
              context,
              title: 'Participant',
              children: [
                TextFormField(
                  controller: _participantIdController,
                  textCapitalization: TextCapitalization.none,
                  decoration: const InputDecoration(
                    labelText: 'Participant ID',
                    helperText: 'Use a pseudonymous ID only.',
                  ),
                  validator: CadenceProfileSettings.validateParticipantId,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _ageController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Age',
                    suffixText: 'years',
                  ),
                  validator: CadenceProfileSettings.validateAge,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<AthleteGender>(
                  initialValue: _selectedGender,
                  decoration: const InputDecoration(labelText: 'Gender'),
                  items: const [
                    DropdownMenuItem(
                      value: AthleteGender.female,
                      child: Text('Female'),
                    ),
                    DropdownMenuItem(
                      value: AthleteGender.male,
                      child: Text('Male'),
                    ),
                    DropdownMenuItem(
                      value: AthleteGender.other,
                      child: Text('Other'),
                    ),
                  ],
                  validator: (value) =>
                      value == null ? 'Gender is required.' : null,
                  onChanged: (value) {
                    if (value == null) {
                      return;
                    }
                    setState(() {
                      _selectedGender = value;
                    });
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _heightController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Height',
                    suffixText: 'cm',
                  ),
                  validator:
                      CadenceProfileSettings.validateOptionalPositiveNumber,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _weightController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Weight',
                    suffixText: 'kg',
                  ),
                  validator:
                      CadenceProfileSettings.validateOptionalPositiveNumber,
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _restingHeartRateController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Resting heart rate',
                          suffixText: 'BPM',
                        ),
                        validator:
                            CadenceProfileSettings.validateRestingHeartRate,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: OutlinedButton.icon(
                        onPressed: widget.onRecordRestingHeartRateSnapshot ==
                                null
                            ? null
                            : _recordRestingHeartRateSnapshot,
                        icon: const Icon(Icons.monitor_heart_outlined),
                        label: const Text('Snapshot'),
                      ),
                    ),
                  ],
                ),
                if (widget.restingHeartRateSnapshotLabel != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    widget.restingHeartRateSnapshotLabel!,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 10),
                TextFormField(
                  controller: _measuredMaxHeartRateController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Measured HRmax (optional)',
                    suffixText: 'BPM',
                  ),
                  validator:
                      CadenceProfileSettings.validateMeasuredMaxHeartRate,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<HrMaxMeasurementSource?>(
                  initialValue: _measuredHrMaxSource,
                  decoration: const InputDecoration(
                    labelText: 'HRmax source (optional)',
                  ),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('Not specified')),
                    DropdownMenuItem(
                      value: HrMaxMeasurementSource.lab,
                      child: Text('Lab'),
                    ),
                    DropdownMenuItem(
                      value: HrMaxMeasurementSource.watch,
                      child: Text('Watch'),
                    ),
                    DropdownMenuItem(
                      value: HrMaxMeasurementSource.other,
                      child: Text('Other'),
                    ),
                  ],
                  onChanged: (value) =>
                      setState(() => _measuredHrMaxSource = value),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _weeklyRunningKmController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Weekly running distance',
                    suffixText: 'km',
                  ),
                  validator: CadenceProfileSettings.validateWeeklyRunningKm,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _selectedExperienceCategory,
                  decoration: const InputDecoration(
                    labelText: 'Running-frequency category',
                  ),
                  items: runningFrequencyCategories
                      .map(
                        (category) => DropdownMenuItem<String>(
                          value: category,
                          child: Text(category),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (value) {
                    if (value == null) {
                      return;
                    }
                    setState(() {
                      _selectedExperienceCategory = value;
                    });
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<bool>(
                  initialValue: _usuallyRunsWithMusic,
                  decoration: const InputDecoration(
                    labelText: 'Usually running with music?',
                  ),
                  items: const [
                    DropdownMenuItem(value: true, child: Text('Yes')),
                    DropdownMenuItem(value: false, child: Text('No')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _usuallyRunsWithMusic = value);
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            _sectionCard(
              context,
              title: 'Environment condition',
              children: [
                Text(
                  'All environment fields are optional.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<WeatherCondition?>(
                  initialValue: _weatherCondition,
                  decoration: const InputDecoration(labelText: 'Weather'),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('Not specified')),
                    DropdownMenuItem(
                      value: WeatherCondition.sunny,
                      child: Text('Sunny'),
                    ),
                    DropdownMenuItem(
                      value: WeatherCondition.partlyCloudy,
                      child: Text('Partly cloudy'),
                    ),
                    DropdownMenuItem(
                      value: WeatherCondition.cloudy,
                      child: Text('Cloudy'),
                    ),
                    DropdownMenuItem(
                      value: WeatherCondition.rain,
                      child: Text('Rain'),
                    ),
                    DropdownMenuItem(
                      value: WeatherCondition.snow,
                      child: Text('Snow'),
                    ),
                    DropdownMenuItem(
                      value: WeatherCondition.other,
                      child: Text('Other'),
                    ),
                  ],
                  onChanged: (value) =>
                      setState(() => _weatherCondition = value),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _temperatureController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Temperature',
                    suffixText: '°C',
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isEmpty || double.tryParse(text) != null) {
                      return null;
                    }
                    return 'Enter a valid temperature.';
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _windSpeedController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Wind speed',
                    suffixText: 'km/h',
                  ),
                  validator:
                      CadenceProfileSettings.validateOptionalNonNegativeNumber,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<RunningSurface?>(
                  initialValue: _runningSurface,
                  decoration: const InputDecoration(labelText: 'Surface'),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('Not specified')),
                    DropdownMenuItem(
                      value: RunningSurface.track,
                      child: Text('Track'),
                    ),
                    DropdownMenuItem(
                      value: RunningSurface.street,
                      child: Text('Street'),
                    ),
                    DropdownMenuItem(
                      value: RunningSurface.forest,
                      child: Text('Forest'),
                    ),
                    DropdownMenuItem(
                      value: RunningSurface.hillMountainTrail,
                      child: Text('Hill / mountain trail'),
                    ),
                  ],
                  onChanged: (value) => setState(() => _runningSurface = value),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _sectionCard(
              context,
              title: 'Cadence detector',
              children: [
                DropdownButtonFormField<CadenceDetectorMode>(
                  initialValue: _selectedDetectorMode,
                  decoration:
                      const InputDecoration(labelText: 'Cadence detector'),
                  isExpanded: true,
                  items: CadenceDetectorMode.values.map((mode) {
                    return DropdownMenuItem<CadenceDetectorMode>(
                      value: mode,
                      child: Text(
                        mode.label,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(growable: false),
                  onChanged: (mode) {
                    if (mode == null) return;
                    setState(() {
                      _selectedDetectorMode = mode;
                    });
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  'Legacy keeps the current behavior. Optimized earable IMU is for manual validation first.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _sectionCard(
              context,
              title: 'Heart-rate target',
              children: [
                Text(
                  'Research target. Application-specific zone model. Not medical advice.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<HeartRateZone>(
                  initialValue: _targetHeartRateZone,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Target zone'),
                  items: HeartRateZone.values
                      .map(
                        (zone) => DropdownMenuItem<HeartRateZone>(
                          value: zone,
                          child: Text(
                            '${zone.label}  ${zone.description}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _targetHeartRateZone = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _manualTargetHeartRateController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Manual target-BPM override (optional)',
                    suffixText: 'BPM',
                  ),
                  validator:
                      CadenceProfileSettings.validateManualTargetHeartRateBpm,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                _summaryRow(
                  context,
                  'Estimated HRmax',
                  '${previewSettings.estimatedMaxHeartRate.round()} BPM',
                ),
                _summaryRow(
                  context,
                  'Active HRmax value',
                  '${previewSettings.effectiveMaxHeartRate} BPM',
                ),
                _summaryRow(
                  context,
                  'Active HRmax source',
                  previewSettings.hrMaxSource.serializedLabel,
                ),
                _summaryRow(
                  context,
                  'Default selected zone',
                  '${targetZone.label} (${targetZone.description})',
                ),
                _summaryRow(
                  context,
                  'Zone percentage range',
                  targetZone.percentageRangeLabel(),
                ),
                _summaryRow(
                  context,
                  'Calculated BPM bounds',
                  targetZone.bpmRangeLabel(
                    activeMaxHeartRate,
                    restingHeartRateBpm: previewSettings.restingHeartRateBpm,
                  ),
                ),
                _summaryRow(
                  context,
                  'Target-center BPM',
                  '${_formatBpmValue(targetCenterBpm)} BPM',
                ),
                _summaryRow(
                  context,
                  'Manual override',
                  previewSettings.hasManualTargetHeartRateOverride
                      ? '${previewSettings.manualTargetHeartRateBpm} BPM (research override, not medical advice)'
                      : 'None',
                ),
              ],
            ),
            const SizedBox(height: 12),
            _sectionCard(
              context,
              title: 'Session protocol',
              children: [
                DropdownButtonFormField<CadenceRecordingFileLocation>(
                  initialValue: _recordingFileLocation,
                  decoration: const InputDecoration(
                    labelText: 'Recording file location',
                    helperText:
                        'Auto uses Android external app storage; other platforms use app documents.',
                  ),
                  items: CadenceRecordingFileLocation.values
                      .map(
                        (location) =>
                            DropdownMenuItem<CadenceRecordingFileLocation>(
                          value: location,
                          child: Text(location.label),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() {
                      _recordingFileLocation = v;
                    });
                  },
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  initialValue: _selectedWarmupSeconds,
                  decoration:
                      const InputDecoration(labelText: 'Warmup duration'),
                  items: CadenceProfileSettings.allowedWarmupOptionsSeconds
                      .map(
                        (s) => DropdownMenuItem<int>(
                          value: s,
                          child: Text(
                            '${(s ~/ 60).toString()}:${(s % 60).toString().padLeft(2, '0')}',
                          ),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() {
                      _selectedWarmupSeconds = v;
                    });
                  },
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  initialValue: _selectedTargetRunSeconds,
                  decoration:
                      const InputDecoration(labelText: 'Target-run duration'),
                  items: CadenceProfileSettings.allowedTargetRunOptionsSeconds
                      .map(
                        (s) => DropdownMenuItem<int>(
                          value: s,
                          child: Text(
                            '${(s ~/ 60).toString()}:${(s % 60).toString().padLeft(2, '0')}',
                          ),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() {
                      _selectedTargetRunSeconds = v;
                    });
                  },
                ),
                const SizedBox(height: 8),
                _sectionCard(
                  context,
                  title: 'Session audio',
                  children: [
                    DropdownButtonFormField<StudyCondition>(
                      initialValue: _selectedCondition,
                      decoration:
                          const InputDecoration(labelText: 'Study condition'),
                      items: StudyCondition.values
                          .map(
                            (s) => DropdownMenuItem<StudyCondition>(
                              value: s,
                              child: Text(s.label),
                            ),
                          )
                          .toList(growable: false),
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() {
                          _selectedCondition = v;
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<CadenceAudioOutputMode>(
                      initialValue: _audioOutputMode,
                      decoration:
                          const InputDecoration(labelText: 'Audio output mode'),
                      items: CadenceAudioOutputMode.values
                          .map(
                            (mode) => DropdownMenuItem<CadenceAudioOutputMode>(
                              value: mode,
                              child: Text(mode.label),
                            ),
                          )
                          .toList(growable: false),
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _audioOutputMode = value);
                      },
                    ),
                    const SizedBox(height: 8),
                    Text('Music volume: $_assetAudioVolumePercent%'),
                    Slider(
                      value: _assetAudioVolumePercent.toDouble(),
                      min: 0,
                      max: 100,
                      divisions: 20,
                      label: '$_assetAudioVolumePercent%',
                      onChanged: (value) => setState(
                        () => _assetAudioVolumePercent = value.round(),
                      ),
                    ),
                    Text('Metronome volume: $_metronomeVolumePercent%'),
                    Slider(
                      value: _metronomeVolumePercent.toDouble(),
                      min: 0,
                      max: 100,
                      divisions: 20,
                      label: '$_metronomeVolumePercent%',
                      onChanged: (value) => setState(
                        () => _metronomeVolumePercent = value.round(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<int>(
                      initialValue: _metronomeTimeSignature,
                      decoration: const InputDecoration(
                        labelText: 'Metronome time signature',
                      ),
                      items: List<DropdownMenuItem<int>>.generate(
                        16,
                        (index) {
                          final value = index + 1;
                          return DropdownMenuItem<int>(
                            value: value,
                            child: Text(
                              value < 2
                                  ? '$value (no accents)'
                                  : '$value beats',
                            ),
                          );
                        },
                      ),
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _metronomeTimeSignature = value);
                      },
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _metronomeMainAssetId,
                      decoration: const InputDecoration(
                        labelText: 'Main metronome sound',
                      ),
                      items: MetronomeSoundCatalog.all
                          .map(
                            (asset) => DropdownMenuItem<String>(
                              value: asset.id,
                              child: Text(asset.label),
                            ),
                          )
                          .toList(growable: false),
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _metronomeMainAssetId = value);
                      },
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _metronomeAccentAssetId,
                      decoration: const InputDecoration(
                        labelText: 'Accented metronome sound',
                      ),
                      items: MetronomeSoundCatalog.all
                          .map(
                            (asset) => DropdownMenuItem<String>(
                              value: asset.id,
                              child: Text(asset.label),
                            ),
                          )
                          .toList(growable: false),
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _metronomeAccentAssetId = value);
                      },
                    ),
                    SwitchListTile.adaptive(
                      title: const Text('Log metronome ticks'),
                      value: _metronomeTickLoggingEnabled,
                      onChanged: (value) => setState(
                        () => _metronomeTickLoggingEnabled = value,
                      ),
                    ),
                    SwitchListTile.adaptive(
                      title: const Text('Music during warmup'),
                      value: _musicDuringWarmup,
                      onChanged: (v) => setState(() {
                        _musicDuringWarmup = v;
                      }),
                    ),
                    SwitchListTile.adaptive(
                      title: const Text('Music during cooldown'),
                      value: _musicDuringCooldown,
                      onChanged: (v) => setState(() {
                        _musicDuringCooldown = v;
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  initialValue: _selectedCooldownSeconds,
                  decoration: const InputDecoration(
                    labelText: 'Cooldown guidance duration',
                  ),
                  items: CadenceProfileSettings
                      .allowedCooldownGuidanceOptionsSeconds
                      .map(
                        (s) => DropdownMenuItem<int>(
                          value: s,
                          child: Text(
                            '${(s ~/ 60).toString()}:${(s % 60).toString().padLeft(2, '0')}',
                          ),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() {
                      _selectedCooldownSeconds = v;
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            _sectionCard(
              context,
              title: 'Feedback and interview',
              children: [
                DropdownButtonFormField<TrialFeedbackMode>(
                  initialValue: _feedbackMode,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Feedback mode'),
                  items: const [
                    DropdownMenuItem(
                      value: TrialFeedbackMode.disabled,
                      child: Text('Disabled', overflow: TextOverflow.ellipsis),
                    ),
                    DropdownMenuItem(
                      value: TrialFeedbackMode.inApp,
                      child: Text(
                        'In-app questionnaire',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DropdownMenuItem(
                      value: TrialFeedbackMode.externalQuestionnaire,
                      child: Text(
                        'External questionnaire',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DropdownMenuItem(
                      value: TrialFeedbackMode.inAppAndExternal,
                      child: Text(
                        'In-app + external',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _feedbackMode = value);
                    }
                  },
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<ExternalQuestionnaireProvider>(
                  initialValue: _questionnaireProvider,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'External provider',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: ExternalQuestionnaireProvider.none,
                      child: Text('None'),
                    ),
                    DropdownMenuItem(
                      value: ExternalQuestionnaireProvider.sosciSurvey,
                      child: Text('SoSciSurvey'),
                    ),
                    DropdownMenuItem(
                      value: ExternalQuestionnaireProvider.customUrl,
                      child: Text('Custom URL'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _questionnaireProvider = value;
                        if (value ==
                                ExternalQuestionnaireProvider.sosciSurvey &&
                            _questionnaireBaseUrlController.text
                                .trim()
                                .isEmpty) {
                          _questionnaireBaseUrlController.text =
                              CadenceProfileSettings.defaultSosciSurveyBaseUrl;
                        } else if (value ==
                                ExternalQuestionnaireProvider.customUrl &&
                            _questionnaireBaseUrlController.text.trim() ==
                                CadenceProfileSettings
                                    .defaultSosciSurveyBaseUrl) {
                          _questionnaireBaseUrlController.clear();
                        }
                      });
                    }
                  },
                ),
                if (_questionnaireProvider !=
                    ExternalQuestionnaireProvider.none) ...[
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _questionnaireBaseUrlController,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'Questionnaire base URL',
                      helperText: 'No participant data belongs in this field.',
                    ),
                    validator: (value) {
                      if (_questionnaireProvider ==
                          ExternalQuestionnaireProvider.none) {
                        return null;
                      }
                      final uri = Uri.tryParse(value?.trim() ?? '');
                      if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
                        return 'Enter a complete URL.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _questionnaireIdController,
                    decoration: const InputDecoration(
                      labelText: 'Questionnaire ID (optional)',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _questionnaireLanguageController,
                    decoration: const InputDecoration(
                      labelText: 'Language code (optional)',
                    ),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Include pseudonymous participant ID'),
                    value: _includeQuestionnaireParticipantId,
                    onChanged: (value) => setState(
                      () => _includeQuestionnaireParticipantId = value,
                    ),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Include session ID'),
                    value: _includeQuestionnaireSessionId,
                    onChanged: (value) => setState(
                      () => _includeQuestionnaireSessionId = value,
                    ),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Include condition'),
                    value: _includeQuestionnaireCondition,
                    onChanged: (value) => setState(
                      () => _includeQuestionnaireCondition = value,
                    ),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Include session sequence'),
                    value: _includeQuestionnaireSessionSequence,
                    onChanged: (value) => setState(
                      () => _includeQuestionnaireSessionSequence = value,
                    ),
                  ),
                ],
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Enable interview audio'),
                  value: _interviewAudioEnabled,
                  onChanged: (value) =>
                      setState(() => _interviewAudioEnabled = value),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _sectionCard(
              context,
              title: 'Audio manual control',
              children: [
                TextFormField(
                  controller: _manualTempoController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Manual tempo step',
                    suffixText: 'BPM (1-10)',
                  ),
                  validator: CadenceProfileSettings.validateManualTempoStepBpm,
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _sectionCard(
              context,
              title: 'Adaptive controller',
              children: [
                DropdownButtonFormField<AdaptiveControlMethod>(
                  initialValue: _adaptiveMethod,
                  decoration:
                      const InputDecoration(labelText: 'Adaptive method'),
                  items: AdaptiveControlMethod.values.map((m) {
                    final label = switch (m) {
                      AdaptiveControlMethod.conservativeGated =>
                        'Conservative gated',
                      AdaptiveControlMethod.pidExperimental =>
                        'PID (experimental)',
                      AdaptiveControlMethod.dynamicOptimizerExperimental =>
                        'Optimizer (experimental)',
                    };
                    return DropdownMenuItem<AdaptiveControlMethod>(
                      value: m,
                      child: Text(label),
                    );
                  }).toList(growable: false),
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() {
                      _adaptiveMethod = v;
                    });
                  },
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<ControllerHrSourcePriority>(
                  initialValue: _controllerPriority,
                  decoration: const InputDecoration(
                    labelText: 'Controller HR source priority',
                  ),
                  items: ControllerHrSourcePriority.values.map((p) {
                    return DropdownMenuItem<ControllerHrSourcePriority>(
                      value: p,
                      child: Text(p.shortLabel),
                    );
                  }).toList(growable: false),
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() => _controllerPriority = v);
                  },
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _hrSmoothingWindowController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'HR smoothing window (seconds)',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _outsideZoneMarginController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Outside-zone margin (BPM)',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _continuousStepPercentController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Continuous step percent (fraction)',
                    helperText: 'e.g. 0.01 for 1% steps',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _jumpStepPercentController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Jump step percent (fraction)',
                    helperText: 'e.g. 0.06 for 6% jumps',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _settlingGateController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Settling gate (seconds)',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _comfortClampController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Comfort clamp percent (fraction)',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                SwitchListTile.adaptive(
                  title: const Text('Show debug controller decision'),
                  value: _showAdaptiveDebug,
                  onChanged: (v) => setState(() {
                    _showAdaptiveDebug = v;
                  }),
                ),
                SwitchListTile.adaptive(
                  title: const Text('Allow adapt during cooldown'),
                  value: _adaptDuringCooldown,
                  onChanged: (v) => setState(() {
                    _adaptDuringCooldown = v;
                  }),
                ),
                if (_adaptiveMethod != AdaptiveControlMethod.conservativeGated)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      'Experimental strategy scaffolded; conservative controller remains active unless explicitly enabled in test mode.',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: Colors.orange),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
