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
  Future<void> setVolume(double volume);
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
  bool _wantsPlayback = false;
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

    _playerStateSubscription = _player!.playerStateStream.listen(
      _handlePlayerState,
    );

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
      _wantsPlayback = false;
      _setState(AudioPlaybackState.loading);

      await _player!.setAsset(track.assetPath);
      await _player!.setLoopMode(LoopMode.one);
      await _player!.setSpeed(_playbackSpeed);

      // Do not overwrite the player-derived state here. Let the player's
      // `playerStateStream` be the authoritative source for ready/playing.
      _syncStateFromPlayer();
      return true;
    } catch (e) {
      _setState(AudioPlaybackState.error);
      return false;
    }
  }

  // Future<bool> loadTrack(AudioTrack track) async {
  //   final player = _player;
  //   if (player == null) {
  //     return false;
  //   }

  //   try {
  //     _currentTrack = track;
  //     _setState(AudioPlaybackState.loading);

  //     await player.setAsset(track.assetPath);
  //     await player.setLoopMode(LoopMode.one);
  //     await player.setSpeed(_playbackSpeed);

  //     _syncStateFromPlayer();
  //     return true;
  //   } catch (error) {
  //     _setState(AudioPlaybackState.error);
  //     return false;
  //   }
  // }

  @override
  Future<void> play() async {
    if (_currentTrack == null) return;
    _wantsPlayback = true;
    try {
      if (_player != null &&
          _player!.processingState == ProcessingState.completed) {
        await _player!.seek(Duration.zero);
      }
      // Schedule play without awaiting the Future to avoid blocking UI
      // callbacks. The `playerStateStream` will emit the authoritative
      // playback state transitions.
      _player!.play().catchError((error, stack) {
        if (error is PlayerException) {
          _handlePlayerError(error);
        } else {
          _setState(AudioPlaybackState.error);
          debugPrint('AudioPlayer.play error: $error');
        }
      });
      // A brief sync is acceptable but not required; the stream listener
      // will update state when the player emits.
      _syncStateFromPlayer();
    } catch (e) {
      _setState(AudioPlaybackState.error);
    }
  }

  @override
  Future<void> pause() async {
    _wantsPlayback = false;
    try {
      await _player!.pause();
      _syncStateFromPlayer();
    } catch (e) {
      _state = AudioPlaybackState.error;
      _addState(_state);
    }
  }

  @override
  Future<void> stop() async {
    _wantsPlayback = false;
    try {
      await _player!.stop();
      await _player!.seek(Duration.zero);
      // Keep the currently selected track loaded so the user can Play again
      // without reloading the asset. Update state to 'ready' so UI shows Play.
      _setState(AudioPlaybackState.ready);
    } catch (e) {
      _setState(AudioPlaybackState.error);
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
  Future<void> setVolume(double volume) async {
    try {
      await _player!.setVolume(volume.clamp(0.0, 1.0).toDouble());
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
    _setState(AudioPlaybackState.error);

    final message = error.message ?? 'unknown';
    final indexPart = error.index != null ? ' index=${error.index}' : '';
    debugPrint(
      'AudioPlaybackService error code=${error.code} message=$message$indexPart',
    );
  }

  void _handlePlayerState(PlayerState playerState) {
    if (!_wantsPlayback &&
        playerState.playing &&
        playerState.processingState != ProcessingState.completed) {
      _player?.pause().catchError((Object error) {
        _setState(AudioPlaybackState.error);
        debugPrint('AudioPlayer.pause error: $error');
      });
      _setState(
        playerState.processingState == ProcessingState.ready
            ? AudioPlaybackState.paused
            : _mapPlayerState(
                PlayerState(false, playerState.processingState),
              ),
      );
      return;
    }

    _setState(_mapPlayerState(playerState));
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

  // Centralized setter that avoids redundant stream events when the state
  // does not change.
  void _setState(AudioPlaybackState nextState) {
    if (_state == nextState) return;
    _state = nextState;
    _addState(_state);
  }

  // Synchronize the service's feature-level state from the player's
  // current combined `PlayerState`. This keeps the `playerStateStream`
  // authoritative for normal playback transitions.
  void _syncStateFromPlayer() {
    final player = _player;
    if (player == null) return;
    try {
      // Some test fakes may not implement the `playerState` getter; guard
      // against NoSuchMethodError and similar to keep tests deterministic.
      final playerState = player.playerState;
      _setState(_mapPlayerState(playerState));
    } catch (_) {
      // Fall back to relying on the playerStateStream subscription.
    }
  }
}
