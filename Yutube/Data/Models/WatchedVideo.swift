import Foundation
import SwiftData

@Model
final class WatchedVideo {
    @Attribute(.unique) var videoId: String
    var title: String
    var channelTitle: String?
    var thumbnailURL: String?
    var watchedAt: Date

    init(videoId: String, title: String, channelTitle: String? = nil, thumbnailURL: String? = nil) {
        self.videoId = videoId
        self.title = title
        self.channelTitle = channelTitle
        self.thumbnailURL = thumbnailURL
        self.watchedAt = Date()
    }
}
