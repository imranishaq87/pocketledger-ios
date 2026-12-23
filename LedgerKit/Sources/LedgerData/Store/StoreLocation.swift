import Foundation

public enum StoreLocation: Sendable {
    case applicationSupport
    case file(URL)
    case inMemory
}
