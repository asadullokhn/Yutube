import Foundation

enum RSSError: Error {
    case badStatus(Int)
    case parseFailed
}

struct YouTubeRSSClient {
    var session: URLSession = .shared

    func fetchFeed(channelId: String) async throws -> [ChannelFeedItem] {
        let url = URL(string: "https://www.youtube.com/feeds/videos.xml?channel_id=\(channelId)")!
        var request = URLRequest(url: url)
        request.setValue("Yutube/1.0 (+https://github.com/asadullohn)", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw RSSError.badStatus((response as? HTTPURLResponse)?.statusCode ?? -1)
        }
        let parser = ChannelFeedXMLParser()
        guard let items = parser.parse(data: data) else {
            throw RSSError.parseFailed
        }
        return items
    }
}

private final class ChannelFeedXMLParser: NSObject, XMLParserDelegate {
    private var items: [ChannelFeedItem] = []
    private var feedChannelTitle: String = ""
    private var feedChannelId: String = ""

    private var current: PartialItem?
    private var elementPath: [String] = []
    private var buffer: String = ""
    private var inEntry = false

    func parse(data: Data) -> [ChannelFeedItem]? {
        let parser = XMLParser(data: data)
        parser.delegate = self
        guard parser.parse() else { return nil }
        return items
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String : String] = [:]) {
        elementPath.append(elementName)
        buffer = ""
        if elementName == "entry" {
            inEntry = true
            current = PartialItem()
        }
        if inEntry, elementName == "media:thumbnail", let urlString = attributeDict["url"] {
            current?.thumbnailURL = URL(string: urlString)
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        buffer.append(string)
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        defer { elementPath.removeLast() }
        let value = buffer.trimmingCharacters(in: .whitespacesAndNewlines)

        if !inEntry {
            switch elementName {
            case "yt:channelId":
                feedChannelId = value
            case "title" where elementPath.dropLast().last == "feed":
                feedChannelTitle = value
            default:
                break
            }
            return
        }

        guard var item = current else { return }

        switch elementName {
        case "yt:videoId":
            item.videoId = value
        case "yt:channelId":
            item.channelId = value
        case "title":
            if elementPath.dropLast().last == "entry" { item.title = value }
        case "name":
            if elementPath.contains("author") { item.channelTitle = value }
        case "published":
            item.publishedAt = ISO8601DateFormatter().date(from: value)
        case "media:description":
            item.description = value
        case "entry":
            if let videoId = item.videoId, !videoId.isEmpty {
                let resolvedChannelId = item.channelId ?? feedChannelId
                let resolvedChannelTitle = item.channelTitle ?? feedChannelTitle
                items.append(ChannelFeedItem(
                    videoId: videoId,
                    title: item.title ?? "",
                    channelId: resolvedChannelId,
                    channelTitle: resolvedChannelTitle,
                    publishedAt: item.publishedAt ?? Date.distantPast,
                    thumbnailURL: item.thumbnailURL,
                    description: item.description
                ))
            }
            inEntry = false
            current = nil
            return
        default:
            break
        }
        current = item
    }
}

private struct PartialItem {
    var videoId: String?
    var title: String?
    var channelId: String?
    var channelTitle: String?
    var publishedAt: Date?
    var thumbnailURL: URL?
    var description: String?
}
