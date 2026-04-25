import SwiftUI
import SwiftData
import AVFoundation

@main
struct YutubeApp: App {
    let container: ModelContainer

    init() {
        do {
            container = try ModelContainer(
                for: Subscription.self, WatchedVideo.self,
                configurations: ModelConfiguration(isStoredInMemoryOnly: false)
            )
        } catch {
            fatalError("SwiftData container failed: \(error)")
        }

        configureAudioSession()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .modelContainer(container)
                .task { await ContentBlocker.shared.installIfNeeded() }
                .onOpenURL(perform: handleIncomingURL)
                .task { handleLaunchArguments() }
        }
    }

    private func handleLaunchArguments() {
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-watchVideo"), i + 1 < args.count {
            let id = args[i + 1]
            DeepLinkRouter.shared.requestedVideoId = id
        }
    }

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .moviePlayback, options: [])
        try? session.setActive(true, options: [])
    }

    private func handleIncomingURL(_ url: URL) {
        guard let videoId = YouTubeURL.videoId(from: url) else { return }
        DeepLinkRouter.shared.requestedVideoId = videoId
    }
}

@MainActor
@Observable
final class DeepLinkRouter {
    static let shared = DeepLinkRouter()
    var requestedVideoId: String?
}
