import SwiftUI

@main
struct OfflineSaverApp: App {
    @StateObject private var queue = DownloadQueue()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(queue)
                .onOpenURL { url in
                    queue.handleIncoming(url: url)
                }
        }
    }
}
