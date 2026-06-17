import 'dart:async';

import 'package:just_audio/just_audio.dart';
import 'package:flutter/foundation.dart';

abstract class SessionCueService {
  /// Play the short countdown cue (one-per-second during countdown).
  Future<void> playShortCountdownCue();

  /// Play a long phase cue (phase start or end).
  Future<void> playLongPhaseCue();

  Future<void> dispose();
}

/// A no-op cue service useful for tests and when cues are unavailable.
class FakeSessionCueService implements SessionCueService {
  int shortPlayed = 0;
  int longPlayed = 0;

  @override
  Future<void> dispose() async {}

  @override
  Future<void> playLongPhaseCue() async {
    longPlayed++;
    return;
  }

  @override
  Future<void> playShortCountdownCue() async {
    shortPlayed++;
    return;
  }
}

// Minimal asset-backed cue service using `just_audio` when an asset is
// available. Errors are logged and do not throw into the session model.
// TODO(Cycle 5B.3 or Cycle 7): replace cue placeholder with generated multi-beep tone.

class AssetSessionCueService implements SessionCueService {
  final AudioPlayer _player = AudioPlayer();
  final String assetPath;

  AssetSessionCueService({
    this.assetPath =
        'lib/apps/cadence_control/assets/audiofiles/countdown_transcendedlifting-race-start-beeps-125125.mp3',
  });

  Future<void> _playCue() async {
    try {
      // Stop any existing playback, set the asset and rewind.
      await _player.stop();
      await _player.setAsset(assetPath);
      await _player.seek(Duration.zero);

      // Schedule play non-blockingly. Any playback errors are caught below.
      unawaited(
        _player.play().catchError((error, st) {
          debugPrint('AssetSessionCueService.play error: $error');
        }),
      );
    } catch (error) {
      debugPrint('AssetSessionCueService cue error: $error');
    }
  }

  @override
  Future<void> dispose() async {
    try {
      await _player.dispose();
    } catch (e) {
      debugPrint('AssetSessionCueService.dispose error: $e');
    }
  }

  @override
  Future<void> playLongPhaseCue() async {
    await _playCue();
  }

  @override
  Future<void> playShortCountdownCue() async {
    // For the bundled multi-beep asset: play once on entering countdown.
    await _playCue();
  }
}
