import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:metronome/metronome.dart' as metronome_package;

import 'cadence_audio_settings.dart';

const String metronomePackageVersion = '2.0.8';

class MetronomeTickEvent {
  final int tick;
  final bool isAccent;
  final DateTime timestampUtc;

  MetronomeTickEvent({
    required this.tick,
    required this.isAccent,
    DateTime? timestampUtc,
  }) : timestampUtc = (timestampUtc ?? DateTime.now()).toUtc();
}

class MetronomeControllerConfig {
  final int bpm;
  final int volumePercent;
  final int timeSignature;
  final MetronomeSoundAsset mainAsset;
  final MetronomeSoundAsset accentAsset;
  final bool tickLoggingEnabled;

  const MetronomeControllerConfig({
    required this.bpm,
    required this.volumePercent,
    required this.timeSignature,
    required this.mainAsset,
    required this.accentAsset,
    this.tickLoggingEnabled = true,
  });
}

abstract class MetronomeBackend {
  Stream<int> get tickStream;
  bool get isInitialized;
  Future<void> init({
    required String mainPath,
    required String accentedPath,
    required int bpm,
    required int volume,
    required bool enableTickCallback,
    required int timeSignature,
    required int sampleRate,
  });
  Future<void> play();
  Future<void> pause();
  Future<void> stop();
  Future<void> setBPM(int bpm);
  Future<void> setVolume(int volume);
  Future<void> setTimeSignature(int timeSignature);
  Future<void> setAudioFile({
    required String mainPath,
    required String accentedPath,
  });
  Future<void> destroy();
}

class PackageMetronomeBackend implements MetronomeBackend {
  final metronome_package.Metronome _metronome;

  PackageMetronomeBackend({metronome_package.Metronome? metronome})
      : _metronome = metronome ?? metronome_package.Metronome();

  @override
  Stream<int> get tickStream => _metronome.tickStream;

  @override
  bool get isInitialized => _metronome.isInitialized;

  @override
  Future<void> init({
    required String mainPath,
    required String accentedPath,
    required int bpm,
    required int volume,
    required bool enableTickCallback,
    required int timeSignature,
    required int sampleRate,
  }) async {
    await _metronome.init(
      mainPath,
      accentedPath: accentedPath,
      bpm: bpm,
      volume: volume,
      enableTickCallback: enableTickCallback,
      timeSignature: timeSignature,
      sampleRate: sampleRate,
    );
  }

  @override
  Future<void> play() async {
    await _metronome.play();
  }

  @override
  Future<void> pause() async {
    await _metronome.pause();
  }

  @override
  Future<void> stop() async {
    await _metronome.stop();
  }

  @override
  Future<void> setBPM(int bpm) async {
    await _metronome.setBPM(bpm);
  }

  @override
  Future<void> setVolume(int volume) async {
    await _metronome.setVolume(volume);
  }

  @override
  Future<void> setTimeSignature(int timeSignature) async {
    await _metronome.setTimeSignature(timeSignature);
  }

  @override
  Future<void> setAudioFile({
    required String mainPath,
    required String accentedPath,
  }) async {
    await _metronome.setAudioFile(
      mainPath: mainPath,
      accentedPath: accentedPath,
    );
  }

  @override
  Future<void> destroy() async {
    await _metronome.destroy();
  }
}

class MetronomeController {
  final MetronomeBackend _backend;
  final _tickController = StreamController<MetronomeTickEvent>.broadcast();
  final _isPlayingController = StreamController<bool>.broadcast();

  StreamSubscription<int>? _tickSubscription;
  bool _initialized = false;
  bool _playing = false;
  bool _disposed = false;
  int _bpm;
  int _volumePercent;
  int _timeSignature;
  MetronomeSoundAsset _mainAsset;
  MetronomeSoundAsset _accentAsset;
  bool _tickLoggingEnabled;

  MetronomeController({
    required MetronomeControllerConfig config,
    MetronomeBackend? backend,
  })  : _backend = backend ?? PackageMetronomeBackend(),
        _bpm = _normalizeBpm(config.bpm),
        _volumePercent = _normalizePercent(config.volumePercent),
        _timeSignature = _normalizeTimeSignature(config.timeSignature),
        _mainAsset = config.mainAsset,
        _accentAsset = config.accentAsset,
        _tickLoggingEnabled = config.tickLoggingEnabled;

  Stream<MetronomeTickEvent> get tickStream => _tickController.stream;
  Stream<bool> get isPlayingStream => _isPlayingController.stream;
  bool get isPlaying => _playing;
  bool get isInitialized => _initialized;
  int get bpm => _bpm;
  int get volumePercent => _volumePercent;
  int get timeSignature => _timeSignature;
  MetronomeSoundAsset get mainAsset => _mainAsset;
  MetronomeSoundAsset get accentAsset => _accentAsset;
  bool get tickLoggingEnabled => _tickLoggingEnabled;

  Future<void> initialize() async {
    if (_initialized || _disposed) {
      return;
    }
    try {
      await _backend.init(
        mainPath: _mainAsset.assetPath,
        accentedPath: _accentAsset.assetPath,
        bpm: _bpm,
        volume: _volumePercent,
        enableTickCallback: true,
        timeSignature: _timeSignature,
        sampleRate: 44100,
      );
      _tickSubscription = _backend.tickStream.listen(_handleTick);
      _initialized = true;
    } catch (error) {
      debugPrint('MetronomeController.initialize error: $error');
      rethrow;
    }
  }

  Future<void> play() async {
    if (_disposed) return;
    await initialize();
    await _backend.play();
    _playing = true;
    _addIsPlaying(true);
  }

  Future<void> pause() async {
    if (_disposed || !_initialized) return;
    await _backend.pause();
    _playing = false;
    _addIsPlaying(false);
  }

  Future<void> stop() async {
    if (_disposed || !_initialized) return;
    await _backend.stop();
    _playing = false;
    _addIsPlaying(false);
  }

  Future<void> updateBpm(int bpm) async {
    final next = _normalizeBpm(bpm);
    if (_bpm == next) return;
    _bpm = next;
    if (_initialized) {
      await _backend.setBPM(next);
    }
  }

  Future<void> updateVolumePercent(int volumePercent) async {
    final next = _normalizePercent(volumePercent);
    if (_volumePercent == next) return;
    _volumePercent = next;
    if (_initialized) {
      await _backend.setVolume(next);
    }
  }

  Future<void> updateTimeSignature(int timeSignature) async {
    final next = _normalizeTimeSignature(timeSignature);
    if (_timeSignature == next) return;
    _timeSignature = next;
    if (_initialized) {
      await _backend.setTimeSignature(next);
    }
  }

  Future<void> updateSoundAssets({
    required MetronomeSoundAsset mainAsset,
    required MetronomeSoundAsset accentAsset,
  }) async {
    final mainChanged = _mainAsset.id != mainAsset.id;
    final accentChanged = _accentAsset.id != accentAsset.id;
    if (!mainChanged && !accentChanged) return;
    _mainAsset = mainAsset;
    _accentAsset = accentAsset;
    if (_initialized) {
      await _backend.setAudioFile(
        mainPath: mainAsset.assetPath,
        accentedPath: accentAsset.assetPath,
      );
    }
  }

  void updateTickLoggingEnabled(bool enabled) {
    _tickLoggingEnabled = enabled;
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _tickSubscription?.cancel();
    _tickSubscription = null;
    await _tickController.close();
    await _isPlayingController.close();
    if (_initialized) {
      await _backend.destroy();
    }
    _playing = false;
  }

  void _addIsPlaying(bool value) {
    if (!_isPlayingController.isClosed) {
      _isPlayingController.add(value);
    }
  }

  void _handleTick(int tick) {
    if (!_tickLoggingEnabled || _tickController.isClosed) {
      return;
    }
    final normalizedTick = tick <= 0 ? 1 : tick;
    final isAccent =
        _timeSignature >= 2 && ((normalizedTick - 1) % _timeSignature == 0);
    _tickController.add(
      MetronomeTickEvent(
        tick: tick,
        isAccent: isAccent,
      ),
    );
  }

  static int _normalizeBpm(int bpm) => bpm.clamp(1, 999).toInt();
  static int _normalizePercent(int volume) => volume.clamp(0, 100).toInt();
  static int _normalizeTimeSignature(int value) => value.clamp(1, 16).toInt();
}
