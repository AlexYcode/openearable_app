import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_platform_widgets/flutter_platform_widgets.dart';
import 'package:just_audio/just_audio.dart' as ja;
import 'package:open_earable_flutter/open_earable_flutter.dart';
import 'package:open_wearable/apps/cadence_control/model/dual_hr_service.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_estimator.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_estimator_config.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_quality.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_reading.dart';
import 'package:open_wearable/apps/cadence_control/model/heart_rate_reading.dart';
import 'package:open_wearable/apps/cadence_control/model/audio_controller.dart';
import 'package:open_wearable/apps/cadence_control/model/audio_playback_service.dart';
import 'package:open_wearable/apps/cadence_control/model/audio_track.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_profile_settings.dart';
import 'package:open_wearable/apps/cadence_control/model/ppg_filter.dart';
import 'package:open_wearable/apps/cadence_control/model/selected_heart_rate_reading.dart';
import 'package:open_wearable/apps/cadence_control/widgets/cadence_settings_page.dart';
import 'package:open_wearable/apps/cadence_control/widgets/rowling_chart.dart';
import 'package:open_wearable/models/wearable_display_group.dart';
import 'package:open_wearable/view_models/sensor_configuration_provider.dart';
import 'package:open_wearable/widgets/devices/devices_page.dart';
import 'package:provider/provider.dart';

class CadenceControlPage extends StatefulWidget {
  final Wearable wearable;
  final Wearable? polarCompanionWearable;
  final Sensor? ppgSensor;
  final Sensor? accelerometerSensor;
  final Sensor? opticalTemperatureSensor;

  const CadenceControlPage({
    super.key,
    required this.wearable,
    this.polarCompanionWearable,
    this.ppgSensor,
    this.accelerometerSensor,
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
  CadenceProfileSettings _settings = const CadenceProfileSettings.defaults();
  AudioController? _audioController;
  StreamSubscription<AudioTrack?>? _audioTrackSubscription;
  StreamSubscription<double>? _audioSpeedSubscription;
  StreamSubscription<int>? _audioEffectiveBpmSubscription;
  StreamSubscription<AudioPlaybackState>? _audioStateSubscription;
  AudioTrack? _currentAudioTrack;
  double _audioPlaybackSpeed = 1.0;
  int _audioEffectiveBpm = 0;
  AudioPlaybackState _audioPlaybackState = AudioPlaybackState.idle;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _initializePipeline();
      unawaited(_initializeAudioPlayback());
    });
  }

  Future<void> _initializeAudioPlayback() async {
    final controller = AudioController();
    _audioController = controller;
    controller.initialize();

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
      setState(() {
        _audioEffectiveBpm = bpm;
      });
    });
    _audioStateSubscription = controller.stateStream.listen((state) {
      if (!mounted) {
        return;
      }
      setState(() {
        _audioPlaybackState = state;
      });
    });

    final initialTrack = AudioTrackCatalog.allTracks.first;
    await controller.selectTrack(initialTrack);

    if (!mounted) {
      return;
    }

    setState(() {
      _currentAudioTrack = controller.currentTrack;
      _audioPlaybackSpeed = controller.playbackSpeed;
      _audioEffectiveBpm = controller.effectiveBpm;
      _audioPlaybackState = controller.state;
    });
  }

  void _initializePipeline() {
    final configProvider =
        Provider.of<SensorConfigurationProvider>(context, listen: false);
    _sensorConfigProvider = configProvider;
    final ppgSensor = widget.ppgSensor;
    final accelerometerSensor = widget.accelerometerSensor;
    final opticalTemperatureSensor = widget.opticalTemperatureSensor;

    // If no PPG sensor, we can only display HR data (no cadence, no PPG signal)
    if (ppgSensor == null) {
      // Polar-only mode: setup dual HR service only
      Stream<HeartRateReading>? polarHrReadingStream;
      DualHrService? dualHrService;
      Stream<SelectedHeartRateReading>? selectedHeartRateStream;

      if (widget.polarCompanionWearable != null) {
        polarHrReadingStream =
            _buildPolarHeartRateStream(widget.polarCompanionWearable!);
        dualHrService = DualHrService(
          openEarableHrStream:
              Stream.empty(), // No OpenEarable HR in Polar-only mode
          polarHrStream: polarHrReadingStream,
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
    }

    _cadenceReadingController = null;
    _cadenceMotionSubscription = null;
    _cadenceReadingStream = null;
    if (accelerometerSensor != null && accelerometerMotionStream != null) {
      final cadenceEstimator = CadenceEstimator(
        config: const CadenceEstimatorConfig(),
        ticksPerSecond:
            pow(10, -accelerometerSensor.timestampExponent).toDouble(),
      );
      final cadenceReadingController =
          StreamController<CadenceReading>.broadcast();
      // ignore: cancel_subscriptions
      final cadenceMotionSubscription = accelerometerMotionStream.listen(
        (sample) {
          final reading = cadenceEstimator.processAccelerometerSample(
            timestamp: sample.timestamp,
            x: sample.x,
            y: sample.y,
            z: sample.z,
          );
          if (reading != null && !cadenceReadingController.isClosed) {
            cadenceReadingController.add(reading);
          }
        },
      );
      _cadenceReadingController = cadenceReadingController;
      _cadenceMotionSubscription = cadenceMotionSubscription;
      _cadenceReadingStream =
          cadenceReadingController.stream.asBroadcastStream();
    }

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

      dualHrService = DualHrService(
        openEarableHrStream: openEarableHrReadingStream,
        polarHrStream: polarHrReadingStream,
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

  @override
  void dispose() {
    final configProvider = _sensorConfigProvider;
    if (configProvider != null) {
      unawaited(configProvider.turnOffAllSensors());
    }
    unawaited(_cadenceMotionSubscription?.cancel());
    unawaited(_cadenceReadingController?.close());
    _dualHrService?.dispose();
    unawaited(_audioTrackSubscription?.cancel());
    unawaited(_audioSpeedSubscription?.cancel());
    unawaited(_audioEffectiveBpmSubscription?.cancel());
    unawaited(_audioStateSubscription?.cancel());
    unawaited(_audioController?.dispose());
    _ppgFilter?.dispose();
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
        builder: (context) => CadenceSettingsPage(initialSettings: _settings),
      ),
    );
    if (nextSettings == null || !mounted) {
      return;
    }
    setState(() {
      _settings = nextSettings;
    });
  }

  Future<void> _playPauseAudio() async {
    final controller = _audioController;
    if (controller == null) {
      return;
    }
    if (_audioPlaybackState == AudioPlaybackState.playing) {
      await controller.pause();
    } else {
      await controller.play();
    }
  }

  Future<void> _nextAudioTrack() async {
    await _audioController?.nextTrack();
  }

  Future<void> _previousAudioTrack() async {
    await _audioController?.previousTrack();
  }

  Future<void> _slowerAudio() async {
    await _audioController?.slowerManual();
  }

  Future<void> _fasterAudio() async {
    await _audioController?.fasterManual();
  }

  String _heartRateZoneLabel(double bpm) {
    final maxHeartRate = _settings.maxHeartRate.toDouble();
    if (maxHeartRate <= 0) {
      return 'Unknown';
    }
    final ratio = bpm / maxHeartRate;
    if (ratio < 0.60) {
      return 'Zone 1';
    }
    if (ratio < 0.70) {
      return 'Zone 2';
    }
    if (ratio < 0.80) {
      return 'Zone 3';
    }
    if (ratio < 0.90) {
      return 'Zone 4';
    }
    return 'Zone 5';
  }

  /*If no HR_max is available, use a default formula: 
    different formulas:
      Haskell & Fox: HRmax = 220 - age
      Tanaka, Monahan, Seals: HRmax = 208 - (0.7 * age)
      Inbar: HRmax = 205.8 - (0.685 * age)
      Neshkov: HRmax = 211 - (0.64 * age)
      Oakland nonlinear: HRmax = 192 - (0.007 * age^2)
   */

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
      for (final sensor in sensors) {
        if (sensor is HeartRateSensor) {
          hrSensor = sensor;
          break;
        }
      }

      if (hrSensor == null) {
        return Stream.empty();
      }

      // Convert HeartRateSensorValue stream to HeartRateReading stream
      return hrSensor.sensorStream.map<HeartRateReading>((sensorValue) {
        final bpm = sensorValue.heartRateBpm.toDouble();
        return _buildHeartRateReading(
          bpm,
          sourceTimestamp: sensorValue.timestamp,
          highQuality: true,
        );
      }).asBroadcastStream();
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

    return PlatformScaffold(
      appBar: PlatformAppBar(
        title: PlatformText('Cadence Control'),
        trailingActions: [
          PlatformIconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: _openSettings,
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

  Widget _buildContent(
    BuildContext context,
    Stream<(int, double)>? displayPpgSignalStream,
    Stream<double?>? heartRateStream,
    Stream<PpgSignalQuality>? signalQualityStream,
    Stream<CadenceReading>? cadenceReadingStream,
    Stream<SelectedHeartRateReading>? selectedHeartRateStream,
  ) {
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
        _CadenceCard(
          cadenceStream: cadenceReadingStream,
          hasAccelerometer: widget.accelerometerSensor != null,
        ),
        const SizedBox(height: 12),
        _JustAudioSandboxCard(
          tracks: AudioTrackCatalog.allTracks,
        ),
        const SizedBox(height: 12),
        _BundledAudioControlCard(
          track: _currentAudioTrack,
          playbackSpeed: _audioPlaybackSpeed,
          effectiveBpm: _audioEffectiveBpm,
          playbackState: _audioPlaybackState,
          onPrevious: _previousAudioTrack,
          onPlayPause: _playPauseAudio,
          onNext: _nextAudioTrack,
          onSlower: _slowerAudio,
          onFaster: _fasterAudio,
        ),
        const SizedBox(height: 12),
        if (signalQualityStream != null)
          StreamBuilder<PpgSignalQuality>(
            stream: signalQualityStream,
            initialData: PpgSignalQuality.unavailable,
            builder: (context, snapshot) {
              final quality = snapshot.data ?? PpgSignalQuality.unavailable;
              return _SignalQualityCard(quality: quality);
            },
          ),
        if (signalQualityStream != null) const SizedBox(height: 12),
        if (heartRateStream != null)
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
        if (selectedHeartRateStream != null)
          _DualHrCard(
            selectedHeartRateStream: selectedHeartRateStream,
            hasPolarCompanion: widget.polarCompanionWearable != null,
          ),
        const SizedBox(height: 12),
        if (heartRateStream != null)
          StreamBuilder<double?>(
            stream: heartRateStream,
            builder: (context, snapshot) {
              final bpm = snapshot.data;
              final zone =
                  bpm != null && bpm.isFinite ? _heartRateZoneLabel(bpm) : '--';
              return _MetricCard(
                title: 'Heart-Rate Zone',
                icon: Icons.flag_rounded,
                value: zone,
                unit: '',
                subtitle: 'Heart-Rate Zone',
              );
            },
          ),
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

/// Temporary foreground-only diagnostic card.
///
/// This deliberately bypasses [AudioController] and [AudioPlaybackService].
/// Remove it after the direct just_audio behavior has been verified and the
/// working behavior has been ported back into the cadence audio backend.
class _JustAudioSandboxCard extends StatefulWidget {
  final List<AudioTrack> tracks;

  const _JustAudioSandboxCard({required this.tracks});

  @override
  State<_JustAudioSandboxCard> createState() => _JustAudioSandboxCardState();
}

class _JustAudioSandboxCardState extends State<_JustAudioSandboxCard> {
  final ja.AudioPlayer _player = ja.AudioPlayer();

  late AudioTrack _selectedTrack;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    assert(widget.tracks.isNotEmpty);
    _selectedTrack = widget.tracks.first;
    unawaited(_initialize());
  }

  Future<void> _initialize() async {
    try {
      await _player.setLoopMode(ja.LoopMode.one);
      await _player.setAsset(_selectedTrack.assetPath);
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
      });
    } on ja.PlayerException catch (error) {
      _reportError('PlayerException: ${error.message}');
    } catch (error) {
      _reportError(error.toString());
    }
  }

  Future<void> _loadTrack(AudioTrack track) async {
    final shouldResume = _player.playing;
    setState(() {
      _selectedTrack = track;
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await _player.setAsset(track.assetPath);
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
      });
      if (shouldResume) {
        unawaited(_startPlayback());
      }
    } on ja.PlayerException catch (error) {
      _reportError('PlayerException: ${error.message}');
    } catch (error) {
      _reportError(error.toString());
    }
  }

  Future<void> _togglePlayback() async {
    if (_player.playing) {
      await _player.pause();
      return;
    }

    if (_player.processingState == ja.ProcessingState.completed) {
      await _player.seek(Duration.zero);
    }

    unawaited(_startPlayback());
  }

  Future<void> _startPlayback() async {
    try {
      await _player.play();
    } catch (error) {
      _reportError(error.toString());
    }
  }

  Future<void> _stopPlayback() async {
    await _player.stop();
    await _player.seek(Duration.zero);
  }

  void _reportError(String message) {
    if (!mounted) {
      return;
    }
    setState(() {
      _errorMessage = message;
      _isLoading = false;
    });
  }

  String _formatDuration(Duration value) {
    final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  void dispose() {
    unawaited(_player.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'just_audio sandbox (temporary)',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'Direct package test. Use only one audio card at a time.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            DropdownButton<AudioTrack>(
              isExpanded: true,
              value: _selectedTrack,
              items: widget.tracks
                  .map(
                    (track) => DropdownMenuItem<AudioTrack>(
                      value: track,
                      child: Text(track.displayName),
                    ),
                  )
                  .toList(growable: false),
              onChanged: _isLoading
                  ? null
                  : (track) {
                      if (track != null) {
                        unawaited(_loadTrack(track));
                      }
                    },
            ),
            Text('Asset: ${_selectedTrack.assetPath}'),
            Text('Base BPM: ${_selectedTrack.baseBpm}'),
            const SizedBox(height: 8),
            StreamBuilder<ja.PlayerState>(
              stream: _player.playerStateStream,
              initialData: _player.playerState,
              builder: (context, snapshot) {
                final state = snapshot.data ?? _player.playerState;
                final isPlaying = state.playing;
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: _isLoading ? null : _togglePlayback,
                      icon: Icon(
                        isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                      ),
                      label: Text(isPlaying ? 'Pause' : 'Play'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _isLoading ? null : _stopPlayback,
                      icon: const Icon(Icons.stop_rounded),
                      label: const Text('Stop'),
                    ),
                    Text(
                      'State: ${state.processingState.name}; '
                      'playing: ${state.playing}',
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            StreamBuilder<double>(
              stream: _player.speedStream,
              initialData: _player.speed,
              builder: (context, snapshot) {
                final speed = snapshot.data ?? 1.0;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Speed: ${speed.toStringAsFixed(2)}x'),
                    Slider(
                      min: 0.8,
                      max: 1.2,
                      divisions: 8,
                      value: speed.clamp(0.8, 1.2),
                      onChanged: _isLoading
                          ? null
                          : (value) {
                              unawaited(_player.setSpeed(value));
                            },
                    ),
                  ],
                );
              },
            ),
            StreamBuilder<Duration>(
              stream: _player.positionStream,
              initialData: _player.position,
              builder: (context, positionSnapshot) {
                return StreamBuilder<Duration?>(
                  stream: _player.durationStream,
                  initialData: _player.duration,
                  builder: (context, durationSnapshot) {
                    final position = positionSnapshot.data ?? Duration.zero;
                    final duration = durationSnapshot.data ?? Duration.zero;
                    return Text(
                      'Position: ${_formatDuration(position)} / '
                      '${_formatDuration(duration)}',
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 4),
            const Text('Loop mode: one'),
            if (_errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BundledAudioControlCard extends StatelessWidget {
  final AudioTrack? track;
  final double playbackSpeed;
  final int effectiveBpm;
  final AudioPlaybackState playbackState;
  final VoidCallback onPrevious;
  final VoidCallback onPlayPause;
  final VoidCallback onNext;
  final VoidCallback onSlower;
  final VoidCallback onFaster;

  const _BundledAudioControlCard({
    required this.track,
    required this.playbackSpeed,
    required this.effectiveBpm,
    required this.playbackState,
    required this.onPrevious,
    required this.onPlayPause,
    required this.onNext,
    required this.onSlower,
    required this.onFaster,
  });

  @override
  Widget build(BuildContext context) {
    final trackLabel = track?.displayName ?? 'No bundled track loaded';
    final baseBpmLabel = track?.baseBpm.toString() ?? '--';
    final speedLabel = playbackSpeed.toStringAsFixed(2);
    final effectiveLabel = effectiveBpm > 0 ? effectiveBpm.toString() : '--';
    final playPauseLabel =
        playbackState == AudioPlaybackState.playing ? 'Pause' : 'Play';
    final playPauseIcon = playbackState == AudioPlaybackState.playing
        ? Icons.pause_rounded
        : Icons.play_arrow_rounded;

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
              spacing: 12,
              runSpacing: 6,
              children: [
                _AudioStatChip(label: 'Base BPM', value: baseBpmLabel),
                _AudioStatChip(label: 'Speed', value: '$speedLabel x'),
                _AudioStatChip(label: 'Effective BPM', value: effectiveLabel),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: onPrevious,
                  icon: const Icon(Icons.skip_previous_rounded),
                  label: const Text('Previous'),
                ),
                FilledButton.icon(
                  onPressed: onPlayPause,
                  icon: Icon(playPauseIcon),
                  label: Text(playPauseLabel),
                ),
                OutlinedButton.icon(
                  onPressed: onNext,
                  icon: const Icon(Icons.skip_next_rounded),
                  label: const Text('Next'),
                ),
                OutlinedButton.icon(
                  onPressed: onSlower,
                  icon: const Icon(Icons.remove_rounded),
                  label: const Text('Slower'),
                ),
                OutlinedButton.icon(
                  onPressed: onFaster,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Faster'),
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
                  'Dual HR (testing)',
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
