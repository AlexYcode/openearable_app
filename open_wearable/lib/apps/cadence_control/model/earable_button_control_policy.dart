enum EarableButtonClick {
  single,
  doubleClick,
}

enum EarableButtonAudioCommand {
  deferToMediaSession,
  nextTrack,
  previousTrack,
}

/// Filters button state snapshots into genuine press/release edges.
///
/// OpenEarable emits the current button state when a listener subscribes. An
/// initial `released` snapshot therefore represents an idle button, not a
/// click, and must not trigger a media command.
class EarableButtonEdgeFilter {
  bool _isPressed = false;

  void registerPressed() {
    _isPressed = true;
  }

  bool registerReleased() {
    if (!_isPressed) {
      return false;
    }

    _isPressed = false;
    return true;
  }
}

abstract final class EarableButtonControlPolicy {
  static EarableButtonAudioCommand commandForClick({
    required EarableButtonClick click,
    required bool isSessionRecording,
  }) {
    if (isSessionRecording) {
      return switch (click) {
        EarableButtonClick.single => EarableButtonAudioCommand.nextTrack,
        EarableButtonClick.doubleClick =>
          EarableButtonAudioCommand.previousTrack,
      };
    }

    // Outside a session the headset button already reaches AudioService as a
    // native media command. Acting on the BLE event too would toggle twice.
    return EarableButtonAudioCommand.deferToMediaSession;
  }
}
