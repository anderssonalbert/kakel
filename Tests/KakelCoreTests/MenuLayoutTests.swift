import KakelCore
import Testing

/// The menu lists every action once, in groups.
struct MenuLayoutTests {
    @Test("Every action appears in the menu exactly once")
    func everyActionOnce() {
        let listed = MenuLayout.groups.flatMap { $0 }
        #expect(listed.count == WindowAction.allCases.count)
        #expect(Set(listed) == Set(WindowAction.allCases))
    }
}
