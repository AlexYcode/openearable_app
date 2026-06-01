import 'dart:async';
import 'package:just_audio/just_audio.dart';
import 'audio_track.dart';

/// Represents the state of audio playback.
enum AudioPlaybackState {
  /// Audio player is idle and no track is loaded.
  idle,

  /// Track is loading.
  loading,

  /// Track is loaded and ready to play.
  ready,

  /// Track is currently playing.
  playing,

  /// Track is paused.
  paused,

  /// Playback completed.
  completed,

  /// An error occurred.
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
  bool _noOp = false;

  AudioPlaybackService({AudioPlayer? player}) : _player = player;

  /// Stream of playback state changes.
  @override
  Stream<AudioPlaybackState> get stateStream => _stateController.stream;

  /// Stream of playback position updates.
  /// Emitted periodically while playing, and on pause/stop.
  @override
  Stream<Duration> get positionStream => _positionController.stream;

  /// Stream of audio duration updates.
  /// Emitted when a new track is loaded.
  @override
  Stream<Duration> get durationStream => _durationController.stream;

  /// Stream of playback speed changes.
  /// Emitted when setPlaybackSpeed() is called.
  @override
  Stream<double> get playbackSpeedStream => _playbackSpeedController.stream;

  /// Current playback state.
  @override
  AudioPlaybackState get state => _state;

  /// Currently loaded track, or null if idle.
  @override
  AudioTrack? get currentTrack => _currentTrack;

  /// Current playback position.
  @override
  Duration get position => _player?.position ?? Duration.zero;

  /// Duration of the current track (or zero if not loaded).
  @override
  Duration get duration => _player?.duration ?? Duration.zero;

  /// Current playback speed (1.0 = normal).
  @override
  double get playbackSpeed => _playbackSpeed;

  /// Initialize the service by setting up listeners.
  /// Must be called after construction.
  @override
  void initialize() {
    // Lazily construct the platform-backed player. If creation fails (e.g., running unit tests without Flutter binding), fall back to a no-op mode so tests can exercise controller logic without initializing platform channels.
    if (_player == null) {
      try {
        _player = AudioPlayer();
      } catch (e) {
        _noOp = true;
        return;
      }
    }

    // Listen to player state changes and map to AudioPlaybackState.
    _player!.playerStateStream.listen((playerState) {
      final newState = _mapPlayerState(playerState);
      if (newState != _state) {
        _state = newState;
        _stateController.add(_state);
      }
    });

    // Listen to position updates while playing or paused.
    _player!.positionStream.listen(_positionController.add);

    // Broadcast duration when loading completes.
    _player!.durationStream.listen((duration) {
      if (duration != null) {
        _durationController.add(duration);
      }
    });

    // Broadcast speed changes.
    _player!.speedStream.listen((speed) {
      if (speed != _playbackSpeed) {
        _playbackSpeed = speed;
        _playbackSpeedController.add(speed);
      }
    });
  }

  /// Load and prepare an audio track for playback without playing it.
  ///
  /// Returns true on success, false on error.
  @override
  Future<bool> loadTrack(AudioTrack track) async {
    try {
      _currentTrack = track;
      _state = AudioPlaybackState.loading;
      _stateController.add(_state);

      if (_noOp) {
        // Simulate load success in no-op mode.
        _state = AudioPlaybackState.ready;
        _stateController.add(_state);
        return true;
      }

      await _player!.setAsset(track.assetPath);

      _state = AudioPlaybackState.ready;
      _stateController.add(_state);
      return true;
    } catch (e) {
      _state = AudioPlaybackState.error;
      _stateController.add(_state);
      return false;
    }
  }

  /// Start playback from the current position.
  ///
  /// If no track is loaded, this is a no-op.
  @override
  Future<void> play() async {
    if (_currentTrack == null) return;
    try {
      if (_noOp) {
        _state = AudioPlaybackState.playing;
        _stateController.add(_state);
        _isPlayingEmulation();
        return;
      }
      await _player!.play();
    } catch (e) {
      _state = AudioPlaybackState.error;
      _stateController.add(_state);
    }
  }

  /// Pause playback (retain position for resume).
  @override
  Future<void> pause() async {
    try {
      if (_noOp) {
        _state = AudioPlaybackState.paused;
        _stateController.add(_state);
        return;
      }
      await _player!.pause();
    } catch (e) {
      _state = AudioPlaybackState.error;
      _stateController.add(_state);
    }
  }

  /// Stop playback and reset position to start.
  @override
  Future<void> stop() async {
    try {
      if (_noOp) {
        _currentTrack = null;
        _state = AudioPlaybackState.idle;
        _stateController.add(_state);
        return;
      }
      await _player!.stop();
      _currentTrack = null;
      _state = AudioPlaybackState.idle;
      _stateController.add(_state);
    } catch (e) {
      _state = AudioPlaybackState.error;
      _stateController.add(_state);
    }
  }

  /// Set playback speed (typically 0.5x to 2.0x).
  ///
  /// Speed 1.0 = normal (no change), 2.0 = double speed, 0.5 = half speed.
  /// Device audio engine usually preserves pitch during speed adjustment.
  /// Test on target device if pitch preservation is critical.
  @override
  Future<void> setPlaybackSpeed(double speed) async {
    try {
      if (_noOp) {
        _playbackSpeed = speed;
        _playbackSpeedController.add(speed);
        return;
      }
      await _player!.setSpeed(speed);
      _playbackSpeed = speed;
      _playbackSpeedController.add(speed);
    } catch (e) {
      _state = AudioPlaybackState.error;
      _stateController.add(_state);
    }
  }

  /// Seek to a specific position in the track.
  @override
  Future<void> seek(Duration position) async {
    try {
      if (_noOp) return;
      await _player!.seek(position);
    } catch (e) {
      _state = AudioPlaybackState.error;
      _stateController.add(_state);
    }
  }

  /// Dispose of the service and release resources.
  @override
  Future<void> dispose() async {
    await _stateController.close();
    await _positionController.close();
    await _durationController.close();
    await _playbackSpeedController.close();
    if (_player != null) await _player!.dispose();
  }

  void _isPlayingEmulation() {
    // Emit periodic position updates when in no-op playing mode.
    // Keep simple: emit a zero position to satisfy listeners.
    _positionController.add(Duration.zero);
  }

  /// Map just_audio PlayerState to our simplified AudioPlaybackState.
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
