// Ported from Rectangle (MIT), Rectangle/General/AccessibilityElement.swift
// (`EnhancedUI.automatic`, `chromiumBrowserBundleIdentifierFamilies`) at commit 8ab33d0.
// See NOTICE.md.

/// `AXEnhancedUserInterface` handling (DECISIONS D7, Rectangle's `.automatic` mode).
///
/// Kakel turns Enhanced UI off before a move, because apps with it on move slowly
/// or ignore the move. After the move it turns it back on, except for Chromium
/// browsers: there it would switch the browser's own accessibility back on.
/// With VoiceOver or Switch Control on, Kakel always turns it back on.
public enum EnhancedUIPolicy {
    static let chromiumBrowserFamilies = [
        "com.google.Chrome",
        "org.chromium.Chromium",
        "com.microsoft.edgemac",
        "com.brave.Browser",
        "com.vivaldi.Vivaldi",
        "com.operasoftware.Opera",
        "com.operasoftware.OperaNext",
        "com.operasoftware.OperaDeveloper",
        "com.operasoftware.OperaNightly",
        "com.operasoftware.OperaGX",
        "com.operasoftware.OperaGXNext",
        "com.operasoftware.OperaGXDeveloper",
        "com.operasoftware.OperaGXNightly",
        "company.thebrowser.Browser",
        "company.thebrowser.dia",
        "ai.perplexity.comet",
        "com.openai.atlas",
    ]

    /// A bundle ID in the list, or one that starts with a listed ID and a dot
    /// (for example `com.google.Chrome.canary`).
    public static func isChromiumBrowser(_ bundleID: String?) -> Bool {
        guard let bundleID else { return false }
        return chromiumBrowserFamilies.contains { bundleID == $0 || bundleID.hasPrefix("\($0).") }
    }

    /// Whether to turn Enhanced UI back on after a move, when it was on before.
    public static func restoresAfterMove(bundleID: String?, assistiveTechnologyOn: Bool) -> Bool {
        assistiveTechnologyOn || !isChromiumBrowser(bundleID)
    }
}
