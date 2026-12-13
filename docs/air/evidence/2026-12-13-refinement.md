# CloakDrop · Air 1.11.0 · 13 December 2026

The mobile menu gives a link an immediate neutral fill on press. Its release takes 120ms and leaves the hit area still. Reduced motion and forced colours skip the transition. Chromium checks covered disclosure reversal, keyboard focus, Escape and section navigation.

The Astro sites use 7.5.1 with sitemap 3.7.8 and Wrangler 4.173.1. The checker at 0.9.12 accepts TypeScript 5 or 6, so these sites stay on 6.0.3. SVGO 4.1.0 still requests css-what 7. The scoped override pins 8.1.0 for SVGO and its css-select dependency. Remove it once both paths resolve a patched version. Optimising a fixture with nested selectors and an attribute selector preserved both fill colours.

Asset sync, Astro diagnostics, the build and social metadata checks passed. Removed the unused pixelPoints helper. The receipt still uses the precomputed ISO mask.

Checked 5 direct web dependencies against published versions. The package audit reported zero known vulnerabilities. The build, Knip and Air portability checks passed.

The browser runs used Chromium on Linux. Physical cutouts, virtual keyboards, screen readers and WebKit remain unverified. See the [previous UI review](2026-12-13-ui.md) for the broader workflow coverage. This pass did not repeat every tool, export, model download or failure path. No live deployments or native builds were performed.
