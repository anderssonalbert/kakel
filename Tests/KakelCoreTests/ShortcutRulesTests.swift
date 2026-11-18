import KakelCore
import Testing

/// Kakel refuses shortcuts that would break typing, other apps, or another Kakel action.
struct ShortcutRulesTests {
    private let cmd = KeyModifier.command
    private let ctrl = KeyModifier.control
    private let opt = KeyModifier.option
    private let shift = KeyModifier.shift
    /// C (`kVK_ANSI_C`).
    private let keyC: UInt32 = 8
    /// F5 (`kVK_F5`).
    private let f5Key: UInt32 = 96

    private var defaults: [WindowAction: KeyCombo] {
        Dictionary(uniqueKeysWithValues: WindowAction.allCases.compactMap { action in
            action.defaultShortcut.map { (action, $0) }
        })
    }

    @Test("No default shortcut blocks typing or a standard app shortcut", arguments: WindowAction.allCases)
    func defaultsAreValid(action: WindowAction) {
        guard let combo = action.defaultShortcut else { return }
        #expect(ShortcutRules.keyProblem(combo) == nil)
    }

    @Test("Each default shortcut runs exactly one action")
    func defaultsAreUnique() {
        #expect(ShortcutRules.duplicates(in: defaults).isEmpty)
    }

    @Test("A shortcut another action uses is refused and names that action")
    func duplicateIsFound() {
        let leftHalfKeys = KeyCombo(keyCode: KeyCode.upArrow, modifiers: ctrl | opt)
        let problem = ShortcutRules.problem(leftHalfKeys, for: .maximize, assigned: defaults)
        #expect(problem == .usedBy(.leftHalf))
        #expect(problem?.message == "Left Half already uses this shortcut.")
    }

    @Test("An action may keep its own shortcut")
    func ownShortcutIsAllowed() {
        let leftHalfKeys = KeyCombo(keyCode: KeyCode.upArrow, modifiers: ctrl | opt)
        #expect(ShortcutRules.problem(leftHalfKeys, for: .leftHalf, assigned: defaults) == nil)
    }

    @Test("The duplicate warning names every action that shares a shortcut")
    func duplicatesAreGrouped() {
        var assigned = defaults
        assigned[.almostMaximize] = assigned[.maximize]
        #expect(ShortcutRules.duplicates(in: assigned) == [[.maximize, .almostMaximize]])
    }

    @Test("The menu warning names the actions that share a shortcut")
    func warningText() {
        #expect(ShortcutRules.warning(for: [.leftHalf, .maximize]) == "Left Half and Maximize share a shortcut")
        #expect(ShortcutRules.warning(for: [.leftHalf, .maximize, .center])
            == "Left Half, Maximize and Center share a shortcut")
    }

    @Test("Caps Lock and other extra bits do not hide a duplicate")
    func extraBitsIgnored() {
        let withCapsLock = KeyCombo(keyCode: KeyCode.upArrow, modifiers: ctrl | opt | 1024)
        #expect(ShortcutRules.problem(withCapsLock, for: .maximize, assigned: defaults) == .usedBy(.leftHalf))
    }

    @Test("Option alone is refused", arguments: [KeyModifier.option, KeyModifier.shift, KeyModifier.option | KeyModifier.shift])
    func optionOrShiftOnly(modifiers: UInt32) {
        #expect(ShortcutRules.keyProblem(KeyCombo(keyCode: keyC, modifiers: modifiers)) == .optionOrShiftOnly)
    }

    @Test("A key without modifiers is refused")
    func noModifier() {
        #expect(ShortcutRules.keyProblem(KeyCombo(keyCode: KeyCode.k, modifiers: 0)) == .noModifier)
    }

    @Test("⌘C is refused because most apps use it")
    func commandCIsReserved() {
        let problem = ShortcutRules.keyProblem(KeyCombo(keyCode: keyC, modifiers: cmd))
        #expect(problem == .reserved("⌘C"))
        #expect(problem?.message.hasPrefix("⌘C") == true)
    }

    @Test("A reserved key with more modifiers is allowed")
    func reservedWithMoreModifiers() {
        #expect(ShortcutRules.keyProblem(KeyCombo(keyCode: keyC, modifiers: cmd | shift)) == nil)
    }

    @Test("F5 alone is allowed")
    func functionKeyAlone() {
        #expect(ShortcutRules.keyProblem(KeyCombo(keyCode: f5Key, modifiers: 0)) == nil)
    }

    @Test("A modifier key on its own or an out-of-range key is refused")
    func unsupportedKeys() {
        #expect(ShortcutRules.keyProblem(KeyCombo(keyCode: 55, modifiers: cmd)) == .unsupportedKey)
        #expect(ShortcutRules.keyProblem(KeyCombo(keyCode: 200, modifiers: cmd)) == .unsupportedKey)
    }
}

/// The action list stays stable, because its raw values name the stored shortcuts.
struct WindowActionTests {
    @Test("Saved shortcuts stay attached to their actions after an update")
    func stableNames() {
        #expect(WindowAction.allCases.count == 19)
        #expect(WindowAction.leftHalf.rawValue == "leftHalf")
        #expect(WindowAction.previousDisplay.rawValue == "previousDisplay")
        #expect(Set(WindowAction.allCases.map(\.rawValue)).count == 19)
    }

    @Test("A new user gets the author's Rectangle shortcuts")
    func defaults() {
        let ctrlOpt = KeyModifier.control | KeyModifier.option
        #expect(WindowAction.leftHalf.defaultShortcut == KeyCombo(keyCode: KeyCode.upArrow, modifiers: ctrlOpt))
        #expect(WindowAction.rightHalf.defaultShortcut == KeyCombo(keyCode: KeyCode.downArrow, modifiers: ctrlOpt))
        #expect(WindowAction.firstThird.defaultShortcut == KeyCombo(keyCode: KeyCode.leftArrow, modifiers: ctrlOpt))
        #expect(WindowAction.lastTwoThirds.defaultShortcut == KeyCombo(keyCode: KeyCode.rightArrow, modifiers: ctrlOpt))
        #expect(WindowAction.nextDisplay.defaultShortcut
            == KeyCombo(keyCode: KeyCode.rightArrow, modifiers: ctrlOpt | KeyModifier.command))
    }

    @Test("Actions the user left without a shortcut start without one")
    func noDefault() {
        for action in [WindowAction.topHalf, .bottomHalf, .almostMaximize, .center, .restore] {
            #expect(action.defaultShortcut == nil, "\(action)")
        }
        #expect(WindowAction.allCases.compactMap(\.defaultShortcut).count == 14)
    }
}
