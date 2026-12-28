# Liquid Glass port roadmap

Canonical parity target: **iOS 27.2** on iPhone, extending to iPadOS 27.2 and macOS 27, with documented fallback behavior on web, Android, and other Flutter platforms. Verify each dimension against the same Apple OS build and device, keeping unmeasured differences visible.

`liquid_glass_suite` is the Cupertino/widgets-based Apple Liquid Glass design system (zero runtime `material_ui` dependency). `adaptive_fold_kit`, `liquid_glass_media`, and `manga_reader_kit` are downstream kits built on its verified shared primitives and migrating off runtime `material_ui` in M7.

Workflow convention: **one focused branch and pull request per milestone.**

## Completed baseline

### M0 — Catalog and local visual regression pipeline

Private Flutter workspace application (`apps/widgetbook`) consuming all four packages, with generated navigation, deterministic web and native runners, and GitHub Actions CI. Replaced Widgetbook Cloud with two complementary local-first validation layers:

- **Deterministic CI goldens** (`apps/widgetbook/test/golden_test.dart` with cross-OS tolerant spatial comparator `golden_comparator.dart`, `golden-failures` artifact upload on failure).
- **Local Native · Flutter GPU diff runner** (`tools/visual_review.dart` capturing Impeller / Flutter GPU renders on macOS / iOS Simulator into `.visual_review/` with an offline interactive HTML report).

### M1 — Inventory and regression coverage

Cataloged all exported widget types across Light and Dark themes (gesture-only demos, transient presentations, and tuning playgrounds excluded via `apps/widgetbook/lib/snapshot_manifest.dart`), with deterministic local fixtures, backdrop selector, viewport/text scaling, and automated preview rendering tests.

### M2 — Shared foundations (PR #3, PR #4, PR #5)

- Enabled `FLTEnableFlutterGPU`, `FLTEnableImpeller`, and `FLTEnableWideGamut` (plus iOS `wantsExtendedDynamicRangeContent`) on `apps/widgetbook` native runners and reported truthful runtime backend status via `GlassRuntime`.
- Aligned `GlassPresets` and `GlassThemeData` with `liquid_glass_renderer` fitted iOS 27 curves (`regular`, true Apple `clear`, `tintAmount` Clear↔Tinted slider, floor-eligible frost, `0` default dispersion, optional `brightness`).
- Separated `reduceTransparency` (opaque shader-free surfaces with zero blur), `highContrast` (stronger borders and contour), and `reduceMotion` (honoring both `MediaQueryData.reduceMotion` and `MediaQueryData.disableAnimations`).
- Removed `material_ui` from `liquid_glass_suite` runtime dependencies in favor of `cupertino_ui` and `cupertino_icons`, verified in both `CupertinoApp` and `MaterialApp`.
- Curated the `liquid_glass_renderer` re-export in `liquid_glass_suite.dart` (`show` clause hiding internal, debug, and experimental symbols).
- Introduced injectable semantic feedback (`GlassFeedback`, `PlatformGlassFeedback`, `NoopGlassFeedback`, `RecordingGlassFeedback`) and removed hardcoded `HapticFeedback.*` calls from `liquid_glass_suite`.
- Extracted shared `GlassLensThumb` (with `LiquidGlassCapture`) for `GlassSwitch`, `GlassSlider`, and `GlassSegmentedControl`, adding slider edge rubber-band stretch and endpoint boundary feedback.
- Unified anchored overlay lifecycle (anchor measurement, idempotent disposal, Escape handling, focus capture/restoration) across `GlassMenu`, `GlassPopover`, and `GlassContextMenu`, and completed 3-pass architecture cleanup (PR #4) plus content-viewing enhancements (PR #5: `ZoomableMediaViewport`, interactive `AdaptiveMangaReader`, `AudioMiniPlayerBar`, extended `MediaActionPlatter`).

## Pass 2 — Native iOS 27.2 reference and vertical parity slices

### M3 — First five benchmark components

- Pre-M3 foundation fixes: RTL hit-test/drag/thumb geometry (`GlassSegmentedControl`, `GlassSwitch`, `GlassSlider`), directional insets (`GlassGroupedSection`, `GlassSearchBar`, `GlassContextMenu`), `GlassModalSheet` keyboard avoidance, nullable `GlassThemeData.accentColor`, disabled color dimming (replacing `Opacity` wrappers on `GlassSwitch`/`GlassSlider`), `GlassContainer.visibility`, and automatic `BackdropGroup.of(context)` coalescing on `GlassContainer` / `GlassLayer`.
- Core floating **`GlassTabBar`** (`navigation/glass_tab_bar.dart`) with shared `BackdropGroup`, `GlassLensThumb` drag-to-scrub lens, optional detached trailing action pill, badge support, and full RTL/accessibility coverage.
- Minimal local Xcode reference app defined via **`apps/native_reference/project.yml`** (`xcodegen`) targeting **iOS 27.2 Simulator** (`iPhone 18 Pro`) covering `GlassButton`, `GlassSwitch`, `GlassSlider`, `GlassContextMenu`, and `GlassTabBar` over the four matching Widgetbook backdrops.
- Static optical capture writing native Simulator PNGs to `.visual_review/baseline/` so the existing `tools/visual_review.dart diff` viewer compares native vs Flutter side-by-side / split / overlay / pixel diff with no duplicate report tool.
- Calibrate `GlassPresets`, `GlassLensThumb`, `GlassContextMenu` press-hold lift, and spring physics against real iOS 27.2 output; document measured deltas in `docs/parity-notes-ios27.md`.

### M4 — Navigation and chrome

- Single declarative **`GlassScrollChromeScope`** (hosted by `GlassScrollEdgeEffect`, filtering `axis == Axis.vertical && depth == 0`) driving scroll-edge blur, navigation bar collapse, and tab bar minimization from one source of truth.
- Extend **`GlassTabBar`** with scroll-minimize (`GlassTabBarMinimizeBehavior`), detached search-pill morph into inline `GlassSearchBar` via `LiquidGlassBlendGroup`, and floating `bottomAccessory` slot (e.g., `AudioMiniPlayerBar`).
- Add **`GlassNavigationBar`** (floating leading/trailing glass pills under one `BackdropGroup`, inline + collapsing large title, scroll-edge blur), **`GlassToolbar`** (grouped floating pill clusters), and **`GlassNavigationSplitView` / `GlassSidebar`** (`>= 760pt` floating sidebar collapsing to single-column navigation on compact widths).

### M5 — Presentations and overlays

- Split pure placement geometry into `overlays/glass_overlay_placement.dart`.
- Extract one shared **`GlassMenuList` / `GlassMenuScope`** consumed by both `GlassMenu` and `GlassContextMenu`, then add **`GlassSubmenuItem`** (inline expansion on compact, cascading flyout on wide/pointer), arrow-key navigation, and preview/focus polish in one place.
- Upgrade **`GlassModalSheet`** with multi-detents (`fitted`, `medium`, `large`, custom fraction, `GlassSheetController`), keyboard avoidance, and `DraggableScrollableSheet` (`scrollableBuilder`) for conflict-free scroll → expand → collapse → dismiss handoff.
- Re-resolve **`GlassPopover`** placement when `MediaQuery.viewInsetsOf(context).bottom` changes while open, and add **`GlassInspector`** (floating trailing sidebar on wide widths, automatic `GlassModalSheet` on compact widths).

### M6 — Controls, inputs, typography, and symbols

- Add **`GlassTypography`** (`theme/glass_typography.dart`, SF / Dynamic Type scale, `boldText` promotion, tabular figures) and adopt across core widgets.
- Add **`GlassControlSize`** (`mini`, `small`, `regular`, `large`) and **`GlassButtonRole`** (`normal`, `cancel`, `destructive`) to `GlassButton` and `GlassIconButton`.
- Add **`GlassProgressIndicator`**, **`GlassBadge`**, **`GlassDisclosureGroup`**, and extract **`inputs/glass_picker.dart`** with thin glass-framed wrappers over `CupertinoPicker` and `CupertinoDatePicker`.
- Add focus ring, clear-button mode, and validation state to `GlassTextField`; add optional scope bar to `GlassSearchBar`.
- Complete Dynamic Type (`2.0×`), RTL, `boldText`, `highContrast`, `reduceMotion`, `reduceTransparency`, and VoiceOver semantics verification matrix.

### M7 — Platform adaptations and downstream kit alignment

- Polish **iPadOS 27.2** and **macOS 27** pointer hover highlights (`MouseRegion`), keyboard shortcuts, and focus rings via `GlassControlSize` (no duplicate density token layer); document fallback platforms in `docs/platform-fallbacks.md`.
- Consolidate the remaining duplicated `reduceTransparency` glass/opaque surface branches across overlays, `liquid_glass_media`, and `manga_reader_kit` onto `GlassContainer(visibility: ...)`, and wrap multi-pill media/reader HUDs in a single `BackdropGroup` (using automatic `BackdropGroup.of` detection).
- **Remove runtime `material_ui` dependencies** from `adaptive_fold_kit`, `liquid_glass_media`, and `manga_reader_kit` so all four packages depend strictly on `cupertino_ui`, `cupertino_icons`, and Flutter widgets.
- Split keyboard shortcuts cleanly out of `adaptive_manga_reader.dart`, migrate downstream text styles onto `GlassTypography`, and verify all 5 workspace suites plus macOS / iOS 27.2 / iPadOS 27.2 native GPU captures.

## Pass 3 — Release gates

### M8 — Automated verification gates

Enforce workspace tests, catalog generation checks, deterministic CI goldens, iOS 27.2 Simulator optical and multi-frame motion comparisons, gesture and accessibility tests, profile-mode frame budgets, and public API compatibility as each capability lands.

### M9 — Stable release and parity matrix

Publish a coverage inventory distinguishing Apple counterparts from suite extensions, measured deviations by OS and platform, migration guidance, and the stable catalog. Only claim parity for measured scenarios.
