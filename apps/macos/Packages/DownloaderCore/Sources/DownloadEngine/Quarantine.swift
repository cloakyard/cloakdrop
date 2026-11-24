import Foundation

/// Stamps a finished download with the `com.apple.quarantine` flag — the same marker a browser
/// applies — so Gatekeeper vets the file the first time the user opens it (and shows the "downloaded
/// from the internet" prompt for apps/installers). Without this, files CloakDrop writes are trusted
/// silently, which is a weaker security posture than every mainstream browser and download manager.
///
/// It only ever writes an extended attribute on a file the app already owns — no network, no extra
/// entitlement — so it stays inside the sandbox. Best-effort: a filesystem that can't carry xattrs
/// simply leaves the file unquarantined rather than failing the download.
enum Quarantine {
    /// Apply the quarantine flag to the file at `path`.
    ///
    /// The value is LaunchServices' four-field format `flags;timestamp;agent;uuid`. Flags `0001` marks
    /// a web download **without** the `0x40` "user-approved" bit — so Gatekeeper still evaluates it on
    /// first open, exactly like a browser download. The source/origin URLs live in the Provenance
    /// Receipt rather than here; the flag is all Gatekeeper needs.
    static func apply(toPath path: String) {
        let timestamp = String(format: "%08x", UInt32(truncatingIfNeeded: Int(max(0, Date().timeIntervalSince1970))))
        let value = "0001;\(timestamp);CloakDrop;\(UUID().uuidString)"
        value.withCString { cString in
            _ = setxattr(path, "com.apple.quarantine", cString, strlen(cString), 0, 0)
        }
    }
}
