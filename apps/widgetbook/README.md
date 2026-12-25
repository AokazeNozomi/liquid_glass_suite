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

Add a top-level annotated builder to the relevant domain file. Use a stable path, component type and case name. Keep sample inputs local and deterministic, and use private `StatefulWidget`s instead of `StatefulBuilder` closures for interactive state so addon changes do not reset state. Wrap full-screen chrome/sheets in `CatalogFullBleed` to opt out of the stage's `800pt` max width. Regenerate and commit the directory file.

Cloud takes light and dark snapshots of included cases. Mark gesture-only cases, transient presentations and tuning playgrounds with `cloudExclude: true`. The GitHub workflow generates metadata even when the committed catalog is current. It uploads main and same-repository PR heads using the repository secret. Fork and Dependabot PRs run without the key.

## M1 baseline

The initial catalog covers 63 exported widget types across 67 cases. Of those, 55 cases are eligible for the two Cloud configurations. The generated directory is the inventory. Renderer dependency exports and nonvisual models are outside this count.

- The spectrum, grid, paper and ink backgrounds make edge behavior easier to compare. Cloud uses the spectrum default.
- Reduce Transparency, High Contrast, Reduce Motion, Bold Text, and Right to Left are independently configurable in the Accessibility addon.
- Media and reader cases use synthetic data. Controls without an underlying service use inert callbacks. No files, playback or network access are required.
- Preview tests check mounting, layout and cleanup. Cloud captures fallback appearance. Neither establishes native optical fidelity, touch latency or haptic equivalence. The [roadmap](../../docs/liquid-glass-roadmap.md) covers those checks.
