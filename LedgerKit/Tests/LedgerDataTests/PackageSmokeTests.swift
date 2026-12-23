import Testing
@testable import LedgerData

@Test func dataModuleLoads() {
    #expect(String(describing: LedgerData.self) == "LedgerData")
}
