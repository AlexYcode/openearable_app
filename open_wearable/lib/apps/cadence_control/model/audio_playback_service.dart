import 'dart:async';
import 'package:just_audio/just_audio.dart';
import 'audio_track.dart';

/// Represents the state of audio playback.
enum AudioPlaybackState {
  idle,
  loading,
  ready,
  playing,
  paused,
  completed,
  error,
}

/// Contract for cadence audio playback backends.
abstract class AudioPlaybackBackend {
  Stream<AudioPlaybackState> get stateStream;
  Stream<Duration> get positionStream;
  Stream<Duration> get durationStream;
  Stream<double> get playbackSpeedStream;

  AudioPlaybackState get state;
  AudioTrack? get currentTrack;
  Duration get position;
  Duration get duration;
  double get playbackSpeed;

  void initialize();
  Future<bool> loadTrack(AudioTrack track);
  Future<void> play();
  Future<void> pause();
  Future<void> stop();
  Future<void> setPlaybackSpeed(double speed);
  Future<void> seek(Duration position);
  Future<void> dispose();
}

/// Stream-based audio playback service for cadence control.
///
/// Manages a single `just_audio` AudioPlayer instance with support for:
/// - Loading and playing bundled audio assets
/// - Adjusting playback speed (effective BPM control)
/// - Tracking position, duration, and player state
/// - Crossfade-ready interface (can use multiple instances)
///
/// This service intentionally keeps playback speed and position concerns
/// separate so dual-instance crossfading can manage them independently.
class AudioPlaybackService implements AudioPlaybackBackend {
  AudioPlayer? _player;
  final _stateController = StreamController<AudioPlaybackState>.broadcast();
  final _positionController = StreamController<Duration>.broadcast();
  final _durationController = StreamController<Duration>.broadcast();
  final _playbackSpeedController = StreamController<double>.broadcast();

  AudioTrack? _currentTrack;
  AudioPlaybackState _state = AudioPlaybackState.idle;
  double _playbackSpeed = 1.0;

  AudioPlaybackService({AudioPlayer? player}) : _player = player;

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
  Duration get position => _player?.position ?? Duration.zero;

  @override
  Duration get duration => _player?.duration ?? Duration.zero;

  @override
  double get playbackSpeed => _playbackSpeed;

  /// Must be called after Flutter bindings are initialized (UI entrypoint).
  @override
  void initialize() {
    _player ??= AudioPlayer();

    // Loop single track by default for cadence playback.
    _player!.setLoopMode(LoopMode.one);

    _player!.playerStateStream.listen((playerState) {
      final newState = _mapPlayerState(playerState);
      if (newState != _state) {
        _state = newState;
        _addState(_state);
      }
    });

    _player!.positionStream.listen(_addPosition);

    _player!.durationStream.listen((d) {
      if (d != null) _addDuration(d);
    });

    _player!.speedStream.listen((s) {
      if (s != _playbackSpeed) {
        _playbackSpeed = s;
        _addPlaybackSpeed(s);
      }
    });
  }

  @override
  Future<bool> loadTrack(AudioTrack track) async {
    try {
      _currentTrack = track;
      _state = AudioPlaybackState.loading;
      _addState(_state);

      await _player!.setAsset(track.assetPath);

      _state = AudioPlaybackState.ready;
      _addState(_state);
      return true;
    } catch (e) {
      _state = AudioPlaybackState.error;
      _addState(_state);
      return false;
    }
  }

  @override
  Future<void> play() async {
    if (_currentTrack == null) return;
    try {
      if (_player != null && _player!.processingState == ProcessingState.completed) {
        await _player!.seek(Duration.zero);
      }
      await _player!.play();
    } catch (e) {
      _state = AudioPlaybackState.error;
      _addState(_state);
    }
  }

  @override
  Future<void> pause() async {
    try {
      await _player!.pause();
    } catch (e) {
      _state = AudioPlaybackState.error;
      _addState(_state);
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _player!.stop();
      _currentTrack = null;
      _state = AudioPlaybackState.idle;
      _addState(_state);
    } catch (e) {
      _state = AudioPlaybackState.error;
      _addState(_state);
    }
  }

  @override
  Future<void> setPlaybackSpeed(double speed) async {
    try {
      await _player!.setSpeed(speed);
      _playbackSpeed = speed;
      _addPlaybackSpeed(speed);
    } catch (e) {
      _state = AudioPlaybackState.error;
      _addState(_state);
    }
  }

  @override
  Future<void> seek(Duration position) async {
    try {
      await _player!.seek(position);
    } catch (e) {
      _state = AudioPlaybackState.error;
      _addState(_state);
    }
  }

  @override
  Future<void> dispose() async {
    await _stateController.close();
    await _positionController.close();
    await _durationController.close();
    await _playbackSpeedController.close();
    if (_player != null) await _player!.dispose();
  }

  // Safe add helpers to avoid adding after controllers are closed.
  void _addState(AudioPlaybackState s) {
    if (!_stateController.isClosed) _stateController.add(s);
  }

  void _addPosition(Duration p) {
    if (!_positionController.isClosed) _positionController.add(p);
  }

  void _addDuration(Duration d) {
    if (!_durationController.isClosed) _durationController.add(d);
  }

  void _addPlaybackSpeed(double s) {
    if (!_playbackSpeedController.isClosed) _playbackSpeedController.add(s);
  }

  static AudioPlaybackState _mapPlayerState(PlayerState playerState) {
    return switch (playerState.processingState) {
      ProcessingState.idle => AudioPlaybackState.idle,
      ProcessingState.loading => AudioPlaybackState.loading,
      ProcessingState.buffering => AudioPlaybackState.loading,
      ProcessingState.ready => playerState.playing ? AudioPlaybackState.playing : AudioPlaybackState.paused,
      ProcessingState.completed => AudioPlaybackState.completed,
    };
  }
}
