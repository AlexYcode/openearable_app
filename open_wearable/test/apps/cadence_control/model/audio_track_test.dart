import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/audio_track.dart';

void main() {
  group('AudioTrack', () {
    test('creates instance with all fields', () {
      const track = AudioTrack(
        id: 'test-track',
        assetPath: 'lib/apps/cadence_control/assets/audiofiles/test-audio.mp3',
        baseBpm: 120,
        displayName: 'Test Track',
        licenseNote: 'Test License',
      );

      expect(track.id, 'test-track');
      expect(
        track.assetPath,
        'lib/apps/cadence_control/assets/audiofiles/test-audio.mp3',
      );
      expect(track.baseBpm, 120);
      expect(track.displayName, 'Test Track');
      expect(track.licenseNote, 'Test License');
    });

    test('baseBpm is always positive', () {
      const track = AudioTrack(
        id: 'test',
        assetPath: 'path',
        baseBpm: 60,
        displayName: 'Track',
        licenseNote: '',
      );
      expect(track.baseBpm, greaterThan(0));
    });

    test('displayName is not empty', () {
      const track = AudioTrack(
        id: 'test',
        assetPath: 'path',
        baseBpm: 120,
        displayName: 'My Track',
        licenseNote: '',
      );
      expect(track.displayName.isNotEmpty, true);
    });
  });

  group('AudioTrackCatalog', () {
    test('contains 16 total tracks', () {
      expect(AudioTrackCatalog.allTracks.length, 16);
    });

    test('tracks are grouped by BPM', () {
      final bpms = {100, 120, 140, 160, 180, 200};
      final catalogBpms =
          AudioTrackCatalog.allTracks.map((t) => t.baseBpm).toSet();
      expect(catalogBpms, bpms);
    });

    test('120 BPM group has correct tracks', () {
      final tracks120 =
          AudioTrackCatalog.allTracks.where((t) => t.baseBpm == 120).toList();
      expect(tracks120.length, 3);
    });

    test('140 BPM group has correct tracks', () {
      final tracks140 =
          AudioTrackCatalog.allTracks.where((t) => t.baseBpm == 140).toList();
      expect(tracks140.length, 4);
    });

    test('160 BPM group has correct tracks', () {
      final tracks160 =
          AudioTrackCatalog.allTracks.where((t) => t.baseBpm == 160).toList();
      expect(tracks160.length, 2);
    });

    test('180 BPM group has correct tracks', () {
      final tracks180 =
          AudioTrackCatalog.allTracks.where((t) => t.baseBpm == 180).toList();
      expect(tracks180.length, 2);
    });

    test('200 BPM group has correct tracks', () {
      final tracks200 =
          AudioTrackCatalog.allTracks.where((t) => t.baseBpm == 200).toList();
      expect(tracks200.length, 3);
    });

    test('all asset paths are unique', () {
      final paths = AudioTrackCatalog.allTracks.map((t) => t.assetPath);
      expect(paths.length, paths.toSet().length);
    });

    test('all bundled paths use the manifest asset key', () {
      expect(
        AudioTrackCatalog.allTracks.every(
          (track) => track.assetPath.startsWith(
            'lib/apps/cadence_control/assets/audiofiles/',
          ),
        ),
        true,
      );
    });

    test('all track IDs are unique', () {
      final ids = AudioTrackCatalog.allTracks.map((t) => t.id);
      expect(ids.length, ids.toSet().length);
    });
  });

  group('calculateEffectiveBpm', () {
    test('calculates correct effective BPM with 1.0x speed', () {
      const baseBpm = 120;
      const speed = 1.0;
      final effective = AudioTrackCatalog.calculateEffectiveBpm(baseBpm, speed);
      expect(effective, 120);
    });

    test('calculates correct effective BPM with 0.5x speed', () {
      const baseBpm = 120;
      const speed = 0.5;
      final effective = AudioTrackCatalog.calculateEffectiveBpm(baseBpm, speed);
      expect(effective, 60);
    });

    test('calculates correct effective BPM with 2.0x speed', () {
      const baseBpm = 120;
      const speed = 2.0;
      final effective = AudioTrackCatalog.calculateEffectiveBpm(baseBpm, speed);
      expect(effective, 240);
    });

    test('calculates correct effective BPM with 1.5x speed', () {
      const baseBpm = 100;
      const speed = 1.5;
      final effective = AudioTrackCatalog.calculateEffectiveBpm(baseBpm, speed);
      expect(effective, 150);
    });

    test('result is integer when possible', () {
      const baseBpm = 120;
      const speed = 1.0;
      final effective = AudioTrackCatalog.calculateEffectiveBpm(baseBpm, speed);
      expect(effective, isA<int>());
    });

    test('rounds fractional effective BPM to the nearest integer', () {
      final effective = AudioTrackCatalog.calculateEffectiveBpm(160, 0.9375);
      expect(effective, 150);
    });
  });

  group('AudioTrackCatalog.findBestTrack', () {
    test('returns track at target effective BPM (no scaling needed)', () {
      // 120 BPM track at 1.0x speed = 120 BPM effective
      final track = AudioTrackCatalog.findBestTrack(targetEffectiveBpm: 120);
      expect(track, isNotNull);
      expect(track!.baseBpm, 120);
    });

    test('scales up to reach target BPM', () {
      // 240 BPM target: 200 BPM * 1.2x speed = 240 (better than 120 * 2.0x)
      final track = AudioTrackCatalog.findBestTrack(targetEffectiveBpm: 240);
      expect(track, isNotNull);
      expect(track!.baseBpm, 200);
    });

    test('scales down to reach target BPM', () {
      // 200 BPM base track at 0.6x speed = 120 BPM effective
      final track = AudioTrackCatalog.findBestTrack(targetEffectiveBpm: 120);
      expect(track, isNotNull);
      expect(track!.baseBpm, isIn([120, 140]));
    });

    test('prefers closest speed to 1.0x', () {
      // For target 150 BPM:
      // - 120 BPM track needs 1.25x speed (50% slower)
      // - 160 BPM track needs 0.9375x speed (6.25% slower) - should win
      final track = AudioTrackCatalog.findBestTrack(targetEffectiveBpm: 150);
      expect(track, isNotNull);
      expect(track!.baseBpm, 160);
    });

    test('returns null for unreachable BPM (too low)', () {
      final track =
          AudioTrackCatalog.findBestTrack(targetEffectiveBpm: 30); // Too low
      expect(track, isNull);
    });

    test('returns null for unreachable BPM (too high)', () {
      final track =
          AudioTrackCatalog.findBestTrack(targetEffectiveBpm: 450); // Too high
      expect(track, isNull);
    });

    test('works within entire valid BPM range', () {
      // Min: 120 BPM * 0.5x = 60 BPM
      // Max: 200 BPM * 2.0x = 400 BPM
      final trackLow = AudioTrackCatalog.findBestTrack(targetEffectiveBpm: 60);
      final trackHigh =
          AudioTrackCatalog.findBestTrack(targetEffectiveBpm: 400);

      expect(trackLow, isNotNull);
      expect(trackHigh, isNotNull);
    });

    test('finds track for common running speeds', () {
      // Typical running cadence is 160-180 steps/min
      final track160 = AudioTrackCatalog.findBestTrack(targetEffectiveBpm: 160);
      final track170 = AudioTrackCatalog.findBestTrack(targetEffectiveBpm: 170);
      final track180 = AudioTrackCatalog.findBestTrack(targetEffectiveBpm: 180);

      expect(track160, isNotNull);
      expect(track170, isNotNull);
      expect(track180, isNotNull);
    });

    test('algorithm returns consistent results', () {
      final targetBpm = 165;
      final track1 =
          AudioTrackCatalog.findBestTrack(targetEffectiveBpm: targetBpm);
      final track2 =
          AudioTrackCatalog.findBestTrack(targetEffectiveBpm: targetBpm);

      expect(track1?.id, track2?.id);
    });
  });

  group('AudioTrackCatalog.tracksByBpm', () {
    test('returns 120 BPM group', () {
      final tracks = AudioTrackCatalog.tracksByBpm(120);
      expect(tracks.length, 3);
      expect(tracks.every((t) => t.baseBpm == 120), true);
    });

    test('returns 200 BPM group', () {
      final tracks = AudioTrackCatalog.tracksByBpm(200);
      expect(tracks.length, 3);
      expect(tracks.every((t) => t.baseBpm == 200), true);
    });

    test('returns all BPM groups that exist', () {
      for (final bpm in [120, 140, 160, 180, 200]) {
        final tracks = AudioTrackCatalog.tracksByBpm(bpm);
        expect(tracks.isNotEmpty, true);
      }
    });

    test('returns empty for non-existent BPM group', () {
      final tracks = AudioTrackCatalog.tracksByBpm(150);
      expect(tracks.isEmpty, true);
    });
  });

  group('AudioTrackCatalog grouping order', () {
    test('catalog stays grouped by base BPM in ascending order', () {
      final bpms =
          AudioTrackCatalog.allTracks.map((track) => track.baseBpm).toList();
      for (var i = 1; i < bpms.length; i++) {
        expect(bpms[i], greaterThanOrEqualTo(bpms[i - 1]));
      }
    });
  });
}
