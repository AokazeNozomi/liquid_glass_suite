import 'package:cupertino_ui/cupertino_ui.dart';

import 'media_time_format.dart';

/// Saved audio/video clip or timestamp bookmark.
@immutable
class MediaClipBookmark {
  const MediaClipBookmark({
    required this.id,
    required this.title,
    required this.startSeconds,
    this.endSeconds,
    this.note,
    this.isLooping = false,
  });

  final String id;
  final String title;
  final double startSeconds;
  final double? endSeconds;
  final String? note;
  final bool isLooping;

  bool get isRange => endSeconds != null && endSeconds! > startSeconds;

  String formattedRange() =>
      MediaTimeFormat.formatRange(startSeconds, endSeconds);
}

/// Time-aligned lyric or subtitle cue for synced playback & transcript decks.
@immutable
class MediaTranscriptCue {
  const MediaTranscriptCue({
    required this.id,
    required this.startSeconds,
    required this.endSeconds,
    required this.primaryText,
    this.secondaryText,
  });

  final String id;
  final double startSeconds;
  final double endSeconds;
  final String primaryText;
  final String? secondaryText;

  bool containsTime(double seconds) =>
      seconds >= startSeconds && seconds < endSeconds;
}

/// Subtitle/caption track descriptor for `DualCaptionsMenu`.
@immutable
class CaptionTrackOption {
  const CaptionTrackOption({
    required this.id,
    required this.label,
    this.subtitle,
    this.formatBadge,
    this.isGenerated = false,
  });

  final String id;
  final String label;
  final String? subtitle;
  final String? formatBadge;
  final bool isGenerated;
}

/// Audio stream/track descriptor for `MediaActionPlatter`.
@immutable
class AudioTrackOption {
  const AudioTrackOption({
    required this.id,
    required this.label,
    this.subtitle,
    this.languageCode,
    this.codecBadge,
  });

  final String id;
  final String label;
  final String? subtitle;
  final String? languageCode;
  final String? codecBadge;
}

/// Video viewport scaling preference exposed by `MediaActionPlatter`.
enum MediaVideoFitMode {
  fit('Fit'),
  fill('Fill');

  const MediaVideoFitMode(this.label);
  final String label;
}

/// Optional trailing overflow menu action exposed by `MediaActionPlatter`.
@immutable
class MediaOverflowAction {
  const MediaOverflowAction({
    required this.label,
    required this.onSelected,
    this.icon,
    this.isDestructive = false,
    this.enabled = true,
  });

  final String label;
  final VoidCallback onSelected;
  final Widget? icon;
  final bool isDestructive;
  final bool enabled;
}
