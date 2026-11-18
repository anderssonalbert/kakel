import KakelCore
import Testing

/// The General page tells the user whether Kakel starts at login, and what to do.
struct LoginItemStateTests {
    @Test("A login item waiting for approval shows as on and says where to allow it")
    func requiresApproval() {
        #expect(LoginItemState.requiresApproval.isRequested)
        #expect(LoginItemState.requiresApproval.detail.contains("Login Items"))
    }

    @Test("Only a registered login item shows the toggle as on")
    func toggleState() {
        #expect(LoginItemState.enabled.isRequested)
        #expect(!LoginItemState.off.isRequested)
        #expect(!LoginItemState.notFound.isRequested)
    }

    @Test("A Kakel that was never registered reads as off, not as missing")
    func neverRegistered() {
        #expect(LoginItemState.notFound.detail == LoginItemState.off.detail)
    }
}
