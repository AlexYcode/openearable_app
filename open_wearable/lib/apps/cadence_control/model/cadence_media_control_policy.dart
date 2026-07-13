import 'package:audio_service/audio_service.dart';

import 'audio_playback_service.dart';
import 'audio_track.dart';

abstract final class CadenceMediaControlPolicy {
  static const String fasterAction = 'faster';
  static const String slowerAction = 'slower';

  static List<MediaControl> controls({
    required bool isSessionRecording,
    required AudioPlaybackState playbackState,
  }) {
    if (isSessionRecording) {
      return const <MediaControl>[
        MediaControl.skipToPrevious,
        MediaControl.skipToNext,
      ];
    }

    final playPause = playbackState == AudioPlaybackState.playing
        ? MediaControl.pause
        : MediaControl.play;

    return <MediaControl>[
      MediaControl.skipToPrevious,
      MediaControl.rewind,
      playPause,
      MediaControl.fastForward,
      MediaControl.skipToNext,
    ];
  }

  static List<int> compactActionIndices({
    required bool isSessionRecording,
  }) {
    if (isSessionRecording) {
      return const <int>[0, 1];
    }
    return const <int>[0, 2, 4];
  }

  static Set<MediaAction> systemActions({
    required bool isSessionRecording,
  }) {
    if (isSessionRecording) {
      return const <MediaAction>{
        MediaAction.skipToPrevious,
        MediaAction.skipToNext,
      };
    }
    return const <MediaAction>{
      MediaAction.play,
      MediaAction.pause,
      MediaAction.skipToPrevious,
      MediaAction.skipToNext,
      MediaAction.rewind,
      MediaAction.fastForward,
    };
  }
}

abstract final class CadenceMediaMetadata {
  static MediaItem mediaItemForTrack(AudioTrack track, {Duration? duration}) {
    return MediaItem(
      id: track.id,
      title: track.displayName,
      artist: artistForTrack(track),
      duration: duration,
    );
  }

  static String artistForTrack(AudioTrack track) {
    final note = track.licenseNote?.trim();
    if (note == null || note.isEmpty) {
      return 'OpenEarable';
    }

    final separatorIndex = note.indexOf(' - ');
    if (separatorIndex <= 0) {
      return note;
    }

    final artist = note.substring(0, separatorIndex).trim();
    return artist.isEmpty ? note : artist;
  }
}
