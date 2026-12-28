# Native Reference App (iOS 27.2)

Minimal SwiftUI reference harness generated with [XcodeGen](https://github.com/yonaskolb/XcodeGen) to capture native iOS 27.2 Liquid Glass benchmarks for comparison against `apps/widgetbook` via `tools/visual_review.dart`.

## Generate and Build

```sh
cd apps/native_reference
xcodegen generate
xcodebuild -project NativeReference.xcodeproj \
  -scheme NativeReference \
  -destination 'id=04F056E8-DCE9-49DF-ABA7-2FF5429056E6' \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO \
  build
```

The generated `*.xcodeproj/` and `build/` directories are gitignored; keep `project.yml` and `Sources/` checked in.

## Launch Arguments and Deep Links

Both launch flags (`-scenario`, `-appearance`, `-backdrop`, `-chrome`) and deep links are supported:

```text
lgref://benchmark?scenario=<path>&appearance=<light|dark>&backdrop=<spectrum|grid|paper|ink>&chrome=<0|1>
```

Available scenarios:
- `controls/glassbutton/styles`
- `controls/glassswitch/on`
- `controls/glassslider/volume`
- `presentations/glasscontextmenu/long-press`
- `navigation/glasstabbar/tabs`

Deep-linking resets stateful controls (`Toggle`, `Slider`, `TabView`) to their deterministic initial benchmark state and updates window `overrideUserInterfaceStyle` so UIKit-backed overlays (`.contextMenu`, `TabView`) match `appearance`.

## Visual Diff Workflow

Capture native Simulator PNGs into `.visual_review/baseline/` with `manifest.json`, then capture matching Flutter GPU renders and generate the side-by-side HTML diff report:

```sh
dart run tools/visual_review.dart capture -d 04F056E8-DCE9-49DF-ABA7-2FF5429056E6 --benchmark
dart run tools/visual_review.dart diff --open
```
