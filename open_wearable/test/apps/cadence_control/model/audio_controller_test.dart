import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/audio_controller.dart';
import 'package:open_wearable/apps/cadence_control/model/audio_playback_service.dart';
import 'package:open_wearable/apps/cadence_control/model/audio_track.dart';

class FakeAudioPlaybackService implements AudioPlaybackBackend {
  final _stateController = StreamController<AudioPlaybackState>.broadcast();
  final _positionController = StreamController<Duration>.broadcast();
  final _durationController = StreamController<Duration>.broadcast();
  final _playbackSpeedController = StreamController<double>.broadcast();

  AudioPlaybackState _state = AudioPlaybackState.idle;
  AudioTrack? _currentTrack;
  double _playbackSpeed = 1.0;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  int loadTrackCalls = 0;
  int playCalls = 0;
  int pauseCalls = 0;
  int stopCalls = 0;

  @override
  Stream<AudioPlaybackState> get stateStream => _stateController.stream;

  @override
  Stream<Duration> get positionStream => _positionController.stream;

  @override
  Stream<Duration> get durationStream => _durationController.stream;

  @override
  Stream<double> get playbackSpeedStream => _playbackSpeedController.stream;

  @override
  AudioPlaybackState get state => _state;

  @override
  AudioTrack? get currentTrack => _currentTrack;

  @override
  Duration get position => _position;

  @override
  Duration get duration => _duration;

  @override
  double get playbackSpeed => _playbackSpeed;

  @override
  void initialize() {}

  @override
  Future<bool> loadTrack(AudioTrack track) async {
    loadTrackCalls++;
    _currentTrack = track;
    _state = AudioPlaybackState.loading;
    _stateController.add(_state);
    _duration = const Duration(minutes: 2);
    _durationController.add(_duration);
    _state = AudioPlaybackState.ready;
    _stateController.add(_state);
    return true;
  }

  @override
  Future<void> play() async {
    playCalls++;
    if (_currentTrack == null) {
      return;
    }
    _state = AudioPlaybackState.playing;
    _stateController.add(_state);
  }

  @override
  Future<void> pause() async {
    pauseCalls++;
    if (_currentTrack == null) {
      return;
    }
    _state = AudioPlaybackState.paused;
    _stateController.add(_state);
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    _currentTrack = null;
    _state = AudioPlaybackState.idle;
    _stateController.add(_state);
  }

  @override
  Future<void> setPlaybackSpeed(double speed) async {
    _playbackSpeed = speed;
    _playbackSpeedController.add(speed);
  }

  @override
  Future<void> seek(Duration position) async {
    _position = position;
    _positionController.add(position);
  }

  @override
  Future<void> dispose() async {
    await _stateController.close();
    await _positionController.close();
    await _durationController.close();
    await _playbackSpeedController.close();
  }
}

void main() {
  group('AudioControllerConfig', () {
    test('creates with default values', () {
      final config = AudioControllerConfig();
      expect(config.minPlaybackSpeed, 0.5);
      expect(config.maxPlaybackSpeed, 2.0);
      expect(config.speedAdjustmentStep, 0.1);
      expect(config.crossfadeDuration, const Duration(seconds: 3));
    });
  });

  group('AudioController', () {
    test('selectTrack loads the chosen track at default speed', () async {
      final backend = FakeAudioPlaybackService();
      final controller = AudioController(playbackService: backend);

      const track = AudioTrack(
        id: 'test',
        assetPath: 'lib/apps/cadence_control/assets/audiofiles/test.mp3',
        baseBpm: 120,
        displayName: 'Test',
        licenseNote: '',
      );

      await controller.selectTrack(track);

      expect(controller.currentTrack?.id, 'test');
      expect(controller.currentTrack?.baseBpm, 120);
      expect(controller.playbackSpeed, 1.0);
      expect(controller.effectiveBpm, 120);
      expect(backend.loadTrackCalls, 1);
      expect(backend.playCalls, 0);

      await controller.dispose();
    });

    test('selectTrackForTargetBpm chooses a track and required speed',
        () async {
      final backend = FakeAudioPlaybackService();
      final controller = AudioController(playbackService: backend);

      final success = await controller.selectTrackForTargetBpm(150);

      expect(success, true);
      expect(controller.currentTrack, isNotNull);
      expect(controller.currentTrack!.baseBpm, 160);
      expect(
          controller.playbackSpeed, moreOrLessEquals(0.9375, epsilon: 0.0001),);
      expect(controller.effectiveBpm, 150);

      await controller.dispose();
    });

    test('selectTrackForTargetBpm returns false for unreachable BPM', () async {
      final controller =
          AudioController(playbackService: FakeAudioPlaybackService());

      final success = await controller.selectTrackForTargetBpm(30);

      expect(success, false);
      expect(controller.currentTrack, isNull);

      await controller.dispose();
    });

    test('nextTrack stays inside the current BPM bucket and preserves speed',
        () async {
      final backend = FakeAudioPlaybackService();
      final controller = AudioController(playbackService: backend);
      final groupTracks = AudioTrackCatalog.tracksByBpm(120);

      await controller.selectTrack(groupTracks.first);
      await controller.setPlaybackSpeed(1.3);
      await controller.play();
      await controller.nextTrack();

      expect(controller.currentTrack?.baseBpm, 120);
      expect(controller.playbackSpeed, 1.3);
      expect(controller.effectiveBpm, 156);
      expect(backend.playCalls, 2);

      await controller.dispose();
    });

    test(
        'previousTrack stays inside the current BPM bucket and resumes playback',
        () async {
      final backend = FakeAudioPlaybackService();
      final controller = AudioController(playbackService: backend);
      final groupTracks = AudioTrackCatalog.tracksByBpm(140);

      await controller.selectTrack(groupTracks.first);
      await controller.play();
      await controller.nextTrack();
      await controller.previousTrack();

      expect(controller.currentTrack?.baseBpm, 140);
      expect(controller.currentTrack?.id, groupTracks.first.id);
      expect(backend.playCalls, 3);

      await controller.dispose();
    });

    test(
        'fasterManual and slowerManual update playback speed and effective BPM',
        () async {
      final controller = AudioController(
        playbackService: FakeAudioPlaybackService(),
        config: const AudioControllerConfig(speedAdjustmentStep: 0.2),
      );
      await controller.selectTrack(AudioTrackCatalog.tracksByBpm(160).first);

      await controller.fasterManual();
      expect(controller.playbackSpeed, 1.2);
      expect(controller.effectiveBpm, 192);

      await controller.slowerManual();
      expect(controller.playbackSpeed, 1.0);
      expect(controller.effectiveBpm, 160);

      await controller.dispose();
    });

    test('setPlaybackSpeed clamps to the configured range', () async {
      final controller = AudioController(
        playbackService: FakeAudioPlaybackService(),
        config: const AudioControllerConfig(
          minPlaybackSpeed: 0.5,
          maxPlaybackSpeed: 2.0,
        ),
      );
      await controller.selectTrack(AudioTrackCatalog.tracksByBpm(200).first);

      await controller.setPlaybackSpeed(0.2);
      expect(controller.playbackSpeed, 0.5);
      expect(controller.effectiveBpm, 100);

      await controller.setPlaybackSpeed(2.5);
      expect(controller.playbackSpeed, 2.0);
      expect(controller.effectiveBpm, 400);

      await controller.dispose();
    });

    test('play and pause forward to the backend', () async {
      final backend = FakeAudioPlaybackService();
      final controller = AudioController(playbackService: backend);
      await controller.selectTrack(AudioTrackCatalog.allTracks.first);

      await controller.play();
      await controller.pause();

      expect(backend.playCalls, 1);
      expect(backend.pauseCalls, 1);
      expect(controller.state, AudioPlaybackState.paused);

      await controller.dispose();
    });
  });
}
