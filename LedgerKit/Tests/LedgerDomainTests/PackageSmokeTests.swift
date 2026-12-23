import Testing
@testable import LedgerDomain

@Test func domainModuleLoads() {
    #expect(String(describing: LedgerDomain.self) == "LedgerDomain")
}
