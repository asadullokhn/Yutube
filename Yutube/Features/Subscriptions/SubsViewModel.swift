import Foundation
import SwiftData

@MainActor
@Observable
final class SubsViewModel {
    var items: [ChannelFeedItem] = []
    var isLoading = false
    var error: String?

    private let client = YouTubeRSSClient()
    private var lastRefreshAt: Date?

    func refresh(subs: [Subscription], force: Bool = false) async {
        if !force, let last = lastRefreshAt, Date().timeIntervalSince(last) < 120 {
            return
        }
        guard !subs.isEmpty else {
            items = []
            return
        }
        isLoading = true
        defer { isLoading = false }
        error = nil

        do {
            let results = try await withThrowingTaskGroup(of: [ChannelFeedItem].self) { group in
                for sub in subs {
                    let id = sub.channelId
                    group.addTask { [client] in
                        (try? await client.fetchFeed(channelId: id)) ?? []
                    }
                }
                var merged: [ChannelFeedItem] = []
                for try await batch in group {
                    merged.append(contentsOf: batch)
                }
                return merged
            }
            items = results.sorted { $0.publishedAt > $1.publishedAt }
            lastRefreshAt = Date()
        } catch {
            self.error = error.localizedDescription
        }
    }
}
