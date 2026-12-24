# Liquid Glass port roadmap

Target complete parity with Apple's component styling, optics, motion, gestures and feedback. Verify each dimension against the same Apple OS build and device. Keep unmeasured differences visible. Start on iPhone, extend to iPad and Mac, then document behavior on other Flutter platforms.

## Pass 1 — Foundations

### M0 — Catalog and publication

Keep Widgetbook in a private Flutter workspace application consuming all four packages. Generate navigation from annotated use cases. Run the same widgets on web and native targets. Identify fallback rendering in the preview and warm shaders before mounting. Build metadata and web assets on CI, publish main as the Cloud baseline, then verify a trusted pull request against that baseline. Fork builds must work without upload credentials.

Acceptance requires successful web and native builds, a visible main build and a PR comparison. A web snapshot only covers FakeGlass. Record native rendering separately.

### M1 — Inventory and regression coverage

Catalog the exported visual widgets including presentations, motion, folded layouts, media and reading controls. Exercise inherited scopes in context. Use deterministic local data, light and dark appearances, a shared backdrop selector, viewport and text scaling. Include primary states and exclude gesture-only demonstrations and tuning playgrounds from Cloud snapshots. Check generated cases for rendering errors and document accessibility gaps and renderer limitations in the catalog guide.

### M2 — Native references

Build matched SwiftUI and UIKit scenes. Use stable catalog paths to identify scenarios. Record OS build, device, scale, refresh rate, accessibility, backdrop, input sequence and animation time in reference manifests. Store large recordings outside Git. Compare repeated native captures to establish measurement noise before setting tolerances. Compare geometry, refraction, edge highlights, foreground contrast, motion trajectories, input latency and frame pacing separately. Validate haptic timing and feel on physical hardware.

### M3 — Correct shared foundations

Separate contrast, transparency and motion preferences. Calibrate GlassPresets and GlassLayer before changing renderers. Protect renderer types exposed through the public API. Keep gesture ownership in components, map semantic feedback through an injectable platform adapter and remove duplicate caller feedback. Keep route results in Navigator, temporary entries in anchored overlays and animation lifecycle in GlassMorphController. Test interrupted dismissal, anchor disposal, focus restoration and nested navigation.

## Pass 2 — Component parity

- **M4** Verify button, switch, slider, context menu and floating tab bar against native captures. Cover drag reversal, cancellation, repeated activation, scroll competition, coordinated glass and performance at supported refresh rates. Resolve shared failures before expanding coverage.
- **M5** Implement navigation stacks, large titles, bars, search, accessories, sidebars and split navigation with interactive transitions.
- **M6** Complete menus, previews, dialogs, sheets, popovers and inspectors with detents, scroll handoff, keyboard avoidance and focus recovery.
- **M7** Complete control sizes and roles, text editing, pickers, lists, forms, progress and status components. Include semantics, Dynamic Type, keyboard, pointer and right-to-left scenarios.
- **M8** Adapt iPad and Mac behavior, verify fallback platforms and migrate foldable, media and reader interactions onto verified shared primitives.

## Pass 3 — Release gates

- **M9** Enforce workspace tests, generation checks, Cloud regression review, device comparisons, gesture and accessibility tests, performance budgets and public API compatibility. Run these checks as each capability lands.
- **M10** Publish a coverage inventory distinguishing native counterparts from extensions, measured deviations by platform and OS, migration guidance and the stable catalog. Only claim parity for measured scenarios.
