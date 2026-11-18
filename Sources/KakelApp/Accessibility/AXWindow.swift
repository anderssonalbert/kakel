// Reduced port of Rectangle (MIT), Rectangle/General/AccessibilityElement.swift
// (`getFrontWindowElement`, `getSystemWideFocusedWindowElement`, `frame`, `setFrame`,
// `isResizable`, `setMessagingTimeout`, `performFrameAdjustment`) and
// Rectangle/Utilities/AXExtension.swift (value helpers, without `getWindowId`)
// at commit 8ab33d0. See NOTICE.md.

import AppKit
import KakelCore

/// The front window of an app, through the public Accessibility API (DECISIONS D4–D7, D22).
/// All frames are in Accessibility coordinates (y down).
final class AXWindow {
    /// The longest one Accessibility call may block on a hung app (D22).
    private static let messagingTimeout: Float = 1.0
    private static let enhancedUserInterface = "AXEnhancedUserInterface"

    /// The result of looking for the front window.
    enum Lookup {
        case window(AXWindow)
        case noWindow
        case sheet
    }

    let element: AXUIElement
    let bundleID: String
    private let appElement: AXUIElement

    private init(element: AXUIElement, appElement: AXUIElement, bundleID: String) {
        self.element = element
        self.appElement = appElement
        self.bundleID = bundleID
    }

    /// D5: the app's focused window, else its first window, else the system-wide
    /// focused element's window when it belongs to the same app. Sheets are skipped.
    static func front(of app: NSRunningApplication) -> Lookup {
        let pid = app.processIdentifier
        let appElement = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(appElement, messagingTimeout)

        let candidate = element(appElement, kAXFocusedWindowAttribute)
            ?? elements(appElement, kAXWindowsAttribute)?.first
            ?? systemWideFocusedWindow(pid: pid)
        guard let candidate else { return .noWindow }

        let role = string(candidate, kAXRoleAttribute)
        if role == kAXSheetRole { return .sheet }
        guard role == kAXWindowRole else { return .noWindow }

        AXUIElementSetMessagingTimeout(candidate, messagingTimeout)
        return .window(AXWindow(element: candidate, appElement: appElement,
                                bundleID: app.bundleIdentifier ?? "unknown"))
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

    /// Writes size → position → size (D6). macOS limits a size to the display the
    /// window is on, so the second size write fixes a move to another display.
    /// A fixed-size window gets the position only. Returns the calls that failed.
    func setFrame(_ frame: CGRect) -> [(LogEvent.AXCall, AXError)] {
        let resizable = isResizable
        return withEnhancedUIOff {
            var failures: [(LogEvent.AXCall, AXError)] = []
            if resizable { record(.setSize, setSize(frame.size), into: &failures) }
            record(.setPosition, setPosition(frame.origin), into: &failures)
            if resizable { record(.setSize, setSize(frame.size), into: &failures) }
            return failures
        }
    }

    /// Moves the window without resizing it, for the clamp after a write.
    func move(to origin: CGPoint) -> [(LogEvent.AXCall, AXError)] {
        withEnhancedUIOff {
            var failures: [(LogEvent.AXCall, AXError)] = []
            record(.setPosition, setPosition(origin), into: &failures)
            return failures
        }
    }

    // MARK: Enhanced UI (D7)

    private func withEnhancedUIOff<T>(_ body: () -> T) -> T {
        let wasOn = (Self.copy(appElement, Self.enhancedUserInterface) as? Bool) == true
        if wasOn {
            AXUIElementSetAttributeValue(appElement, Self.enhancedUserInterface as CFString, kCFBooleanFalse)
        }
        let result = body()
        let assistive = NSWorkspace.shared.isVoiceOverEnabled || NSWorkspace.shared.isSwitchControlEnabled
        if wasOn, EnhancedUIPolicy.restoresAfterMove(bundleID: bundleID, assistiveTechnologyOn: assistive) {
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

    private func record(_ call: LogEvent.AXCall, _ error: AXError,
                        into failures: inout [(LogEvent.AXCall, AXError)]) {
        if error != .success { failures.append((call, error)) }
    }

    // MARK: Reads

    private static func copy(_ element: AXUIElement, _ attribute: String) -> AnyObject? {
        var value: AnyObject?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else { return nil }
        return value
    }

    private static func element(_ element: AXUIElement, _ attribute: String) -> AXUIElement? {
        guard let value = copy(element, attribute), CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }

    private static func elements(_ element: AXUIElement, _ attribute: String) -> [AXUIElement]? {
        copy(element, attribute) as? [AXUIElement]
    }

    private static func string(_ element: AXUIElement, _ attribute: String) -> String? {
        copy(element, attribute) as? String
    }

    /// Checks the value's type before reading it, as Rectangle's `AXValue.toValue` does.
    private static func value<T>(_ element: AXUIElement, _ attribute: String, type: AXValueType) -> T? {
        guard let raw = copy(element, attribute), CFGetTypeID(raw) == AXValueGetTypeID() else { return nil }
        let axValue = raw as! AXValue
        guard AXValueGetType(axValue) == type else { return nil }
        let pointer = UnsafeMutablePointer<T>.allocate(capacity: 1)
        defer { pointer.deallocate() }
        return AXValueGetValue(axValue, type, pointer) ? pointer.pointee : nil
    }

    /// The system-wide focused element's window, if that window belongs to `pid`.
    private static func systemWideFocusedWindow(pid: pid_t) -> AXUIElement? {
        let systemWide = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(systemWide, messagingTimeout)
        guard let focused = element(systemWide, kAXFocusedUIElementAttribute) else { return nil }
        let window = string(focused, kAXRoleAttribute) == kAXWindowRole
            ? focused
            : element(focused, kAXWindowAttribute)
        guard let window else { return nil }
        var windowPID: pid_t = 0
        guard AXUIElementGetPid(window, &windowPID) == .success, windowPID == pid else { return nil }
        return window
    }
}
