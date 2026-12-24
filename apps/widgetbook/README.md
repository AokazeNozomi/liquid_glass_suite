# Liquid Glass catalog

The catalog runs the four workspace packages against local sample data. Use the sidebar to select a component, then change the viewport, theme, text scale, background or accessibility settings. Try Materials → GlassContainer → Playground for optical profiles, Controls → GlassSwitch for state changes and Motion → GlassMorphContainer for expansion.

## Run locally

From this directory, run the following commands with the Flutter version pinned in CI.

```sh
flutter pub get
dart run build_runner build
flutter test
flutter run -d macos --enable-flutter-gpu
```

Use an iPhone device identifier in place of macos for hardware testing. Use `flutter run -d chrome` for the web fallback. The stage footer reports fallback or native shader capability. Native capability alone cannot confirm that all GPU resources loaded. Check the renderer logs before assessing refraction. The Web build uses FakeGlass.

## Add a case

Add a top-level annotated builder to the relevant domain file. Use a stable path, component type and case name. Keep sample inputs local and deterministic. Regenerate and commit the directory file. The catalog tests open each generated preview in light and dark appearances. Existing package tests own detailed callback behavior.

Cloud takes light and dark snapshots of included cases. Mark gesture-only cases, transient presentations and tuning playgrounds with `cloudExclude: true`. The GitHub workflow generates metadata even when the committed catalog is current. It uploads main and same-repository PR heads using the repository secret. Fork and Dependabot PRs run without the key.

## M1 baseline

The initial catalog covers 63 exported widget types across 67 cases. Of those, 55 cases are eligible for the two Cloud configurations. The generated directory is the inventory. Renderer dependency exports and nonvisual models are outside this count.

- The spectrum, grid, paper and ink backgrounds make edge behavior easier to compare. Cloud uses the spectrum default.
- The suite currently treats high contrast as reduced transparency. The accessibility addon preserves that behavior and offers motion reduction, bold text and right-to-left overrides. Independent transparency support is planned in M3.
- Media and reader cases use synthetic data. Controls without an underlying service use inert callbacks. No files, playback or network access are required.
- Preview tests check mounting, layout and cleanup. Cloud captures fallback appearance. Neither establishes native optical fidelity, touch latency or haptic equivalence. The [roadmap](../../docs/liquid-glass-roadmap.md) covers those checks.
