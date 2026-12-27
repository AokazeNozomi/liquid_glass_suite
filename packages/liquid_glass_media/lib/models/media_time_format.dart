/// Shared timestamp formatter (`m:ss` under 1 hour, `h:mm:ss` at/above 1 hour)
/// used across video scrubbers, audio crystal docks, clip bookmarks, and decks.
abstract final class MediaTimeFormat {
  static String format(num totalSeconds) {
    final safe = totalSeconds.isFinite && totalSeconds > 0
        ? totalSeconds.round()
        : 0;
    final hours = safe ~/ 3600;
    final minutes = (safe % 3600) ~/ 60;
    final seconds = safe % 60;
    final paddedSeconds = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      final paddedMinutes = minutes.toString().padLeft(2, '0');
      return '$hours:$paddedMinutes:$paddedSeconds';
    }
    return '$minutes:$paddedSeconds';
  }

  static String formatDuration(Duration duration) => format(duration.inSeconds);

  static String formatRange(num startSeconds, [num? endSeconds]) {
    final start = format(startSeconds.round());
    if (endSeconds != null && endSeconds > startSeconds) {
      return '$start – ${format(endSeconds.round())}';
    }
    return start;
  }
}
