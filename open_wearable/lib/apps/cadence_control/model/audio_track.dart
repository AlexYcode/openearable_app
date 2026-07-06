/// Audio track model for cadence control playback engine.
///
/// Represents a bundled audio asset with metadata including base tempo (BPM),
/// effective playback speed range, and licensing information.
class AudioTrack {
  /// Unique identifier for the track (e.g., "120bpm_track1").
  final String id;

  /// Flutter asset key for the bundled audio file.
  final String assetPath;

  /// Base tempo in beats per minute.
  /// Effective BPM = baseBpm * playbackSpeed.
  final int baseBpm;

  /// Display name shown in UI (e.g., "Vintage Rock Drums (120 BPM)").
  final String displayName;

  /// Optional license attribution or reference (e.g., "Alban Gogh - freesound.org").
  final String? licenseNote;

  const AudioTrack({
    required this.id,
    required this.assetPath,
    required this.baseBpm,
    required this.displayName,
    this.licenseNote,
  });

  @override
  String toString() => 'AudioTrack(id=$id, bpm=$baseBpm, name=$displayName)';
}

/// Catalog of all bundled audio tracks, grouped by base BPM.
///
/// Each track can be played at effective tempos by adjusting playbackSpeed.
/// Typical device audio engine supports 0.5x to 2.0x playback speed.
/// At 2.0x speed, a 120 BPM base track plays at 240 BPM effective.
abstract final class AudioTrackCatalog {
  /// All available tracks.
  static final List<AudioTrack> allTracks = [
    ..._tracks100bpm,
    ..._tracks120bpm,
    ..._tracks140bpm,
    ..._tracks160bpm,
    ..._tracks180bpm,
    ..._tracks200bpm,
  ];

  /// 100 BPM base tempo tracks (2 available).
  static final List<AudioTrack> _tracks100bpm = [
    AudioTrack(
      id: 'welcome_loop_100',
      assetPath:
          'lib/apps/cadence_control/assets/audiofiles/100bpm_litesaturation-welcome-100-bpm-loop-13371.mp3',
      baseBpm: 100,
      displayName: 'Welcome Loop (100 BPM)',
      licenseNote: 'LiteSaturation - freesound.org #13371',
    ),
    AudioTrack(
      id: 'appeal_100',
      assetPath:
          'lib/apps/cadence_control/assets/audiofiles/100bpm_phantasticbeats-appeal-100-bpm-108766.mp3',
      baseBpm: 100,
      displayName: 'Appeal (100 BPM)',
      licenseNote: 'phantasticbeats - freesound.org #108766',
    ),
  ];

  /// 120 BPM base tempo tracks (3 available).
  static final List<AudioTrack> _tracks120bpm = [
    AudioTrack(
      id: 'vintage_rock_120',
      assetPath:
          'lib/apps/cadence_control/assets/audiofiles/120bpm_alban_gogh-vintage-rock-drums-120-bpm-204717_.mp3',
      baseBpm: 120,
      displayName: 'Vintage Rock Drums (120 BPM)',
      licenseNote: 'Alban Gogh - freesound.org #204717',
    ),
    AudioTrack(
      id: 'infinity_120',
      assetPath:
          'lib/apps/cadence_control/assets/audiofiles/120bpm_dcpixelwelt-the-infinity-120-bpm-d-major-13108_.mp3',
      baseBpm: 120,
      displayName: 'The Infinity (120 BPM)',
      licenseNote: 'dcpixelwelt - freesound.org #13108',
    ),
    AudioTrack(
      id: 'epic_sax_guy_120',
      assetPath:
          'lib/apps/cadence_control/assets/audiofiles/120bpm_epic-sax-guy_edit.mp3',
      baseBpm: 120,
      displayName: 'Epic Sax Guy (120 BPM)',
      licenseNote: 'Epic Sax Guy - YouTube',
    ),
  ];

  /// 140 BPM base tempo tracks (4 available).
  static final List<AudioTrack> _tracks140bpm = [
    AudioTrack(
      id: 'drums_percussion_140',
      assetPath:
          'lib/apps/cadence_control/assets/audiofiles/140bpm_ceton-drums-with-percussion-140-bpm-190230.mp3',
      baseBpm: 140,
      displayName: 'Drums with Percussion (140 BPM)',
      licenseNote: 'ceton - freesound.org #190230',
    ),
    AudioTrack(
      id: 'trap_beat_140',
      assetPath:
          'lib/apps/cadence_control/assets/audiofiles/140bpm_kamhunt-trap-beat-1-140bpm-157804.mp3',
      baseBpm: 140,
      displayName: 'Trap Beat 1 (140 BPM)',
      licenseNote: 'kamhunt - freesound.org #157804',
    ),
    AudioTrack(
      id: 'commercial_trap_140',
      assetPath:
          'lib/apps/cadence_control/assets/audiofiles/140bpm_onu23-commercial-trap-loop-140-bpm-344805.mp3',
      baseBpm: 140,
      displayName: 'Commercial Trap Loop (140 BPM)',
      licenseNote: 'onu23 - freesound.org #344805',
    ),
    AudioTrack(
      id: 'epic_sax_guy_140',
      assetPath:
          'lib/apps/cadence_control/assets/audiofiles/140bpm_epic-sax-guy_edit.mp3',
      baseBpm: 140,
      displayName: 'Epic Sax Guy (140 BPM)',
      licenseNote: 'Epic Sax Guy - YouTube',
    ),
  ];

  /// 160 BPM base tempo tracks (2 available).
  static final List<AudioTrack> _tracks160bpm = [
    AudioTrack(
      id: 'calling_160',
      assetPath:
          'lib/apps/cadence_control/assets/audiofiles/160bpm_looksmusic-160-bpm-_calling_-c-min_hard-dj-music-mix-2025-410071.mp3',
      baseBpm: 160,
      displayName: 'Calling (Hard DJ Mix, 160 BPM)',
      licenseNote: 'looksmusic - freesound.org #410071',
    ),
    AudioTrack(
      id: 'underwater_hiphop_160',
      assetPath:
          'lib/apps/cadence_control/assets/audiofiles/160bpm_thisisbeatkitchen-underwater-hip-hop-rap-instrumental-160-bpm-228954.mp3',
      baseBpm: 160,
      displayName: 'Underwater Hip-Hop (160 BPM)',
      licenseNote: 'thisisbeatkitchen - freesound.org #228954',
    ),
  ];

  /// 180 BPM base tempo tracks (2 available).
  static final List<AudioTrack> _tracks180bpm = [
    AudioTrack(
      id: 'piano_melody_180',
      assetPath:
          'lib/apps/cadence_control/assets/audiofiles/180bpm_topsecretmusicnetwork-piano-high-notes-melody-with-dance-beat-180-bpm-10206.mp3',
      baseBpm: 180,
      displayName: 'Piano Melody with Dance Beat (180 BPM)',
      licenseNote: 'topsecretmusicnetwork - freesound.org #10206',
    ),
    AudioTrack(
      id: 'this_one_hope_180',
      assetPath:
          'lib/apps/cadence_control/assets/audiofiles/180bpm_thisisbeatkitchen-this-one-hope-180-bpm-instrumental-235176.mp3',
      baseBpm: 180,
      displayName: 'This One Hope (180 BPM)',
      licenseNote: 'thisisbeatkitchen - freesound.org #235176',
    ),
  ];

  /// 200 BPM base tempo tracks (2 available).
  static final List<AudioTrack> _tracks200bpm = [
    AudioTrack(
      id: 'lady_love_remix_200',
      assetPath:
          'lib/apps/cadence_control/assets/audiofiles/200bpm_beetpro-lady-love-remix-trap-twerk-200-bpm-9863.mp3',
      baseBpm: 200,
      displayName: 'Lady Love Remix (Trap/Twerk, 200 BPM)',
      licenseNote: 'beetpro - freesound.org #9863',
    ),
    AudioTrack(
      id: 'sus_coeur_200',
      assetPath:
          'lib/apps/cadence_control/assets/audiofiles/200bpm_sounduniversestudio-sus-coeur-de-feu-200-bpm-french-edm-frenchcore-239086.mp3',
      baseBpm: 200,
      displayName: 'Sus Cœur de Feu (French EDM, 200 BPM)',
      licenseNote: 'sounduniversestudio - freesound.org #239086',
    ),
    AudioTrack(
      id: 'sus_coeur_200_v3',
      assetPath:
          'lib/apps/cadence_control/assets/audiofiles/200bpm_sounduniversestudio-sus-coeur-de-feu-200-bpm-french-edm-frenchcore-239086_v3.mp3',
      baseBpm: 200,
      displayName: 'Sus Cœur de Feu (French EDM, 200 BPM)',
      licenseNote: 'sounduniversestudio - freesound.org #239086',
    ),
  ];

  /// Retrieve tracks by base BPM.
  /// Returns an empty list if no tracks exist for that BPM.
  static List<AudioTrack> tracksByBpm(int bpm) {
    return allTracks.where((track) => track.baseBpm == bpm).toList();
  }

  /// Find the track that can achieve the target effective BPM with minimal speed adjustment.
  ///
  /// Returns the best match within [minSpeed] and [maxSpeed] range.
  /// Returns null if no track can achieve the target.
  ///
  /// [targetEffectiveBpm]: Desired effective playback tempo.
  /// [minSpeed]: Minimum allowed playback speed (default 0.5x).
  /// [maxSpeed]: Maximum allowed playback speed (default 2.0x).
  static AudioTrack? findBestTrack({
    required int targetEffectiveBpm,
    double minSpeed = 0.5,
    double maxSpeed = 2.0,
  }) {
    AudioTrack? best;
    double bestSpeedDelta = double.infinity;

    for (final track in allTracks) {
      final requiredSpeed = targetEffectiveBpm / track.baseBpm;

      if (requiredSpeed >= minSpeed && requiredSpeed <= maxSpeed) {
        final speedDelta =
            (requiredSpeed - 1.0).abs(); // Prefer speed close to 1.0x
        if (speedDelta < bestSpeedDelta) {
          best = track;
          bestSpeedDelta = speedDelta;
        }
      }
    }

    return best;
  }

  /// Calculate effective BPM from base BPM and playback speed.
  static int calculateEffectiveBpm(int baseBpm, double playbackSpeed) {
    return (baseBpm * playbackSpeed).round();
  }
}
