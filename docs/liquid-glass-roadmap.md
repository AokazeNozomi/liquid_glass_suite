# Liquid Glass port roadmap

Canonical parity target: **iOS 27.2** on iPhone, extending to iPadOS 27.2 and macOS 27, with documented fallback behavior on web, Android, and other Flutter platforms. Verify each dimension against the same Apple OS build and device, keeping unmeasured differences visible.

`liquid_glass_suite` is the Cupertino/widgets-based Apple Liquid Glass design system (zero runtime `material_ui` dependency). `adaptive_fold_kit`, `liquid_glass_media`, and `manga_reader_kit` are downstream kits built on its verified shared primitives.

## Completed baseline

### M0 — Catalog and publication

Private Flutter workspace application (`apps/widgetbook`) consuming all four packages, with generated navigation, deterministic web and native targets, and GitHub Actions CI/Cloud publication (baseline PR #1, PR visual comparison PR #2). Fork and Dependabot builds run without upload credentials. Web snapshots cover `FakeGlass` only; native Flutter GPU rendering is verified separately.

### M1 — Inventory and regression coverage

63 exported widget types across 67 use cases (55 included in Light and Dark Cloud configurations; gesture-only demos, transient presentations, and tuning playgrounds excluded). Includes deterministic local fixtures, backdrop selector, viewport/text scaling, and automated preview rendering tests.

## Pass 1 — Core architecture and optics foundations

### M2 — Shared foundations

- Enable `FLTEnableFlutterGPU`, `FLTEnableImpeller`, and `FLTEnableWideGamut` (plus iOS `wantsExtendedDynamicRangeContent`) on `apps/widgetbook` native runners and report truthful runtime backend status via `GlassRuntime`.
- Align `GlassPresets` and `GlassThemeData` with `liquid_glass_renderer` fitted iOS 27 curves (`regular`, true Apple `clear`, `tintAmount` Clear↔Tinted slider, floor-eligible frost, `0` default dispersion, optional `brightness`).
- Separate `reduceTransparency` (degrades to opaque shader-free surfaces with zero blur, not `FakeGlass`), `highContrast` (stronger borders and contour), and `reduceMotion` (honors both `MediaQueryData.reduceMotion` and `MediaQueryData.disableAnimations`).
- Remove `material_ui` from `liquid_glass_suite` runtime dependencies in favor of `cupertino_ui` and `cupertino_icons`; verify compatibility in both `CupertinoApp` and `MaterialApp`.
- Curate the `liquid_glass_renderer` re-export in `liquid_glass_suite.dart` (`show` clause hiding internal, debug, and experimental symbols).
- Introduce injectable semantic feedback (`GlassFeedback`, `PlatformGlassFeedback`, `NoopGlassFeedback`, `RecordingGlassFeedback`) and remove hardcoded `HapticFeedback.*` calls from `liquid_glass_suite`.
- Extract shared `GlassLensThumb` (with `LiquidGlassCapture`) for `GlassSwitch`, `GlassSlider`, and `GlassSegmentedControl`, adding slider edge rubber-band stretch and endpoint boundary feedback.
- Unify anchored overlay lifecycle (anchor measurement, idempotent disposal, Escape handling, focus capture/restoration) across `GlassMenu`, `GlassPopover`, and `GlassContextMenu`, and render opaque reduced-transparency surfaces across all overlays.

## Pass 2 — Thin native iOS 27.2 reference and vertical parity slices

### M3 — First five benchmark components

Build a minimal local Xcode SwiftUI/UIKit reference app targeting the iOS 27.2 Simulator covering `GlassButton`, `GlassSwitch`, `GlassSlider`, `GlassContextMenu`, and the new floating `GlassTabBar`, plus lightweight deterministic capture scripts. Store large recordings outside Git. Measure optical geometry, refraction, rim highlights, contrast, motion trajectories, input latency, and frame pacing separately, and validate haptic feel on physical hardware before expanding coverage.

### M4 — Navigation and chrome

Implement `GlassTabBar` (scroll-minimize and search morph), `GlassNavigationBar`, `GlassToolbar`, large titles, search integration, accessories, sidebars, and split navigation with interactive transitions.

### M5 — Presentations and overlays

Complete `GlassModalSheet` detents and scroll handoff, menus/submenus, context menu previews, dialogs, popovers, and inspectors with keyboard avoidance and focus recovery.

### M6 — Controls, inputs, typography, and symbols

Complete control sizes and roles, SF/Dynamic Type typography tokens, text editing, pickers, lists, forms, progress, and status components across keyboard, pointer, right-to-left, and VoiceOver scenarios.

### M7 — Platform adaptations and downstream kit migration

Adapt iPadOS 27.2 and macOS 27 behavior, document fallback platforms, and migrate `adaptive_fold_kit`, `liquid_glass_media`, and `manga_reader_kit` (including replacing hardcoded `LiquidGlassSettings` in `video_scrubber.dart` and `book_leaf_chrome.dart`) onto verified shared primitives.

## Pass 3 — Release gates

### M8 — Automated verification gates

Enforce workspace tests, catalog generation checks, Cloud visual regression, iOS 27.2 Simulator optical and motion comparisons, gesture and accessibility tests, profile-mode frame budgets, and public API compatibility as each capability lands.

### M9 — Stable release and parity matrix

Publish a coverage inventory distinguishing Apple counterparts from suite extensions, measured deviations by OS and platform, migration guidance, and the stable catalog. Only claim parity for measured scenarios.
