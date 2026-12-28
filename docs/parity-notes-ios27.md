# iOS 27.2 Liquid Glass Parity Notes (M3 Benchmark)

Measured optical, geometric, and tonal parity baseline between native SwiftUI iOS 27.2 and `liquid_glass_suite` running on Flutter Impeller / Flutter GPU.

## Reference Environment

| Field | Value |
| --- | --- |
| Apple SDK / Xcode | Xcode `27.2` (`Build 27B52`), `iPhoneSimulator27.2.sdk` |
| Simulator Device | `iPhone 18 Pro` (`04F056E8-DCE9-49DF-ABA7-2FF5429056E6`, `1206 × 2622 @3x`) |
| Native Harness | `apps/native_reference` (`project.yml` via `xcodegen`, `chrome=0`, `backdrop=spectrum`) |
| Flutter Runner | `apps/widgetbook` (`Native · Flutter GPU`, `FLTEnableFlutterGPU`, `FLTEnableImpeller`, `FLTEnableWideGamut`) |
| Native Capture Format | `1206 × 2622`, 8-bit RGBA sRGB PNG (`agent-device screenshot --pixel-density 3 --normalize-status-bar`) |
| Flutter Capture Format | `1206 × 2622`, 16-bit RGBA wide-gamut PNG (`IntegrationTestWidgetsFlutterBinding.takeScreenshot` streamed via `snapshotFiles`) |
| Diff Tooling | `dart run tools/visual_review.dart diff` (`.visual_review/report.html`) + CoreGraphics sRGB sampling (`y ∈ [180, 2502)`) |

## Before vs. After Calibration Metrics

All percentages measure pixels with `max(|ΔR|, |ΔG|, |ΔB|) > 15` (sRGB 8-bit normalized via CoreGraphics) across the content region (`y = 180..2502`, sampled every `2px`).

| Scenario | Before `diff>15%` | Before `meanCh` | After `diff>15%` | After `meanCh` | Key Geometry Match (`logical pt @3x`) |
| --- | ---: | ---: | ---: | ---: | --- |
| `controls/glassbutton/styles` Light | `4.58%` | `8.6` | **`4.00%`** | **`8.4`** | Native `326.3 × 35.7` vs Flutter `352.7 × 44.7` (see M6 gap) |
| `controls/glassbutton/styles` Dark | `6.31%` | `8.4` | **`4.75%`** | **`8.1`** | Prominent blue Dark: Native `#25CBFF` vs Flutter `#35C0F2` (Light: `#0073DC` vs `#25B9F9`) |
| `controls/glassswitch/on` Light | `0.61%` | `6.2` | `0.63%` | `6.2` | Native `63.0 × 28.0` vs Flutter `63.3 × 28.0` (thumb `37.0pt`) |
| `controls/glassswitch/on` Dark | `0.63%` | `6.2` | `0.63%` | `6.2` | Track green Light `#34C759`, Dark `#30D158` |
| `controls/glassslider/volume` Light | `1.27%` | `6.5` | **`1.25%`** | `6.5` | Native `300.0 × 24.0` vs Flutter `300.0 × 24.7` (thumb `37.0 × 24.0pt`) |
| `controls/glassslider/volume` Dark | `0.87%` | `6.5` | **`0.86%`** | `6.5` | Active blue Dark `#0091FF`, Light `#0088FF` |
| `presentations/glasscontextmenu/long-press` Light | `95.03%` | `25.6` | **`15.18%`** | **`10.2`** | Native card `250.0 × 146.0pt`; preview unclipped and centered |
| `presentations/glasscontextmenu/long-press` Dark | `98.51%` | `86.2` | **`5.56%`** | **`6.1`** | Full open settle, zero overlap with lifted preview |
| `navigation/glasstabbar/tabs` Light | `3.59%` | `8.7` | **`0.95%`** | **`7.0`** | Native `y=790.7 h=62.7` vs Flutter `y=790.7 h=62.7`; bar `#FCBCC0`/`#FBB3B4`, active `#F0AD99`/`#E6B29B` |
| `navigation/glasstabbar/tabs` Dark | `6.23%` | `7.6` | **`4.63%`** | **`6.9`** | Bar `#C88084`/`#B67071`, active `#B5644E`/`#996452` |

> Baseline background offset across `spectrum` captures is `~2` channels (`N=(56,109,155)` vs `F=(58,108,153)` at `(50, 300)`) due to CoreGraphics wide-gamut 16-bit → 8-bit sRGB tone quantization vs SwiftUI's 8-bit sRGB output.

## Calibrations Applied in M3

1. **`GlassColors` (`packages/liquid_glass_suite/lib/theme/glass_colors.dart`):**
   - Light `accent` / `accentLink`: `#007AFF` → **`#0088FF`** (sampled from native iOS 27.2 `Slider`).
   - Dark `accent`: `#0A84FF` → **`#0091FF`**, `accentLink`: `#409CFF` → **`#3DA6FF`**.
2. **`GlassPresets` (`packages/liquid_glass_suite/lib/theme/glass_presets.dart`):**
   - `_blendOverride` opaque alpha: Light `0.80` → **`0.90`**, Dark `0.56` → **`0.84`** (keeps prominent glass saturated instead of pastel).
   - `GlassSurfaceRole.chrome` outer drop shadow softened (`blurRadius: 14`, `offset: (0, 4)`, alpha `0x12` Light / `0x28` Dark).
   - `GlassSurfaceRole.clearLens`: `highlight: 1.0` → **`0.65`**, `dispersion: 0.0` → **`-0.06`**, `contourStrength: 0.36` → **`0.32`** (prevents HDR rim blowout and adds authentic loupe chromatic dispersion).
3. **`GlassButton` (`packages/liquid_glass_suite/lib/controls/glass_button.dart`):**
   - Compact default horizontal padding on `GlassButtonStyle.plain`: `16pt` → **`6pt`** (`filled`/`prominent` remain `16pt`).
4. **`GlassSwitch` (`packages/liquid_glass_suite/lib/controls/glass_switch.dart`):**
   - Default track width `58pt` → **`63pt`**, `inset` `0.09` → **`0.072`** (`~2.0pt`), thumb width ratio `1.44` → **`1.54`** (`~37.0 × 24.0pt`), Dark active green `#30D158`, tighter resting thumb shadow (`blurRadius: 3.5`, `offset: (0, 1)`).
5. **`GlassSlider` (`packages/liquid_glass_suite/lib/controls/glass_slider.dart`):**
   - Default thumb `34 × 22pt` → **`37 × 24pt`**, tighter resting thumb shadow (`color: 0x26000000`, `blurRadius: 6`, `offset: (0, 2)`).
6. **`GlassContextMenu` (`packages/liquid_glass_suite/lib/overlays/glass_context_menu.dart`):**
   - Default `menuWidth`: `216pt` → **`250pt`**, corner radius `24` → **`28`**, card padding `8` → **`10`**, `GlassActionRow(minHeight: 44, borderRadius: 18)`.
   - Centered `alignment: GlassMenuAlignment.bottomCenter` on `resolveMorphTargetRect`.
   - Leading action icons retained (verified against real iOS 27.2 SwiftUI `.contextMenu` captures).
   - Added press-hold lift anticipation (`1.0 → 1.035` via `_holdController`, reversed on cancel, suppressed under `reduceMotion`).
   - Captured and restored the inline `DefaultTextStyle` inside the lifted preview overlay, fixing `"Touch and"` text clipping.
   - Calibrated scrim blur (`10.0 * t`) and dim alpha (`0.46` Dark / `0.18` Light).
7. **`GlassTabBar` (`packages/liquid_glass_suite/lib/navigation/glass_tab_bar.dart`):**
   - Default `padding`: `EdgeInsets.all(4)` → **`EdgeInsets.symmetric(horizontal: 5, vertical: 4)`**.
   - Translucent selection platter: Light **`0x14000000`**, Dark **`0x30000000`** with `restingShadows: const []` (replaces opaque white `0xD8FFFFFF` pill in Light mode; Reduce Transparency keeps opaque fills).
   - Unselected tab label color switched to `colors.labelPrimary`; label font tuned to `10pt` `w600` `letterSpacing: 0.0`.
8. **Benchmark Capture Harness (`apps/widgetbook/integration_test/capture_snapshots_test.dart`, `test_driver/snapshot_driver.dart`):**
   - Streamed iOS Simulator screenshots through `Directory.systemTemp` (`snapshotFiles`) to avoid overflowing the VM service JSON socket with raw `List<int>` arrays.
   - Pumped open context menus in 12 × `80ms` increments so `_morph` reliably settles to `t = 1.0` in both Light and Dark.
   - Aligned `GlassTabBar` benchmark bottom offset to `21pt` matching native `iPhone 18 Pro` `TabView` (`y = 790.7pt`).

## Remaining Measured Gaps & Tracking

| Gap | Detail | Tracked In |
| --- | --- | --- |
| `GlassButton` compact height | Default `44pt` touch-height vs SwiftUI `.buttonStyle(.glass)` `35.7pt` compact visual pill. | M6 (`GlassControlSize`) |
| `GlassButton` prominent blue hue | On `spectrum`, Flutter `GlassContainer` blends tint over `ios27Regular` producing slightly lighter blue in Light mode (`#25B9F9` vs `#0073DC`) due to `liquid_glass_renderer`'s single-curve color model. | Monitor / optional renderer tuning |
| `GlassTabBar` search pill placement | SwiftUI `Tab(value: .search, role: .search)` sits inline in the single resting capsule on iPhone; Flutter's `trailingAction` demonstrates the detached pill used when minimized or search-morphing. | M4 (`GlassTabBarMinimizeBehavior` + search morph) |
| Backdrop frost dual-mix curve | `liquid_glass_renderer` approximates Apple's dual-mix frosted backdrop with a single Gaussian pass. | Renderer limitation (documented; no shader fork) |
| Unselected tab glyph weight | `CupertinoIcons.book` / `gear` render thinner outline strokes than iOS 27.2 `TabView`'s filled SF Symbols. | M6 / consumer icon selection |
| Wide-gamut PNG encoding | Flutter outputs 16-bit wide-gamut RGBA PNGs while `agent-device` outputs 8-bit sRGB PNGs, causing `~2` channel background quantization noise. | Expected (`FLTEnableWideGamut`) |
| Physical-device haptics & latency | Event contracts are verified via `RecordingGlassFeedback`; physical Taptic Engine feel and end-to-end touch-to-photon latency require hardware measurements. | M8 |
