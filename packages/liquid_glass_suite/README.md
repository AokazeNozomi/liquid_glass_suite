# `liquid_glass_suite`

Standalone Apple iOS 27.2 Liquid Glass design system built on `cupertino_ui` and `liquid_glass_renderer` (curated re-export):
- Runtime & feedback (`GlassRuntime`, `GlassRenderBackend`, `GlassFeedback`, `GlassFeedbackKind`, `PlatformGlassFeedback`, `NoopGlassFeedback`, `RecordingGlassFeedback`)
- Theme & surfaces (`GlassTheme`, `GlassThemeData`, `GlassOpticalProfile`, `GlassSurfaceRole`, `GlassStyleSpec`, `GlassPresets`, `GlassLayer`, `GlassContainer`, `GlassLensThumb`, `GlassGroupedSection`, `GlassListTile`, `InheritedGlassSurfaceStyle`)
- Controls (`GlassButton`, `GlassIconButton`, `GlassButtonGroup`, `GlassSegmentedControl`, `GlassSwitch`, `GlassSlider`)
- Inputs (`GlassSearchBar`, `GlassTextField`, `GlassPasswordField`, `GlassPicker`)
- Overlays (`GlassMenu`, `GlassPullDownButton`, `GlassPopover`, `GlassContextMenu`, `GlassModalSheet`, `GlassDialog`, `showGlassConfirmationDialog`, `GlassMorphContainer`)
- Motion (`GlassMaterialize`, `GlassScrollEdgeEffect`, `LiquidMorphState`, `MorphPhase`, `MorphSpeed`)

Works in `CupertinoApp`, `MaterialApp`, and `WidgetsApp` with zero runtime `material_ui` dependency. See [`NOTICE`](./NOTICE) for third-party attributions.
