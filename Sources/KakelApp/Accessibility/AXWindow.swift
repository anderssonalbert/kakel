// Reduced port of Rectangle (MIT), Rectangle/General/AccessibilityElement.swift
// (`getFrontWindowElement`, `getSystemWideFocusedWindowElement`, `frame`, `setFrame`,
// `isResizable`, `setMessagingTimeout`, `performFrameAdjustment`) and
// Rectangle/Utilities/AXExtension.swift (value helpers, without `getWindowId`)
// at commit 8ab33d0. See NOTICE.md.

import AppKit
import KakelCore

/// The front window of an app, through the public Accessibility API (DECISIONS D4–D7, D22).
/// All frames are in Accessibility coordinates (y down).
///
/// A hung app makes each call wait for the timeout. Kakel stops at the first call
/// that times out (`kAXErrorCannotComplete`), so one action waits about 1 s, not
/// once per call.
final class AXWindow {
    /// The longest one Accessibility call may block on a hung app (D22).
    private static let messagingTimeout: Float = 1.0
    private static let enhancedUserInterface = "AXEnhancedUserInterface"

    /// Sets the timeout for every Accessibility call Kakel makes. A timeout set on
    /// the system-wide element applies to all elements (AXUIElement.h). Call once at launch.
    static func configureTimeout() {
        AXUIElementSetMessagingTimeout(AXUIElementCreateSystemWide(), messagingTimeout)
    }

    /// The result of looking for the front window.
    enum Lookup {
        case window(AXWindow)
        case noWindow
        case sheet
        case notResponding
    }

    let element: AXUIElement
    let bundleID: LogToken
    private let appElement: AXUIElement

    private init(element: AXUIElement, appElement: AXUIElement, bundleID: LogToken) {
        self.element = element
        self.appElement = appElement
        self.bundleID = bundleID
    }

    /// D5: the app's focused window, else its first window, else the system-wide
    /// focused element's window when it belongs to the same app. Sheets are skipped.
    static func front(of app: NSRunningApplication) -> Lookup {
        let pid = app.processIdentifier
        let appElement = AXUIElementCreateApplication(pid)

        let focused = copy(appElement, kAXFocusedWindowAttribute)
        if focused.error == .cannotComplete { return .notResponding }
        let candidate = asElement(focused.value)
            ?? (copy(appElement, kAXWindowsAttribute).value as? [AXUIElement])?.first
            ?? systemWideFocusedWindow(pid: pid)
        guard let candidate else { return .noWindow }

        let role = copy(candidate, kAXRoleAttribute)
        if role.error == .cannotComplete { return .notResponding }
        if role.value as? String == kAXSheetRole { return .sheet }
        guard role.value as? String == kAXWindowRole else { return .noWindow }

        return .window(AXWindow(element: candidate, appElement: appElement,
                                bundleID: LogToken(app.bundleIdentifier)))
    }

    /// The window's frame, or `nil` when the app does not answer.
    var frame: CGRect? {
        guard let position: CGPoint = Self.value(element, kAXPositionAttribute, type: .cgPoint),
              let size: CGSize = Self.value(element, kAXSizeAttribute, type: .cgSize) else { return nil }
        return CGRect(origin: position, size: size)
    }

    /// False for fixed-size windows. When the app does not say, Kakel assumes true.
    var isResizable: Bool {
        var settable = DarwinBoolean(false)
        guard AXUIElementIsAttributeSettable(element, kAXSizeAttribute as CFString, &settable) == .success else {
            return true
        }
        return settable.boolValue
    }

    /// Writes size → position → size. macOS limits a size to the display the window
    /// is on, so the size written after the move can grow past the old display. When
    /// that is still not enough, `ActionExecutor` writes again (D6, `CrossDisplayRetry`).
    /// A fixed-size window gets the position only. Stops after a call that times out.
    /// Returns the calls that failed. Call it inside `withEnhancedUIOff`.
    func setFrame(_ frame: CGRect, resizable: Bool) -> [(LogEvent.AXCall, AXError)] {
        var failures: [(LogEvent.AXCall, AXError)] = []
        let steps: [(LogEvent.AXCall, () -> AXError)] = [
            (.setSize, { self.setSize(frame.size) }),
            (.setPosition, { self.setPosition(frame.origin) }),
            (.setSize, { self.setSize(frame.size) }),
        ]
        for (call, step) in steps where resizable || call == .setPosition {
            let error = step()
            if error != .success { failures.append((call, error)) }
            if error == .cannotComplete { break }
        }
        return failures
    }

    /// Moves the window without resizing it, for the clamp after a write.
    /// Call it inside `withEnhancedUIOff`.
    func move(to origin: CGPoint) -> [(LogEvent.AXCall, AXError)] {
        let error = setPosition(origin)
        return error == .success ? [] : [(.setPosition, error)]
    }

    // MARK: Enhanced UI (D7)

    /// Turns Enhanced UI off around `body`: the writes, the read-back and the
    /// clamp, so it toggles once per action. `nil` when the app does not answer.
    func withEnhancedUIOff<T>(_ body: () -> T) -> T? {
        let state = Self.copy(appElement, Self.enhancedUserInterface)
        if state.error == .cannotComplete { return nil }
        let wasOn = (state.value as? Bool) == true
        if wasOn {
            AXUIElementSetAttributeValue(appElement, Self.enhancedUserInterface as CFString, kCFBooleanFalse)
        }
        let result = body()
        let assistive = NSWorkspace.shared.isVoiceOverEnabled || NSWorkspace.shared.isSwitchControlEnabled
        if wasOn, EnhancedUIPolicy.restoresAfterMove(bundleID: bundleID.value, assistiveTechnologyOn: assistive) {
            AXUIElementSetAttributeValue(appElement, Self.enhancedUserInterface as CFString, kCFBooleanTrue)
        }
        return result
    }

    // MARK: Writes

    private func setSize(_ size: CGSize) -> AXError {
        var size = size
        guard let value = AXValueCreate(.cgSize, &size) else { return .failure }
        return AXUIElementSetAttributeValue(element, kAXSizeAttribute as CFString, value)
    }

    private func setPosition(_ origin: CGPoint) -> AXError {
        var origin = origin
        guard let value = AXValueCreate(.cgPoint, &origin) else { return .failure }
        return AXUIElementSetAttributeValue(element, kAXPositionAttribute as CFString, value)
    }

    // MARK: Reads

    private static func copy(_ element: AXUIElement, _ attribute: String) -> (value: AnyObject?, error: AXError) {
        var value: AnyObject?
        let error = AXUIElementCopyAttributeValue(element, attribute as CFString, &value)
        return (error == .success ? value : nil, error)
    }

    private static func asElement(_ value: AnyObject?) -> AXUIElement? {
        guard let value, CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }

    /// Checks the value's type before reading it, as Rectangle's `AXValue.toValue` does.
    private static func value<T>(_ element: AXUIElement, _ attribute: String, type: AXValueType) -> T? {
        guard let raw = copy(element, attribute).value, CFGetTypeID(raw) == AXValueGetTypeID() else { return nil }
        let axValue = raw as! AXValue
        guard AXValueGetType(axValue) == type else { return nil }
        let pointer = UnsafeMutablePointer<T>.allocate(capacity: 1)
        defer { pointer.deallocate() }
        return AXValueGetValue(axValue, type, pointer) ? pointer.pointee : nil
    }

    /// The system-wide focused element's window, if it belongs to `pid`. Kakel checks
    /// the element's process first, so it reads nothing more from another app.
    private static func systemWideFocusedWindow(pid: pid_t) -> AXUIElement? {
        let systemWide = AXUIElementCreateSystemWide()
        guard let focused = asElement(copy(systemWide, kAXFocusedUIElementAttribute).value) else { return nil }
        var focusedPID: pid_t = 0
        guard AXUIElementGetPid(focused, &focusedPID) == .success, focusedPID == pid else { return nil }
        if copy(focused, kAXRoleAttribute).value as? String == kAXWindowRole {
            return focused
        }
        return asElement(copy(focused, kAXWindowAttribute).value)
    }
}
