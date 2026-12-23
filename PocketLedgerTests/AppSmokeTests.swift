import Testing
import Foundation

@Test func hostAppHasExpectedIdentifier() {
    #expect(Bundle.main.bundleIdentifier == "com.imranishaq.pocketledger")
}
