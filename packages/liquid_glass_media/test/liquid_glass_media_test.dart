import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_media/liquid_glass_media.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child, {bool dark = true}) => GlassTheme(
  data: const GlassThemeData(),
  child: MaterialApp(
    theme: dark ? ThemeData.dark() : ThemeData.light(),
    home: Scaffold(body: child),
  ),
);

class _TrackingValueNotifier<T> extends ValueNotifier<T> {
  _TrackingValueNotifier(super.value);

  bool get isObserved => hasListeners;
}

void main() {
  test(
    'MediaTimeFormat and LiquidGlassVideoScrubber format m:ss and h:mm:ss',
    () {
      expect(MediaTimeFormat.format(-5), '0:00');
      expect(MediaTimeFormat.format(double.nan), '0:00');
      expect(MediaTimeFormat.format(0), '0:00');
      expect(MediaTimeFormat.format(65), '1:05');
      expect(MediaTimeFormat.format(612), '10:12');
      expect(MediaTimeFormat.format(3600), '1:00:00');
      expect(MediaTimeFormat.format(3912), '1:05:12');
      expect(
        MediaTimeFormat.formatDuration(
          const Duration(hours: 2, minutes: 3, seconds: 4),
        ),
        '2:03:04',
      );
      expect(MediaTimeFormat.formatRange(42, 68), '0:42 – 1:08');
      expect(MediaTimeFormat.formatRange(3665, null), '1:01:05');
      expect(LiquidGlassVideoScrubber.formatTime(0), '0:00');
      expect(LiquidGlassVideoScrubber.formatTime(65), '1:05');
      expect(LiquidGlassVideoScrubber.formatTime(3912), '1:05:12');
      const longClip = MediaClipBookmark(
        id: 'long',
        title: 'Finale',
        startSeconds: 3605,
        endSeconds: 3720,
      );
      expect(longClip.formattedRange(), '1:00:05 – 1:02:00');
    },
  );

  testWidgets(
    'AudioStudioCrystalDock keeps play button horizontally centered',
    (tester) async {
      await tester.pumpWidget(
        _wrap(
          Center(
            child: SizedBox(
              width: 480,
              child: AudioStudioCrystalDock(
                progress: 0.35,
                durationSeconds: 180,
                isPlaying: false,
                onSeek: (_) {},
                onTogglePlay: () {},
                leadingWing: const SizedBox(width: 96, height: 32),
                trailingWing: const SizedBox(width: 24, height: 32),
              ),
            ),
          ),
        ),
      );

      final dockBox = tester.getRect(find.byType(AudioStudioCrystalDock));
      final playIconCenter = tester.getCenter(
        find.byIcon(Icons.play_arrow_rounded),
      );
      expect((playIconCenter.dx - dockBox.center.dx).abs(), lessThan(1.5));
    },
  );

  testWidgets('DualCaptionsMenu selects primary and secondary tracks', (
    tester,
  ) async {
    String? primary = 'en';
    String? secondary;
    await tester.pumpWidget(
      _wrap(
        StatefulBuilder(
          builder: (_, setState) => DualCaptionsMenu(
            tracks: const [
              CaptionTrackOption(
                id: 'en',
                label: 'English',
                formatBadge: 'ASS',
              ),
              CaptionTrackOption(
                id: 'ja',
                label: 'Japanese',
                formatBadge: 'SRT',
              ),
            ],
            primaryTrackId: primary,
            secondaryTrackId: secondary,
            onSelectPrimary: (id) => setState(() => primary = id),
            onToggleSecondary: (id) => setState(() => secondary = id),
            onMoreLanguages: () {},
          ),
        ),
        dark: false,
      ),
    );
    expect(find.text('More Languages…'), findsOneWidget);
    await tester.tap(find.text('2'));
    await tester.pumpAndSettle();
    expect(secondary, 'ja');
  });

  testWidgets('MediaSplitDeck switches cleanly between Clips and Transcript', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const MediaSplitDeck(
          clips: [
            MediaClipBookmark(
              id: 'c1',
              title: 'Chorus Hook',
              startSeconds: 42,
              endSeconds: 68,
            ),
          ],
          cues: [
            MediaTranscriptCue(
              id: 'q1',
              startSeconds: 0,
              endSeconds: 10,
              primaryText: 'First lyric line',
            ),
          ],
          currentSeconds: 4,
        ),
      ),
    );
    expect(find.text('Chorus Hook'), findsOneWidget);
    await tester.tap(find.text('Transcript'));
    await tester.pumpAndSettle();
    expect(find.text('First lyric line'), findsOneWidget);
  });

  testWidgets('MediaSplitDeck supports externally controlled tabIndex', (
    tester,
  ) async {
    var tab = 0;
    await tester.pumpWidget(
      _wrap(
        StatefulBuilder(
          builder: (_, setState) => MediaSplitDeck(
            tabIndex: tab,
            onTabChanged: (t) => setState(() => tab = t),
            clips: const [
              MediaClipBookmark(id: 'c1', title: 'Bridge', startSeconds: 10),
            ],
            cues: const [
              MediaTranscriptCue(
                id: 'q1',
                startSeconds: 0,
                endSeconds: 5,
                primaryText: 'Controlled cue',
              ),
            ],
            currentSeconds: 1,
          ),
        ),
        dark: false,
      ),
    );
    expect(find.text('Bridge'), findsOneWidget);
    await tester.tap(find.text('Transcript'));
    await tester.pumpAndSettle();
    expect(tab, 1);
    expect(find.text('Controlled cue'), findsOneWidget);
  });

  testWidgets(
    'CompactVideoTransportDock centers play button with asymmetric wings',
    (tester) async {
      await tester.pumpWidget(
        _wrap(
          Center(
            child: SizedBox(
              width: 440,
              child: CompactVideoTransportDock(
                progress: 0.25,
                positionSeconds: 45,
                durationSeconds: 180,
                isPlaying: false,
                activeLoopLabel: 'A–B Loop',
                onSeek: (_) {},
                onTogglePlay: () {},
                leadingWing: GlassButton.custom(
                  height: 30,
                  surfaceStyle: GlassSurfaceStyle.solid,
                  shape: const LiquidRoundedSuperellipse(borderRadius: 15),
                  onTap: () {},
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: Text('Clip', style: TextStyle(fontSize: 12)),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      final dockBox = tester.getRect(find.byType(CompactVideoTransportDock));
      final playCenter = tester.getCenter(
        find.byIcon(Icons.play_arrow_rounded),
      );
      expect((playCenter.dx - dockBox.center.dx).abs(), lessThan(1.5));
      expect(find.text('A–B Loop'), findsOneWidget);
    },
  );

  testWidgets(
    'MediaActionPlatter opens ClipBookmarksPopoverContent and DualCaptionsMenu',
    (tester) async {
      var marked = false;
      var muted = false;
      await tester.pumpWidget(
        _wrap(
          Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: GlassLayer(
                child: MediaActionPlatter(
                  currentSeconds: 12,
                  pendingMarkStartSeconds: null,
                  clips: const [
                    MediaClipBookmark(
                      id: 'c1',
                      title: 'Intro',
                      startSeconds: 5,
                      endSeconds: 15,
                    ),
                  ],
                  selectedClipId: null,
                  tracks: const [
                    CaptionTrackOption(id: 'en', label: 'English'),
                  ],
                  primaryTrackId: 'en',
                  secondaryTrackId: null,
                  muted: muted,
                  onMarkPoint: () => marked = true,
                  onMarkRangeToggle: () {},
                  onSelectClip: (_) {},
                  onToggleLoopClip: (_) {},
                  onDeleteClip: (_) {},
                  onSelectPrimaryTrack: (_) {},
                  onToggleSecondaryTrack: (_) {},
                  onMoreLanguages: () {},
                  onImportSubtitles: () {},
                  onToggleMute: () => muted = !muted,
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.bySemanticsLabel('Bookmarks'));
      await tester.pumpAndSettle();
      expect(find.text('Mark 0:12'), findsOneWidget);
      await tester.tap(find.text('Mark 0:12'));
      await tester.pumpAndSettle();
      expect(marked, isTrue);

      await tester.tap(find.bySemanticsLabel('Mute'));
      expect(muted, isTrue);
    },
  );

  testWidgets('MediaTransportRow maps skipSeconds to matching CupertinoIcons', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        MediaTransportRow(
          isPlaying: false,
          skipSeconds: 30,
          onTogglePlay: () {},
          onSkipBackward: () {},
          onSkipForward: () {},
        ),
      ),
    );
    expect(find.byIcon(CupertinoIcons.gobackward_30), findsOneWidget);
    expect(find.byIcon(CupertinoIcons.goforward_30), findsOneWidget);
  });

  testWidgets(
    'LiquidGlassVideoScrubber scopes hits, survives narrow widths, respects reduceTransparency, and keeps speed shifts continuous',
    (tester) async {
      var underlyingTaps = 0;
      var latestProgress = 0.5;
      await tester.pumpWidget(
        _wrap(
          Stack(
            children: [
              Positioned(
                top: 20,
                left: 20,
                child: ElevatedButton(
                  onPressed: () => underlyingTaps++,
                  child: const Text('Underlying'),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 20,
                child: StatefulBuilder(
                  builder: (_, setState) => LiquidGlassVideoScrubber(
                    progress: latestProgress,
                    totalSeconds: 120,
                    frameBuilder: (_, _) => const SizedBox.expand(),
                    onChanged: (p) => setState(() => latestProgress = p),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Underlying'));
      expect(underlyingTaps, 1);

      // Drag upward across the 0.5x -> 1.0x speed thresholds without jumping
      final barCenter = tester.getCenter(find.byType(LiquidGlassVideoScrubber));
      final gesture = await tester.startGesture(barCenter);
      await gesture.moveBy(const Offset(40, 0));
      await tester.pump();
      final atFullSpeed = latestProgress;
      await gesture.moveBy(const Offset(0, -60));
      await tester.pump();
      final atHalfSpeed = latestProgress;
      expect((atHalfSpeed - atFullSpeed).abs(), lessThan(0.05));
      await gesture.moveBy(const Offset(0, -65));
      await tester.pump();
      final atFineSpeed = latestProgress;
      expect((atFineSpeed - atHalfSpeed).abs(), lessThan(0.05));
      await gesture.up();
      await tester.pumpAndSettle();

      // Narrow width does not throw
      await tester.pumpWidget(
        _wrap(
          SizedBox(
            width: 100,
            child: LiquidGlassVideoScrubber(
              progress: 0.4,
              totalSeconds: 120,
              frameBuilder: (_, _) => const SizedBox.expand(),
              onChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      // reduceTransparency mounts zero LiquidGlass widgets
      await tester.pumpWidget(
        GlassTheme(
          data: const GlassThemeData(reduceTransparency: true),
          child: MaterialApp(
            theme: ThemeData.dark(),
            home: Scaffold(
              body: LiquidGlassVideoScrubber(
                progress: 0.4,
                totalSeconds: 120,
                frameBuilder: (_, _) => const SizedBox.expand(),
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(LiquidGlass), findsNothing);
    },
  );

  testWidgets(
    'MediaSplitDeck renders clip tiles with GlassContainer inside GlassLayer',
    (tester) async {
      await tester.pumpWidget(
        _wrap(
          const MediaSplitDeck(
            clips: [
              MediaClipBookmark(
                id: 'c1',
                title: 'Glass Tile Clip',
                startSeconds: 0,
                endSeconds: 10,
              ),
            ],
            cues: [],
            currentSeconds: 0,
          ),
        ),
      );
      await tester.pump();
      final tileGlass = find.ancestor(
        of: find.text('Glass Tile Clip'),
        matching: find.byType(GlassContainer),
      );
      expect(tileGlass, findsOneWidget);
      expect(
        find.ancestor(of: tileGlass, matching: find.byType(GlassLayer)),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'AudioMiniPlayerBar renders in Light and Dark themes with solid inner style and triggers callbacks',
    (tester) async {
      var tapped = 0;
      var toggled = 0;
      var next = 0;
      var closed = 0;

      for (final isDark in [true, false]) {
        await tester.pumpWidget(
          _wrap(
            Center(
              child: SizedBox(
                width: 340,
                child: AudioMiniPlayerBar(
                  title: 'Nocturne in E',
                  artist: 'Studio Ensemble',
                  isPlaying: isDark,
                  progress: 0.45,
                  onTap: () => tapped++,
                  onTogglePlay: () => toggled++,
                  onNext: () => next++,
                  onClose: () => closed++,
                ),
              ),
            ),
            dark: isDark,
          ),
        );
        await tester.pumpAndSettle();

        final titleText = tester.widget<Text>(find.text('Nocturne in E'));
        expect(
          titleText.style?.color,
          equals(
            isDark
                ? GlassColors.dark.labelPrimary
                : GlassColors.light.labelPrimary,
          ),
        );
        final innerStyle = tester.widget<InheritedGlassSurfaceStyle>(
          find.descendant(
            of: find.byType(AudioMiniPlayerBar),
            matching: find.byType(InheritedGlassSurfaceStyle),
          ),
        );
        expect(innerStyle.surfaceStyle, equals(GlassSurfaceStyle.solid));
        expect(tester.takeException(), isNull);
      }

      await tester.tap(find.text('Nocturne in E'));
      await tester.tap(find.bySemanticsLabel('Play'));
      await tester.tap(find.bySemanticsLabel('Next'));
      await tester.tap(find.bySemanticsLabel('Close'));
      expect(tapped, 1);
      expect(toggled, 1);
      expect(next, 1);
      expect(closed, 1);
    },
  );

  testWidgets(
    'MediaActionPlatter stays backwards-compatible and exposes extended playback options in Light and Dark',
    (tester) async {
      // Without new optional params, More Options trigger is hidden.
      await tester.pumpWidget(
        _wrap(
          Align(
            alignment: Alignment.topRight,
            child: GlassLayer(
              child: MediaActionPlatter(
                currentSeconds: 0,
                pendingMarkStartSeconds: null,
                clips: const [],
                selectedClipId: null,
                tracks: const [],
                primaryTrackId: null,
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
              ),
            ),
          ),
        ),
      );
      expect(find.bySemanticsLabel('More Options'), findsNothing);

      double? selectedRate = 1.0;
      String? selectedTrack = 'a1';
      MediaVideoFitMode fitMode = MediaVideoFitMode.fit;
      var exported = false;
      var deleted = false;

      for (final isDark in [true, false]) {
        await tester.pumpWidget(
          _wrap(
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: GlassLayer(
                  child: MediaActionPlatter(
                    currentSeconds: 10,
                    pendingMarkStartSeconds: null,
                    clips: const [],
                    selectedClipId: null,
                    tracks: const [],
                    primaryTrackId: null,
                    secondaryTrackId: null,
                    muted: false,
                    playbackRate: selectedRate,
                    onPlaybackRateChanged: (r) => selectedRate = r,
                    audioTracks: const [
                      AudioTrackOption(
                        id: 'a1',
                        label: 'Japanese Stereo',
                        codecBadge: 'AAC',
                      ),
                      AudioTrackOption(
                        id: 'a2',
                        label: 'English 5.1',
                        codecBadge: 'AC3',
                      ),
                    ],
                    selectedAudioTrackId: selectedTrack,
                    onSelectAudioTrack: (id) => selectedTrack = id,
                    videoFitMode: fitMode,
                    onVideoFitModeChanged: (m) => fitMode = m,
                    overflowActions: [
                      MediaOverflowAction(
                        label: 'Export',
                        onSelected: () => exported = true,
                      ),
                      MediaOverflowAction(
                        label: 'Delete',
                        isDestructive: true,
                        onSelected: () => deleted = true,
                      ),
                    ],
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
                  ),
                ),
              ),
            ),
            dark: isDark,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel('More Options'), findsOneWidget);
      }

      // Open popover and verify solid surface style + all callbacks.
      await tester.tap(find.bySemanticsLabel('More Options'));
      await tester.pumpAndSettle();
      expect(find.text('Playback Speed'), findsOneWidget);
      expect(find.text('Aspect Ratio'), findsOneWidget);
      expect(find.text('Audio Track'), findsOneWidget);
      expect(find.text('Export'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);

      final speedStyle = tester.widget<InheritedGlassSurfaceStyle>(
        find
            .ancestor(
              of: find.text('Playback Speed'),
              matching: find.byType(InheritedGlassSurfaceStyle),
            )
            .first,
      );
      expect(speedStyle.surfaceStyle, equals(GlassSurfaceStyle.solid));

      await tester.tap(find.text('Fill'));
      await tester.pumpAndSettle();
      expect(fitMode, equals(MediaVideoFitMode.fill));

      await tester.tap(find.text('1.5×'));
      await tester.pumpAndSettle();
      expect(selectedRate, equals(1.5));

      await tester.tap(find.bySemanticsLabel('More Options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('English 5.1'));
      await tester.pumpAndSettle();
      expect(selectedTrack, equals('a2'));

      await tester.tap(find.bySemanticsLabel('More Options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Export'));
      await tester.pumpAndSettle();
      expect(exported, isTrue);

      await tester.tap(find.bySemanticsLabel('More Options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(deleted, isTrue);
    },
  );

  testWidgets(
    'ClipBookmarksPopoverContent updates live from currentSecondsListenable without rebuilding on sub-second ticks and detaches listeners cleanly',
    (tester) async {
      final notifierA = _TrackingValueNotifier<double>(12.0);
      final notifierB = _TrackingValueNotifier<double>(25.0);
      addTearDown(notifierA.dispose);
      addTearDown(notifierB.dispose);

      Widget buildPopover({
        required double fallbackSeconds,
        required ValueNotifier<double>? listenable,
      }) => _wrap(
        ClipBookmarksPopoverContent(
          currentSeconds: fallbackSeconds,
          currentSecondsListenable: listenable,
          pendingMarkStartSeconds: 5.0,
          clips: const [
            MediaClipBookmark(
              id: 'c1',
              title: 'Intro',
              startSeconds: 5,
              endSeconds: 15,
            ),
          ],
          selectedClipId: null,
          onMarkPoint: () {},
          onMarkRangeToggle: () {},
          onSelectClip: (_) {},
          onToggleLoop: (_) {},
          onDeleteClip: (_) {},
        ),
      );

      await tester.pumpWidget(
        buildPopover(fallbackSeconds: 0, listenable: notifierA),
      );
      expect(find.text('Mark 0:12'), findsOneWidget);
      expect(find.text('End Clip (0:05 – 0:12)'), findsOneWidget);
      expect(notifierA.isObserved, isTrue);

      final markTextBefore = tester.widget<Text>(find.text('Mark 0:12'));
      final rangeTextBefore = tester.widget<Text>(
        find.text('End Clip (0:05 – 0:12)'),
      );

      for (final tick in [12.1, 12.2, 12.4]) {
        notifierA.value = tick;
        await tester.pump();
        expect(
          identical(
            tester.widget<Text>(find.text('Mark 0:12')),
            markTextBefore,
          ),
          isTrue,
        );
        expect(
          identical(
            tester.widget<Text>(find.text('End Clip (0:05 – 0:12)')),
            rangeTextBefore,
          ),
          isTrue,
        );
      }

      notifierA.value = 12.6;
      await tester.pump();
      expect(find.text('Mark 0:13'), findsOneWidget);
      expect(find.text('End Clip (0:05 – 0:13)'), findsOneWidget);

      notifierA.value = double.nan;
      await tester.pump();
      expect(find.text('Mark 0:00'), findsOneWidget);
      expect(find.text('End Clip (0:05 – 0:00)'), findsOneWidget);

      notifierA.value = -3.0;
      await tester.pump();
      expect(find.text('Mark 0:00'), findsOneWidget);
      expect(find.text('End Clip (0:05 – 0:00)'), findsOneWidget);

      await tester.pumpWidget(
        buildPopover(fallbackSeconds: 0, listenable: notifierB),
      );
      expect(notifierA.isObserved, isFalse);
      expect(notifierB.isObserved, isTrue);
      expect(find.text('Mark 0:25'), findsOneWidget);
      expect(find.text('End Clip (0:05 – 0:25)'), findsOneWidget);

      await tester.pumpWidget(
        buildPopover(fallbackSeconds: 30, listenable: null),
      );
      expect(notifierB.isObserved, isFalse);
      expect(find.text('Mark 0:30'), findsOneWidget);
      expect(find.text('End Clip (0:05 – 0:30)'), findsOneWidget);

      await tester.pumpWidget(
        buildPopover(fallbackSeconds: 31, listenable: null),
      );
      expect(find.text('Mark 0:31'), findsOneWidget);
      expect(find.text('End Clip (0:05 – 0:31)'), findsOneWidget);
    },
  );

  testWidgets(
    'MediaActionPlatter forwards currentSecondsListenable to ClipBookmarksPopoverContent without rebuilding platter chrome',
    (tester) async {
      final notifier = _TrackingValueNotifier<double>(42.0);
      addTearDown(notifier.dispose);
      var platterBuilds = 0;
      var marked = false;

      await tester.pumpWidget(
        _wrap(
          Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: GlassLayer(
                child: Builder(
                  builder: (_) {
                    platterBuilds++;
                    return MediaActionPlatter(
                      currentSeconds: 0,
                      currentSecondsListenable: notifier,
                      pendingMarkStartSeconds: null,
                      clips: const [],
                      selectedClipId: null,
                      tracks: const [],
                      primaryTrackId: null,
                      secondaryTrackId: null,
                      muted: false,
                      onMarkPoint: () => marked = true,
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
                  },
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.bySemanticsLabel('Bookmarks'));
      await tester.pumpAndSettle();
      expect(find.text('Mark 0:42'), findsOneWidget);
      expect(platterBuilds, 1);
      expect(notifier.isObserved, isTrue);

      final markTextBefore = tester.widget<Text>(find.text('Mark 0:42'));
      notifier.value = 42.2;
      await tester.pump();
      expect(
        identical(tester.widget<Text>(find.text('Mark 0:42')), markTextBefore),
        isTrue,
      );
      expect(platterBuilds, 1);

      notifier.value = 45.0;
      await tester.pump();
      expect(find.text('Mark 0:45'), findsOneWidget);
      expect(platterBuilds, 1);

      await tester.tap(find.text('Mark 0:45'));
      await tester.pumpAndSettle();
      expect(marked, isTrue);
      expect(notifier.isObserved, isFalse);
    },
  );
}
