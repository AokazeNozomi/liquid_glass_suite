import 'package:flutter/services.dart';

/// Semantic tactile feedback events emitted by Liquid Glass components.
enum GlassFeedbackKind {
  /// Discrete selection change (e.g. segmented control tick or menu drag hover).
  selection,

  /// Binary state toggle (e.g. switch activation).
  toggle,

  /// Subtle impact (e.g. press-and-hold menu opening).
  impactLight,

  /// Stronger impact (e.g. context menu lift).
  impactMedium,

  /// Reaching the start or end limit of a continuous control.
  boundary,
}

/// Injectable adapter mapping semantic [GlassFeedbackKind] events to platform
/// haptics or test doubles.
abstract interface class GlassFeedback {
  const GlassFeedback();

  /// Triggers semantic feedback for [kind].
  void trigger(GlassFeedbackKind kind);
}

/// Default adapter delegating to Flutter's [HapticFeedback] APIs.
final class PlatformGlassFeedback implements GlassFeedback {
  const PlatformGlassFeedback();

  @override
  void trigger(GlassFeedbackKind kind) {
    switch (kind) {
      case GlassFeedbackKind.selection:
        HapticFeedback.selectionClick();
      case GlassFeedbackKind.toggle:
      case GlassFeedbackKind.impactLight:
      case GlassFeedbackKind.boundary:
        HapticFeedback.lightImpact();
      case GlassFeedbackKind.impactMedium:
        HapticFeedback.mediumImpact();
    }
  }
}

/// Silent feedback adapter that discards all events.
final class NoopGlassFeedback implements GlassFeedback {
  const NoopGlassFeedback();

  @override
  void trigger(GlassFeedbackKind kind) {}
}

/// Test adapter recording emitted [GlassFeedbackKind] events in order.
final class RecordingGlassFeedback implements GlassFeedback {
  /// Events recorded since creation or the last [clear] call.
  final List<GlassFeedbackKind> events = <GlassFeedbackKind>[];

  @override
  void trigger(GlassFeedbackKind kind) {
    events.add(kind);
  }

  /// Removes all recorded events.
  void clear() => events.clear();
}
