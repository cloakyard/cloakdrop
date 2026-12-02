# CloakDrop website audit

2 December 2026 · Air 1.8.5

Home, Privacy and the missing-page route passed link and keyboard checks. The home, privacy and recovery shells were included in the eleven-size family matrix and enlarged-text checks. Both Chromium and WebKit verified the landing artwork, replay, interruptions and reduced motion. Four primary layouts were visually compared in both appearances.

The bookmark PNG now has an edge-to-edge field for the system mask. A pixel comparison of the central 384 × 384 area at 512 px confirmed that the original foreground rendering was preserved. The circular favicon retains its previous bytes.

On the landing page, 31 measured scroll events previously caused 248 selection-attribute writes. Updating only on a change of section reduced that to 24 and selected the same links at each position. Reading pages have no matching landing sections and now register no scroll callback. Their previous 248 writes fell to zero.

Astro 7.4.14, Sitemap 3.7.7, Wrangler 4.170.0 and the updated lockfile passed clean installation, checking, production build and the Worker dry run. The Astro checker requires TypeScript 5 or 6 and uses 6.0.3. Knip and the package advisory scan reported no findings. These mobile and tablet checks used browser emulation. [Family verification](https://github.com/cloakyard/cloakyard/blob/main/docs/air/family-audit-2026-12-02.md)
