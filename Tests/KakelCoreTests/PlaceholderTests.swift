import KakelCore
import Testing

@Test("KakelCore builds and its tests run")
func coreModuleLoads() {
    #expect(Placeholder.moduleName == "KakelCore")
}
