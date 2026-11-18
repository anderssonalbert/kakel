import KakelCore
import Testing

/// Shortcuts are shown the way macOS shows them.
struct ShortcutFormatTests {
    private let ctrlOpt = KeyModifier.control | KeyModifier.option

    @Test("Modifiers appear in macOS order: ⌃⌥⇧⌘")
    func modifierOrder() {
        #expect(ShortcutFormat.modifierSymbols(KeyModifier.all) == "⌃⌥⇧⌘")
        #expect(ShortcutFormat.modifierSymbols(KeyModifier.shift | KeyModifier.command) == "⇧⌘")
        #expect(ShortcutFormat.modifierSymbols(0) == "")
    }

    @Test("Arrow and Return shortcuts show their symbols")
    func specialKeys() {
        #expect(ShortcutFormat.text(KeyCombo(keyCode: KeyCode.upArrow, modifiers: ctrlOpt), character: nil) == "⌃⌥↑")
        #expect(ShortcutFormat.text(KeyCombo(keyCode: KeyCode.returnKey, modifiers: ctrlOpt), character: "\r") == "⌃⌥↩")
        #expect(ShortcutFormat.text(KeyCombo(keyCode: KeyCode.delete, modifiers: ctrlOpt), character: nil) == "⌃⌥⌫")
    }

    @Test("Letter keys show the character from the keyboard layout, in capitals")
    func letters() {
        #expect(ShortcutFormat.text(KeyCombo(keyCode: KeyCode.u, modifiers: ctrlOpt), character: "u") == "⌃⌥U")
        #expect(ShortcutFormat.text(KeyCombo(keyCode: 41, modifiers: ctrlOpt), character: "ö") == "⌃⌥Ö")
    }

    @Test("A key with no known name still shows something")
    func unknownKey() {
        #expect(ShortcutFormat.text(KeyCombo(keyCode: 93, modifiers: KeyModifier.control), character: nil) == "⌃Key 93")
    }
}
