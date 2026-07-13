import 'dart:async';

import 'package:audio_service/audio_service.dart';

import 'audio_controller.dart';
import 'audio_playback_service.dart';
import 'audio_track.dart';
import 'cadence_media_control_policy.dart';

late final CadenceMediaHandler cadenceMediaHandler;

Future<void> initializeCadenceMediaHandler() async {
  cadenceMediaHandler = await AudioService.init(
    builder: CadenceMediaHandler.new,
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'edu.kit.teco.open_wearable.audio',
      androidNotificationChannelName: 'Cadence audio',
      androidNotificationChannelDescription:
          'Cadence Control playback and remote controls',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
    ),
  );
}

class CadenceMediaHandler extends BaseAudioHandler {
  AudioController? _controller;
  bool _isSessionRecording = false;
  AudioTrack? _currentTrack;
  AudioPlaybackState _audioState = AudioPlaybackState.idle;
  double _speed = 1.0;
  Duration _position = Duration.zero;
  Duration? _duration;

  StreamSubscription<AudioTrack?>? _trackSubscription;
  StreamSubscription<AudioPlaybackState>? _stateSubscription;
  StreamSubscription<double>? _speedSubscription;
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<Duration>? _durationSubscription;

  bool get isAttached => _controller != null;
  bool get isSessionRecording => _isSessionRecording;

  void attach(AudioController controller) {
    if (identical(_controller, controller)) {
      _publishState();
      return;
    }

    detach();
    _controller = controller;
    _currentTrack = controller.currentTrack;
    _audioState = controller.state;
    _speed = controller.playbackSpeed;
    _position = controller.position;
    _duration =
        controller.duration == Duration.zero ? null : controller.duration;

    _trackSubscription = controller.currentTrackStream.listen((track) {
      _currentTrack = track;
      _publishMediaItem();
      _publishState();
    });
    _stateSubscription = controller.stateStream.listen((state) {
      _audioState = state;
      _publishState();
    });
    _speedSubscription = controller.playbackSpeedStream.listen((speed) {
      _speed = speed;
      _publishState();
    });

    final backend = controller.playbackBackend;
    _positionSubscription = backend.positionStream.listen((position) {
      _position = position;
      _publishState();
    });
    _durationSubscription = backend.durationStream.listen((duration) {
      _duration = duration == Duration.zero ? null : duration;
      _publishMediaItem();
      _publishState();
    });

    _publishMediaItem();
    _publishState();
  }

  void detach() {
    unawaited(_trackSubscription?.cancel());
    unawaited(_stateSubscription?.cancel());
    unawaited(_speedSubscription?.cancel());
    unawaited(_positionSubscription?.cancel());
    unawaited(_durationSubscription?.cancel());
    _trackSubscription = null;
    _stateSubscription = null;
    _speedSubscription = null;
    _positionSubscription = null;
    _durationSubscription = null;
    _controller = null;
    _currentTrack = null;
    _audioState = AudioPlaybackState.idle;
    _position = Duration.zero;
    _duration = null;
    mediaItem.add(null);
    _publishState();
  }

  void setSessionRecording(bool isRecording) {
    if (_isSessionRecording == isRecording) {
      return;
    }
    _isSessionRecording = isRecording;
    _publishState();
  }

  @override
  Future<void> play() async {
    if (_isSessionRecording) {
      return;
    }
    await _controller?.play();
  }

  @override
  Future<void> pause() async {
    if (_isSessionRecording) {
      return;
    }
    await _controller?.pause();
  }

  @override
  Future<void> stop() async {
    if (_isSessionRecording) {
      return;
    }
    await _controller?.stop();
  }

  @override
  Future<void> skipToNext() async {
    await _controller?.nextTrack();
  }

  @override
  Future<void> skipToPrevious() async {
    await _controller?.previousTrack();
  }

  @override
  Future<void> fastForward() async {
    if (_isSessionRecording) {
      return;
    }
    await _controller?.fasterManual();
  }

  @override
  Future<void> rewind() async {
    if (_isSessionRecording) {
      return;
    }
    await _controller?.slowerManual();
  }

  @override
  Future<dynamic> customAction(
    String name, [
    Map<String, dynamic>? extras,
  ]) async {
    if (name == CadenceMediaControlPolicy.fasterAction) {
      await fastForward();
      return null;
    }
    if (name == CadenceMediaControlPolicy.slowerAction) {
      await rewind();
      return null;
    }
    return super.customAction(name, extras);
  }

  AudioProcessingState _processingState() {
    return switch (_audioState) {
      AudioPlaybackState.idle => AudioProcessingState.idle,
      AudioPlaybackState.loading => AudioProcessingState.loading,
      AudioPlaybackState.ready => AudioProcessingState.ready,
      AudioPlaybackState.playing => AudioProcessingState.ready,
      AudioPlaybackState.paused => AudioProcessingState.ready,
      AudioPlaybackState.completed => AudioProcessingState.completed,
      AudioPlaybackState.error => AudioProcessingState.error,
    };
  }

  void _publishMediaItem() {
    final track = _currentTrack;
    if (track == null) {
      mediaItem.add(null);
      return;
    }
    mediaItem.add(
      CadenceMediaMetadata.mediaItemForTrack(
        track,
        duration: _duration,
      ),
    );
  }

  void _publishState() {
    final controls = CadenceMediaControlPolicy.controls(
      isSessionRecording: _isSessionRecording,
      playbackState: _audioState,
    );
    playbackState.add(
      PlaybackState(
        controls: controls,
        systemActions: CadenceMediaControlPolicy.systemActions(
          isSessionRecording: _isSessionRecording,
        ),
        androidCompactActionIndices:
            CadenceMediaControlPolicy.compactActionIndices(
          isSessionRecording: _isSessionRecording,
        ),
        processingState: _processingState(),
        playing: _audioState == AudioPlaybackState.playing,
        updatePosition: _position,
        speed: _speed,
      ),
    );
  }
}
