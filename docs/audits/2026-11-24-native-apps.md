# CloakDrop native audit · 24 November 2026

Installed 1.0.0 (20261124.1) on Apple silicon, macOS 27.2.1, using Xcode 27.2 and local ad-hoc Release signing.

## Native dependencies

| Component | Verified version | Evidence |
| --- | --- | --- |
| FFmpeg | 9.1 | Verified the detached source signature with FFmpeg's release key FCF986EA15E6E293A5644F10B4322F04D67658D8. Source SHA-256 was 1a4d394ae63d190a526cd052eb4415c156b5c5e2df37efab41a7de0b8fde2433. The arm64 remux helper linked system libraries and exposed only file, pipe and fd protocols. |
| yt-dlp | 2026.11.23 | Verified the release checksum signature with key AC0CBBE6848D6A873464AF4E57CF65933B5A7581. The official macOS onedir ZIP matched SHA-256 43fc87fc581f64b48c366ce20b9cacb9c2949cc1ac4b9eca56fe25ac52dbb63b. The prepared executable reported the pinned version. |
| Swift and installer packages | Sparkle 2.10.1, GRDB 7.12.0, dmgbuild 2.0.0, ds_store 1.3.4, mac_alias 2.2.4 | The repository dependency check matched stable upstream releases. |

The maintainer approved keeping the official yt-dlp runtime. The executable's verbose inventory and upstream versions showed four exceptions.

| Component | Bundled | Upstream on 24 November |
| --- | --- | --- |
| Python | 3.14.7 | 3.14.10 in the 3.14 series |
| OpenSSL | 3.5.7 | 3.5.9 in the 3.5 series |
| SQLite | 3.50.4 | 3.54.1 |
| certifi | 2026.10.23 | 2026.11.20 |

The other optional libraries printed by yt-dlp matched their PyPI releases, including websockets 17.4 and pycryptodomex 3.24.2. [FFmpeg downloads](https://ffmpeg.org/download.html) · [yt-dlp release](https://github.com/yt-dlp/yt-dlp/releases/tag/2026.11.23) · [Python releases](https://www.python.org/downloads/) · [OpenSSL releases](https://openssl-library.org/source/) · [SQLite downloads](https://www.sqlite.org/download.html) · [certifi releases](https://pypi.org/project/certifi/#history)

## Design and tests

Inspected the fixture library, active and completed rows, inspector, clipboard suggestion and transient error in light and dark appearances. The sidebar and toolbar use system navigation chrome. The floating suggestion and status use the shared material and the list retains its reading surface. The existing accessibility modifiers provide bordered actions and an opaque floating surface for increased contrast or reduced transparency. [Window captures](2026-11-24-native-chrome.jpg)

The three Swift package test executables passed. Ran the opt-in media case separately against a loopback HTML page with a generated 1.4-second video. The updated helpers resolved the page and the engine downloaded and packaged the file. Track, duration, packet and full-decoding checks passed. External media services were outside this fixture. Strict SwiftLint passed across 196 files, and the localization validator passed for 546 strings across ten translations. Both arm64 Debug and Release built successfully.

## Installation and updates

The installed 20261118.6 app found 20261124.1 through a temporary loopback feed signed using the established production Sparkle key. Install Update and Install and Relaunch downloaded the signed archive and replaced the app in Applications. The relaunched binary matched the candidate code hash, and its deep strict code-signature verification passed. A fresh normal launch checked the configured public feed and displayed “You’re up to date!”

The production feed still advertised 20261118.6. Verified the feed bytes against source and the Ed25519 signatures on both the downloaded feed and the entire public ZIP. The new DMG matched the installed app across 456 bundle entries. DMG SHA-256 was f4654b94f8909e0a036aa91577b9f4eebed33aac2c3a2476f209e2bb09a31c0a. Developer ID, notarization and provisioned Share Extension handoff require separate verification.

## Follow-up source audit

Compared the Xcode and SwiftPM compiler indexes with the tracked sources. All 278 app, extension, package and test Swift files had target membership. Reviewed Periphery 3.8.0 findings with and without test targets, including WebKit and Services selectors, SwiftUI bindings and public package interfaces. All five asset sets matched their file manifests.

Removed two internal filename-allocation wrappers, unused quarantine arguments and redundant FTP state. The filename tests now call the allocator used by live downloads. The passive FTP fixture retained its listener and server after a transfer. The regression test failed before the fix and passed after it. Both EPSV and PASV use the same listener setup and release path.

Removed seven obsolete catalog keys after checking current Swift source and compiler-extracted UI strings. The remaining 539 entries passed translation and placeholder validation across ten languages. The compiler also extracted active strings outside the catalog, including offline game controls and download settings. These still fall back to English in translated interfaces.

The Debug and Release builds, strict SwiftLint, deep signature verification and all three package test targets passed. Ran the opt-in media test separately against a loopback HLS fixture. It verified the packaged MP4, 14 video packets, 62 audio packets and a full decode. An initial bare MP4 HTML source supplied insufficient format metadata for the compatible-MP4 route. This source audit followed the installation recorded above.
