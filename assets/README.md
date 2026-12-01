# Shared brand assets

Single source of truth for CloakDrop's **shared** brand assets — the scalable logo, the
web icons/favicons, the social card, and product screenshots. Anything used in more than
one place (or that we don't want to duplicate in git) lives here and is **copied into each
consumer at build time** rather than committed twice.

```
assets/
├── logo/
│   ├── cloakdrop.svg             # adaptive square launcher
│   ├── cloakdrop-mark.svg        # adaptive circular favicon
│   ├── cloakdrop-mark-light.svg  # light web and social artwork
│   ├── cloakdrop-mark-dark.svg   # dark web artwork
│   ├── favicon.png               # 180×180 circular PNG fallback
│   └── apple-touch-icon.png      # 512×512 opaque launcher
├── social/
│   └── og.png                 # 1200×630 Open Graph / Twitter share card (rendered)
└── screenshots/
    ├── hero.webp              # clean native window alpha for the website (primary)
    ├── hero.png               # PNG fallback for the same
    ├── hero-dark.webp         # native window in dark appearance
    ├── hero-dark.png          # PNG fallback for dark appearance
    ├── hero-readme.webp       # README rendition with a complete padded shadow
    └── hero-readme.png        # PNG fallback for the README rendition
```

## How it's consumed

[`scripts/sync-assets.mjs`](../scripts/sync-assets.mjs) copies each file listed in its
`MANIFEST` into the apps that use it. It's a **pure `fs` copy** — no image tooling — so it
runs anywhere, including Cloudflare's Linux build container.

The brand site runs it automatically before every build (and dev start):

```jsonc
// apps/site/package.json
"sync:assets": "node ../../scripts/sync-assets.mjs",
"prebuild": "npm run sync:assets",   // npm runs this before `build`
"predev":   "npm run sync:assets"    // …and before `dev`
```

So on a fresh clone (or on Cloudflare) `npm run build` regenerates the site's copies from
here. You can also run it by hand from the repository root:

```bash
node scripts/sync-assets.mjs
```

The generated copies (e.g. `apps/site/public/cloakdrop-mark.svg`, `…/hero.webp`) are **git-ignored** —
this folder is the only committed home for them. That's the whole point: no duplicated
binaries in version control.

The root README references the `hero-readme` pair directly. The website renditions contain the
clean native window alpha with no baked shadow; CSS can render that shadow without guessing
the corner geometry. The README pair reconstructs the shadow on a 72px transparent inset,
because GitHub cannot supply the same styling and would otherwise clip a tightly trimmed
shadow at the canvas edge.

## Updating an asset

1. Replace the file **here**, under `assets/…`.
2. From the repository root, run `node scripts/sync-assets.mjs` (or run `npm run build` in `apps/site/`).

That's it — every consumer picks it up. Renditions (extra sizes, WebP) are produced once by
a human and committed here; the sync step only distributes them, it never resizes or
re-encodes.

### Reproducible hero capture

Debug builds include a deterministic, read-only hero catalog. It renders the Ubuntu transfer and
the five completed reference rows without opening the user's database, creating partial files, or
making a network request. From the repository root, after a fresh Debug build:

```bash
open -n apps/macos/build/Verify/Build/Products/Debug/CloakDrop.app --args --hero-fixture
```

The fixture is compiled only when `DEBUG` is set. Capture the main window at 1097 × 678 points
(2194 × 1356 Retina pixels), then produce the padded README rendition on a 2338 × 1500 transparent
canvas. Keep the light, dark and README renditions in `assets/screenshots/` synchronized before running the asset sync.

Debug also accepts `--verify-light-appearance` and `--verify-dark-appearance` to inspect native dark materials without changing the
system appearance. Keep audit screenshots in [`docs/audits/images/`](../docs/audits/images); do not
replace the canonical hero with temporary test records or a personal download catalog. The fixture
is illustrative, not a measured throughput benchmark. See the
[verification guide](../.agents/skills/verify/SKILL.md) for app checks.

## The social card

`social/og.png` is rendered from `artwork/social.json`, the portable Air template
and the built landing pixel file. See [the shared workflow](../docs/air/social-previews.md).
Build the website, run `scripts/make-og.sh`, then rebuild to distribute the new card.
Native screenshots remain separate and unchanged.

## Adding a consumer

Add an entry to `MANIFEST` in `scripts/sync-assets.mjs`. `to` is an array, so one source
can fan out to several destinations:

```js
{ from: 'logo/cloakdrop-mark.svg', to: ['apps/site/public/cloakdrop-mark.svg'] }
```

## Web mark and macOS app icon

The native launcher and web icons use the original drop-shield silhouette. The app's teal arrow passes through a pale aqua surface, widens with refraction and softens below the waterline. The tile uses Air's cool neutral surface in light and dark appearances.

Edit the four foreground layers in [AppIcon.icon](../apps/macos/App/Resources/AppIcon.icon). Icon Composer provides macOS materials and the launcher mask. Regenerate the About and conventional app-icon PNGs with Xcode 27 from `apps/macos`:

```sh
swift scripts/generate_app_icon.swift
```

The website selects the fixed circular light and dark files through `picture` so a live appearance change also updates the logo. The SVG favicon and square launcher carry both appearances. `artwork/social.json` selects the light circle for the static card. From the repository root, run `node scripts/render-web-icons.mjs` to regenerate the favicon and touch PNGs with the Chrome and Puppeteer configuration used for [social previews](../docs/air/social-previews.md).

The [December 2026 verification record](../docs/air/evidence/app-icons-2026-12-01/receipt.json) lists the checked web, social and native appearances.

## Installer artwork

The editable [Air installer background](../apps/macos/scripts/dmg/background.swift) draws the family masthead, installation instructions and a graphite drag arrow. The adjacent `background.png` is the 1520×1140-pixel, 144-dpi export for Finder’s 760×570-point canvas. Finder places the app, Applications shortcut and guide at (204,282), (556,282) and (380,464). The plain-text guide displays a graphite question mark on the shared [folded-paper help icon](../apps/macos/scripts/dmg/install-guide.svg). Review the mounted window to check the icons and their labels against the background.

The sidebar uses 44- and 88-pixel renditions of the 44-point product icon for standard and Retina displays. Regenerate its light and dark artwork from the repository root with `apps/macos/scripts/export-sidebar-icon.sh apps/macos/App/Resources/AppIcon.icon`. The exporter downsamples a 1024-pixel Icon Composer render of each appearance.

Run `swift apps/macos/scripts/tests/IconPaletteRegression.swift` from the repository root to check the exposed arrow accent and the contrast of its submerged head in every sidebar and About rendition. Pass square launcher exports or tightly cropped screenshots as additional arguments to check rendered output as well.
