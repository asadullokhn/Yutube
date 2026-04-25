import Foundation
import SwiftData

@Model
final class Subscription {
    @Attribute(.unique) var channelId: String
    var handle: String?
    var title: String
    var thumbnailURL: String?
    var addedAt: Date
    var lastFetched: Date?

    init(channelId: String, handle: String?, title: String, thumbnailURL: String? = nil) {
        self.channelId = channelId
        self.handle = handle
        self.title = title
        self.thumbnailURL = thumbnailURL
        self.addedAt = Date()
        self.lastFetched = nil
    }
}
