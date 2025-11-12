import SwiftUI

@main
struct CoveApp: App {
    @StateObject private var messageManager = MessageManager()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(messageManager)
        }
    }
}
