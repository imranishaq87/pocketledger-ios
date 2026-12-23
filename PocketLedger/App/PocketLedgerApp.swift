import SwiftUI

@main
struct PocketLedgerApp: App {
    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-design-gallery") {
                DesignGallery()
            } else {
                Text(verbatim: "PocketLedger")
            }
            #else
            Text(verbatim: "PocketLedger")
            #endif
        }
    }
}
