# CloakDrop glass landing review

3 December 2026 · Air 1.8.9 · Public website

The opening places the download action beside an incoming glass file and a shallow, frosted inbox. Its cut-away front reveals two transfer blocks already seated inside. The file settles as its first pixels come together, then cycles through FILE, PKG, ISO and ZIP. The smoky tray has a sloped glass lip and a clear floor. Teal catches the narrow lip, one received block and the scored check.

At `#verification`, the ISO carries three small transfer blocks etched into its face. The two printed fragments show the same illustrative SHA-256 value, **7a46…b219**. The receipt slides beside the file as the artwork enters view. The check signs only after alignment. Privacy, installation and the RC 5 download follow the existing release and privacy flows. The release page lists the installer and its checksums, Apple silicon/macOS 26 minimum and the ad hoc signing status. [RC 5 release](https://github.com/cloakyard/cloakdrop/releases/tag/v1.0.0-rc.5)

![Phone hero and finished scroll artwork in both color schemes](evidence/landing-glass-2026-12-03/motifs.webp)

## Browser checks

- Chromium passed 432 website layout checks, 34 journey records and 68 artwork layouts. Tests exercised the finite four-form sequence, replay, hidden/offscreen state, focus, enlarged type, privacy and recovery. Normal and fallback journeys made no foreign runtime requests.
- Chromium and WebKit inspected every viewport above in both themes. At 320px the real hero action ends at y=415, and the checksum fragments render at 15px high. All four file labels cleared the stage bottom by at least 72px in the tested portrait/landscape profiles.
- At 390×844 and 1280×720, built-artwork acceptance samples the chapter’s own entry, checks decreasing receipt displacement and measures check opacity. Signing stays complete when scrolling back. The product test samples the photographed backing under the file label for contrast rather than treating the page background as its surface.
- The visible-link audit passed 356 layout/state checks and 130 keyboard checks. Dark and light previews, deep-link focus, no JavaScript, reduced motion, Save-Data, low memory, forced colors in Chromium, and the actual download link were checked.
- Reproduce with `npm --prefix apps/site run check`, `npm --prefix apps/site run build`, `node scripts/test-air-site.mjs`, `node scripts/test-air-artwork.mjs` and `node scripts/test-air-links.mjs`. Set `SITE_URL` to the production preview and provide `PUPPETEER_MODULE` when Puppeteer lives outside the checkout.
- In the 390px light/dark hero and chapter captures, at least 98.6% of visible artwork pixels had an sRGB channel spread of 18/255 or less. The calculation excludes pixels within 22 levels of the surrounding background.

[Seven-size audit and measured chapter states](evidence/landing-glass-2026-12-03/checks.json) · [Phone and laptop opening screenshots](evidence/landing-glass-2026-12-03/opening.webp)

## Delivery

The original frosted file and tag from Cloakyard form the two masters. They retain their alpha, bevels, reflections and surface scoring. Local WebPs total 62,310 bytes. The photo-backed file recurs in the receipt. The tray is an original, self-contained local SVG. It uses transparent bevels and a small grain pattern to show the thickness of its front wall. The built homepage and its directly linked JS/CSS totaled 20,118 gzip bytes before the rollout and 23,266 after, measured separately from artwork and the existing native screenshot.

The 1200×630 social PNG uses a reduced-motion capture of the actual hero. A second render produced the same SHA-256 digest. Home, privacy and 404 HTML point to the same content-versioned URL. Run `node docs/air/check-social.mjs`, `node scripts/check-air-design.mjs` and `node scripts/check-air-portability.mjs` for the static delivery checks.

This audit covers the product website in desktop browsers with responsive and input emulation. Native macOS workflows, a physical phone and installation were outside this website change.
