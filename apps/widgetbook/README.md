# Liquid Glass catalog

The catalog runs the four workspace packages against local sample data. Use the sidebar to select a component, then change the viewport, theme, text scale, background, optical material (`regular`/`clear` and `tintAmount`), or accessibility settings. Try Materials → GlassContainer → Playground for optical profiles, Controls → GlassSwitch for state changes and Motion → GlassMorphContainer for expansion.

## Run locally

From this directory, run the following commands with the Flutter version pinned in CI.

```sh
flutter pub get
dart run build_runner build
flutter test
flutter run -d macos
```

Use an iPhone device identifier in place of `macos` for hardware testing. iOS and macOS Runner plists enable `FLTEnableFlutterGPU`, `FLTEnableImpeller`, and `FLTEnableWideGamut` by default (plus `wantsExtendedDynamicRangeContent` on iOS for HDR glint headroom). Use `flutter run -d chrome` for the web fallback.

The stage footer reports the active state truthfully from `GlassRuntime.precache()`:
- `Native · Flutter GPU` when native GPU shader resources loaded without error.
- `FakeGlass · fallback` on web or when Impeller / Flutter GPU precaching falls back.
- `Opaque · Reduce Transparency` when Reduce Transparency is toggled on (shader-free opaque fills with zero blur).

## Add a case

Add a top-level annotated builder to the relevant domain file. Use a stable path, component type and case name. Keep sample inputs local and deterministic, and use private `StatefulWidget`s instead of `StatefulBuilder` closures for interactive state so addon changes do not reset state. Wrap full-screen chrome/sheets in `CatalogFullBleed` to opt out of the stage's `800pt` max width. Regenerate and commit `lib/main.directories.g.dart`.

## Visual testing (100% local)

Widgetbook Cloud has been replaced with two complementary local workflows (zero snapshot quotas):

1. **Deterministic CI golden tests** (`test/golden_test.dart` using `test/golden_comparator.dart`):
   - Captures Light and Dark PNG baselines for every route not listed in `excludedSnapshotPaths` (`lib/snapshot_manifest.dart`).
   - Run locally and in GitHub Actions via `flutter test`.
   - Refresh baselines after intentional visual changes with `flutter test --update-goldens test/golden_test.dart`.
   - On CI failure, download diff PNGs from the `golden-failures` Actions artifact.
2. **Local native GPU visual diff runner** (`tools/visual_review.dart`):
   - Captures real **Native · Flutter GPU / Impeller** renders (via `integration_test/capture_snapshots_test.dart` and `test_driver/snapshot_driver.dart`) on macOS or an iOS Simulator.
   - From the repository root:
     ```sh
     dart run tools/visual_review.dart baseline -d macos
     dart run tools/visual_review.dart capture  -d macos
     dart run tools/visual_review.dart diff --open
     # Or capture + diff in one command (optionally scoped):
     dart run tools/visual_review.dart run -d macos --filter=readersettings --open
     ```
   - Generates a self-contained offline HTML report at `.visual_review/report.html` with side-by-side, split-curtain, overlay opacity, and amplified pixel-diff modes (`j`/`k` navigate, `d` cycle mode, `v` mark viewed).

## Baseline notes

The generated `lib/main.directories.g.dart` is the component inventory.

- The spectrum, grid, paper and ink backgrounds make edge behavior easier to compare.
- Reduce Transparency, High Contrast, Reduce Motion, Bold Text, and Right to Left are independently configurable in the Accessibility addon.
- Media and reader cases use synthetic data. Controls without an underlying service use inert callbacks. No files, playback or network access are required.
- CI golden tests verify layout and fallback styling; `tools/visual_review.dart` verifies real native GPU / Impeller optical rendering. The [roadmap](../../docs/liquid-glass-roadmap.md) covers touch latency and haptic verification.
