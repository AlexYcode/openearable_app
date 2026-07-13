import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/audio_controller.dart';
import 'package:open_wearable/apps/cadence_control/model/audio_playback_service.dart';
import 'package:open_wearable/apps/cadence_control/model/audio_track.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_media_control_policy.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_media_handler.dart';
import 'package:open_wearable/apps/cadence_control/model/earable_button_control_policy.dart';

class _FakeAudioPlaybackBackend implements AudioPlaybackBackend {
  final _stateController = StreamController<AudioPlaybackState>.broadcast();
  final _positionController = StreamController<Duration>.broadcast();
  final _durationController = StreamController<Duration>.broadcast();
  final _speedController = StreamController<double>.broadcast();

  AudioPlaybackState _state = AudioPlaybackState.idle;
  AudioTrack? _currentTrack;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  double _speed = 1.0;
  double volume = 1.0;

  int playCalls = 0;
  int pauseCalls = 0;
  int stopCalls = 0;
  int loadTrackCalls = 0;
  int setSpeedCalls = 0;

  @override
  Stream<AudioPlaybackState> get stateStream => _stateController.stream;

  @override
  Stream<Duration> get positionStream => _positionController.stream;

  @override
  Stream<Duration> get durationStream => _durationController.stream;

  @override
  Stream<double> get playbackSpeedStream => _speedController.stream;

  @override
  AudioPlaybackState get state => _state;

  @override
  AudioTrack? get currentTrack => _currentTrack;

  @override
  Duration get position => _position;

  @override
  Duration get duration => _duration;

  @override
  double get playbackSpeed => _speed;

  @override
  void initialize() {}

  @override
  Future<bool> loadTrack(AudioTrack track) async {
    loadTrackCalls++;
    _currentTrack = track;
    _duration = const Duration(minutes: 2);
    _durationController.add(_duration);
    _state = AudioPlaybackState.ready;
    _stateController.add(_state);
    return true;
  }

  @override
  Future<void> play() async {
    playCalls++;
    _state = AudioPlaybackState.playing;
    _stateController.add(_state);
  }

  @override
  Future<void> pause() async {
    pauseCalls++;
    _state = AudioPlaybackState.paused;
    _stateController.add(_state);
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    _state = AudioPlaybackState.ready;
    _position = Duration.zero;
    _stateController.add(_state);
    _positionController.add(_position);
  }

  @override
  Future<void> setPlaybackSpeed(double speed) async {
    setSpeedCalls++;
    _speed = speed;
    _speedController.add(speed);
  }

  @override
  Future<void> setVolume(double volume) async {
    this.volume = volume;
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
    await _speedController.close();
  }
}

void main() {
  group('CadenceMediaControlPolicy', () {
    test('recording mode exposes previous and next only', () {
      final controls = CadenceMediaControlPolicy.controls(
        isSessionRecording: true,
        playbackState: AudioPlaybackState.playing,
      );

      expect(
        controls.map((control) => control.action),
        <MediaAction>[MediaAction.skipToPrevious, MediaAction.skipToNext],
      );
    });

    test('non-recording mode exposes previous slower play faster next', () {
      final controls = CadenceMediaControlPolicy.controls(
        isSessionRecording: false,
        playbackState: AudioPlaybackState.paused,
      );

      expect(
        controls.map((control) => control.action),
        <MediaAction>[
          MediaAction.skipToPrevious,
          MediaAction.rewind,
          MediaAction.play,
          MediaAction.fastForward,
          MediaAction.skipToNext,
        ],
      );
    });

    test('playing state swaps play for pause', () {
      final controls = CadenceMediaControlPolicy.controls(
        isSessionRecording: false,
        playbackState: AudioPlaybackState.playing,
      );

      expect(controls[2].action, MediaAction.pause);
    });
  });

  group('CadenceMediaMetadata', () {
    test('maps track display name and parsed artist', () {
      const track = AudioTrack(
        id: 'track-1',
        assetPath: 'asset.mp3',
        baseBpm: 120,
        displayName: 'Track One',
        licenseNote: 'Artist Name - freesound.org #1',
      );

      final item = CadenceMediaMetadata.mediaItemForTrack(track);

      expect(item.id, 'track-1');
      expect(item.title, 'Track One');
      expect(item.artist, 'Artist Name');
    });

    test('falls back to OpenEarable artist when no license note exists', () {
      const track = AudioTrack(
        id: 'track-2',
        assetPath: 'asset.mp3',
        baseBpm: 120,
        displayName: 'Track Two',
      );

      expect(CadenceMediaMetadata.artistForTrack(track), 'OpenEarable');
    });
  });

  group('CadenceMediaHandler', () {
    test('remote callbacks forward to the attached audio controller', () async {
      final backend = _FakeAudioPlaybackBackend();
      final controller = AudioController(
        playbackService: backend,
        initialManualTempoStepBpm: 3,
      );
      final handler = CadenceMediaHandler();
      final tracks = AudioTrackCatalog.tracksByBpm(120);

      await controller.selectTrack(tracks.first);
      handler.attach(controller);

      await handler.skipToNext();
      expect(controller.currentTrack?.id, tracks[1].id);

      await handler.skipToPrevious();
      expect(controller.currentTrack?.id, tracks.first.id);

      await handler.fastForward();
      expect(controller.effectiveBpm, 123);

      await handler.rewind();
      expect(controller.effectiveBpm, 120);

      await handler.play();
      await handler.pause();
      expect(backend.playCalls, greaterThan(0));
      expect(backend.pauseCalls, greaterThan(0));

      handler.detach();
      await controller.dispose();
    });

    test('recording mode ignores play pause and tempo callbacks', () async {
      final backend = _FakeAudioPlaybackBackend();
      final controller = AudioController(playbackService: backend);
      final handler = CadenceMediaHandler();

      await controller.selectTrack(AudioTrackCatalog.tracksByBpm(120).first);
      handler.attach(controller);
      handler.setSessionRecording(true);

      await handler.play();
      await handler.pause();
      await handler.fastForward();
      await handler.rewind();

      expect(backend.playCalls, 0);
      expect(backend.pauseCalls, 0);
      expect(controller.effectiveBpm, 120);

      handler.detach();
      await controller.dispose();
    });
  });

  group('EarableButtonControlPolicy', () {
    test('outside recording defers button clicks to the media session', () {
      expect(
        EarableButtonControlPolicy.commandForClick(
          click: EarableButtonClick.single,
          isSessionRecording: false,
        ),
        EarableButtonAudioCommand.deferToMediaSession,
      );
      expect(
        EarableButtonControlPolicy.commandForClick(
          click: EarableButtonClick.doubleClick,
          isSessionRecording: false,
        ),
        EarableButtonAudioCommand.deferToMediaSession,
      );
    });

    test('during recording single skips next and double skips previous', () {
      expect(
        EarableButtonControlPolicy.commandForClick(
          click: EarableButtonClick.single,
          isSessionRecording: true,
        ),
        EarableButtonAudioCommand.nextTrack,
      );
      expect(
        EarableButtonControlPolicy.commandForClick(
          click: EarableButtonClick.doubleClick,
          isSessionRecording: true,
        ),
        EarableButtonAudioCommand.previousTrack,
      );
    });
  });

  group('EarableButtonEdgeFilter', () {
    test('ignores the initial idle released snapshot', () {
      final filter = EarableButtonEdgeFilter();

      expect(filter.registerReleased(), isFalse);
    });

    test('accepts one release after each press', () {
      final filter = EarableButtonEdgeFilter();

      filter.registerPressed();

      expect(filter.registerReleased(), isTrue);
      expect(filter.registerReleased(), isFalse);
    });

    test('accepts both releases in a double press', () {
      final filter = EarableButtonEdgeFilter();

      filter.registerPressed();
      expect(filter.registerReleased(), isTrue);
      filter.registerPressed();
      expect(filter.registerReleased(), isTrue);
    });
  });
}
