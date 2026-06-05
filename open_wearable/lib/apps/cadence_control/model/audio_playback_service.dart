import 'dart:async';

import 'package:flutter/foundation.dart';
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

  StreamSubscription<PlayerState>? _playerStateSubscription;
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<Duration?>? _durationSubscription;
  StreamSubscription<double>? _speedSubscription;
  StreamSubscription<PlayerException>? _errorSubscription;

  AudioTrack? _currentTrack;
  AudioPlaybackState _state = AudioPlaybackState.idle;
  double _playbackSpeed = 1.0;
  bool _isInitialized = false;
  bool _isDisposed = false;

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
    if (_isInitialized || _isDisposed) {
      return;
    }

    _player ??= AudioPlayer();

    _playerStateSubscription = _player!.playerStateStream.listen((playerState) {
      final newState = _mapPlayerState(playerState);
      if (newState != _state) {
        _state = newState;
        _addState(_state);
      }
    });

    _positionSubscription = _player!.positionStream.listen(_addPosition);

    _durationSubscription = _player!.durationStream.listen((d) {
      if (d != null) _addDuration(d);
    });

    _speedSubscription = _player!.speedStream.listen((s) {
      if (s != _playbackSpeed) {
        _playbackSpeed = s;
        _addPlaybackSpeed(s);
      }
    });

    _errorSubscription = _player!.errorStream.listen(_handlePlayerError);

    _isInitialized = true;
  }

  @override
  Future<bool> loadTrack(AudioTrack track) async {
    try {
      _currentTrack = track;
      _state = AudioPlaybackState.loading;
      _addState(_state);

      await _player!.setAsset(track.assetPath);
      await _player!.setLoopMode(LoopMode.one);
      await _player!.setSpeed(_playbackSpeed);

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
      if (_player != null &&
          _player!.processingState == ProcessingState.completed) {
        await _player!.seek(Duration.zero);
      }
      // Do not await play() — it can remain pending until pause/stop/completion
      // depending on the platform implementation. Run it and handle errors
      // so the UI callback is not blocked.
      _player!.play().catchError((error, stack) {
        if (error is PlayerException) {
          _handlePlayerError(error);
        } else {
          _state = AudioPlaybackState.error;
          _addState(_state);
          debugPrint('AudioPlayer.play error: $error');
        }
      });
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
      await _player!.seek(Duration.zero);
      // Keep the currently selected track loaded so the user can Play again
      // without reloading the asset. Update state to 'ready' so UI shows Play.
      _state = AudioPlaybackState.ready;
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
    if (_isDisposed) {
      return;
    }

    _isDisposed = true;

    await _playerStateSubscription?.cancel();
    await _positionSubscription?.cancel();
    await _durationSubscription?.cancel();
    await _speedSubscription?.cancel();
    await _errorSubscription?.cancel();

    _playerStateSubscription = null;
    _positionSubscription = null;
    _durationSubscription = null;
    _speedSubscription = null;
    _errorSubscription = null;

    if (_player != null) {
      await _player!.dispose();
      _player = null;
    }

    await _stateController.close();
    await _positionController.close();
    await _durationController.close();
    await _playbackSpeedController.close();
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

  void _handlePlayerError(PlayerException error) {
    _state = AudioPlaybackState.error;
    _addState(_state);

    final message = error.message ?? 'unknown';
    final indexPart = error.index != null ? ' index=${error.index}' : '';
    debugPrint(
      'AudioPlaybackService error code=${error.code} message=$message$indexPart',
    );
  }

  static AudioPlaybackState _mapPlayerState(PlayerState playerState) {
    return switch (playerState.processingState) {
      ProcessingState.idle => AudioPlaybackState.idle,
      ProcessingState.loading => AudioPlaybackState.loading,
      ProcessingState.buffering => AudioPlaybackState.loading,
      ProcessingState.ready => playerState.playing
          ? AudioPlaybackState.playing
          : AudioPlaybackState.paused,
      ProcessingState.completed => AudioPlaybackState.completed,
    };
  }
}
