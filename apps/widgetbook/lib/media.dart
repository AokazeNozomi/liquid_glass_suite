import 'package:material_ui/material_ui.dart';
import 'package:liquid_glass_media/liquid_glass_media.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as book;

const _tracks = [
  CaptionTrackOption(id: 'en', label: 'English'),
  CaptionTrackOption(id: 'fr', label: 'French'),
];
const _clips = [
  MediaClipBookmark(
    id: 'one',
    title: 'Introduction',
    startSeconds: 0,
    endSeconds: 10,
  ),
];
const _cues = [
  MediaTranscriptCue(
    id: 'first',
    startSeconds: 0,
    endSeconds: 10,
    primaryText: 'Morning light',
  ),
  MediaTranscriptCue(
    id: 'second',
    startSeconds: 10,
    endSeconds: 20,
    primaryText: 'Through the window',
  ),
];

@book.UseCase(name: 'Playback', type: MediaTransportRow, path: 'Media')
Widget transport(BuildContext context) => const _TransportFixture();

class _TransportFixture extends StatefulWidget {
  const _TransportFixture();

  @override
  State<_TransportFixture> createState() => _TransportFixtureState();
}

class _TransportFixtureState extends State<_TransportFixture> {
  var playing = false;

  @override
  Widget build(BuildContext context) => MediaTransportRow(
    isPlaying: playing,
    onTogglePlay: () => setState(() => playing = !playing),
  );
}

@book.UseCase(name: 'Speed', type: MediaDockWingPill, path: 'Media')
Widget speed(BuildContext context) =>
    MediaDockWingPill(label: '1.5×', onTap: () {});

@book.UseCase(name: 'Timeline', type: LiquidGlassVideoScrubber, path: 'Media')
Widget timeline(BuildContext context) => const _TimelineFixture();

class _TimelineFixture extends StatefulWidget {
  const _TimelineFixture();

  @override
  State<_TimelineFixture> createState() => _TimelineFixtureState();
}

class _TimelineFixtureState extends State<_TimelineFixture> {
  var value = .3;

  @override
  Widget build(BuildContext context) => LiquidGlassVideoScrubber(
    progress: value,
    totalSeconds: 120,
    frameBuilder: (_, p) => ColoredBox(
      color: Colors.indigo,
      child: Center(child: Text('${(p * 120).round()} s')),
    ),
    onChanged: (v) => setState(() => value = v),
  );
}

@book.UseCase(name: 'Video', type: CompactVideoTransportDock, path: 'Media')
Widget video(BuildContext context) => CompactVideoTransportDock(
  progress: .3,
  positionSeconds: 36,
  durationSeconds: 120,
  isPlaying: false,
  onSeek: (_) {},
  onTogglePlay: () {},
);
@book.UseCase(name: 'Audio', type: AudioStudioCrystalDock, path: 'Media')
Widget audio(BuildContext context) => AudioStudioCrystalDock(
  progress: .3,
  durationSeconds: 120,
  isPlaying: false,
  onSeek: (_) {},
  onTogglePlay: () {},
);
@book.UseCase(name: 'Transcript', type: SyncedLyricsView, path: 'Media')
Widget lyrics(BuildContext context) =>
    const SyncedLyricsView(cues: _cues, currentSeconds: 12);
@book.UseCase(name: 'Languages', type: DualCaptionsMenu, path: 'Media')
Widget captions(BuildContext context) => DualCaptionsMenu(
  tracks: _tracks,
  primaryTrackId: 'en',
  onSelectPrimary: (_) {},
);
@book.UseCase(
  name: 'Saved clip',
  type: ClipBookmarksPopoverContent,
  path: 'Media',
)
Widget clips(BuildContext context) => ClipBookmarksPopoverContent(
  currentSeconds: 12,
  pendingMarkStartSeconds: null,
  clips: _clips,
  selectedClipId: null,
  onMarkPoint: () {},
  onMarkRangeToggle: () {},
  onSelectClip: (_) {},
  onToggleLoop: (_) {},
  onDeleteClip: (_) {},
);
@book.UseCase(name: 'Clips and transcript', type: MediaSplitDeck, path: 'Media')
Widget deck(BuildContext context) =>
    const MediaSplitDeck(clips: _clips, cues: _cues, currentSeconds: 12);
@book.UseCase(name: 'Playback tools', type: MediaActionPlatter, path: 'Media')
Widget tools(BuildContext context) => MediaActionPlatter(
  currentSeconds: 12,
  pendingMarkStartSeconds: null,
  clips: _clips,
  selectedClipId: null,
  tracks: _tracks,
  primaryTrackId: 'en',
  secondaryTrackId: null,
  muted: false,
  onMarkPoint: () {},
  onMarkRangeToggle: () {},
  onSelectClip: (_) {},
  onToggleLoopClip: (_) {},
  onDeleteClip: (_) {},
  onSelectPrimaryTrack: (_) {},
  onToggleSecondaryTrack: (_) {},
  onMoreLanguages: () {},
  onImportSubtitles: () {},
  onToggleMute: () {},
);
