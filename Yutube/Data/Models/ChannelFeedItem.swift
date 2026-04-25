import Foundation

struct ChannelFeedItem: Identifiable, Hashable {
    let videoId: String
    let title: String
    let channelId: String
    let channelTitle: String
    let publishedAt: Date
    let thumbnailURL: URL?
    let description: String?

    var id: String { videoId }

    var watchURL: URL {
        URL(string: "https://www.youtube.com/watch?v=\(videoId)")!
    }
}
