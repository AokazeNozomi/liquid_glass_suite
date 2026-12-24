<p align="center">
  <a href="https://github.com/AokazeNozomi/liquid_glass_suite/actions/workflows/ci.yml"><img src="https://github.com/AokazeNozomi/liquid_glass_suite/actions/workflows/ci.yml/badge.svg" alt="CI" /></a>
  <a href="./LICENSE"><img src="https://img.shields.io/github/license/AokazeNozomi/liquid_glass_suite" alt="License" /></a>
</p>

# liquid_glass_suite

**liquid_glass_suite** is a standalone Flutter monorepo delivering Apple iOS 26/27 Liquid Glass UI primitives, adaptive foldable layouts, media playback chrome, and manga reader components. It builds directly on **`liquid_glass_renderer`** with full Light and Dark parity and zero app-specific coupling.

## Packages

- [`liquid_glass_suite`](./packages/liquid_glass_suite) — Core Liquid Glass theme, surfaces, controls, inputs, overlays, and morph motion.
- [`adaptive_fold_kit`](./packages/adaptive_fold_kit) — Foldable hinge layout engine, adaptive breakpoints, vector glyphs, and shared non-glass primitives.
- [`liquid_glass_media`](./packages/liquid_glass_media) — Video scrubbers, studio audio dock, synced lyrics, dual captions, and split decks.
- [`manga_reader_kit`](./packages/manga_reader_kit) — Storage-agnostic comic and manga reader with spread layout, book-leaf scrubbers, and decks.

## Getting Started

Add `liquid_glass_suite` via git dependency in your `pubspec.yaml`:

```yaml
dependencies:
  liquid_glass_suite:
    git:
      url: https://github.com/AokazeNozomi/liquid_glass_suite.git
      ref: v0.1.0
      path: packages/liquid_glass_suite
```

When depending on multiple packages from this monorepo together (`adaptive_fold_kit`, `liquid_glass_media`, `manga_reader_kit`), pin `ref:` to the full 40-character release commit SHA (e.g. `git rev-parse v0.1.0^{commit}`) so Dart `pub` unifies their relative `path:` dependencies cleanly.

Initialize shaders with `await LiquidGlass.precache();` at startup and wrap your app in `GlassTheme`.

## Development

Explore the [Widgetbook catalog](apps/widgetbook/README.md) or follow the [Liquid Glass port roadmap](docs/liquid-glass-roadmap.md).

## Contributing

Contributions are welcome! To run checks locally:

```bash
flutter pub get
flutter analyze
(cd packages/liquid_glass_suite && flutter test) && \
  (cd packages/adaptive_fold_kit && flutter test) && \
  (cd packages/liquid_glass_media && flutter test) && \
  (cd packages/manga_reader_kit && flutter test)
```

## License

Licensed under the [MIT License](./LICENSE). See [packages/liquid_glass_suite/NOTICE](./packages/liquid_glass_suite/NOTICE) for third-party attributions.
