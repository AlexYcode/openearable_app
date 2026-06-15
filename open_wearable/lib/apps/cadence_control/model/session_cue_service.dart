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
