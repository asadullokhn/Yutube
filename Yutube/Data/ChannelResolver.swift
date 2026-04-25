import Foundation

enum ChannelResolverError: Error {
    case invalidInput
    case channelNotFound
    case network(Error)
}

struct ResolvedChannel {
    let channelId: String
    let title: String
    let handle: String?
    let thumbnailURL: String?
}

struct ChannelResolver {
    var session: URLSession = .shared

    func resolve(input rawInput: String) async throws -> ResolvedChannel {
        let trimmed = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw ChannelResolverError.invalidInput }

        if let direct = directChannelId(from: trimmed) {
            return try await fetchAndParse(url: URL(string: "https://www.youtube.com/channel/\(direct)")!, fallbackChannelId: direct, fallbackHandle: nil)
        }

        let target = canonicalURL(for: trimmed)
        let handle = extractHandle(from: target)
        return try await fetchAndParse(url: target, fallbackChannelId: nil, fallbackHandle: handle)
    }

    private func directChannelId(from input: String) -> String? {
        if input.hasPrefix("UC"), input.count >= 20 { return input }
        if let url = URL(string: input), url.path.hasPrefix("/channel/") {
            let id = url.path.replacingOccurrences(of: "/channel/", with: "")
            if id.hasPrefix("UC") { return id }
        }
        return nil
    }

    private func canonicalURL(for input: String) -> URL {
        if let url = URL(string: input), let host = url.host, host.contains("youtube.com") {
            return url
        }
        let handle = input.hasPrefix("@") ? input : "@\(input)"
        return URL(string: "https://www.youtube.com/\(handle)")!
    }

    private func extractHandle(from url: URL) -> String? {
        let parts = url.path.split(separator: "/")
        if let first = parts.first, first.hasPrefix("@") {
            return String(first)
        }
        return nil
    }

    private func fetchAndParse(url: URL, fallbackChannelId: String?, fallbackHandle: String?) async throws -> ResolvedChannel {
        var request = URLRequest(url: url)
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1", forHTTPHeaderField: "User-Agent")
        request.setValue("en-US,en;q=0.9", forHTTPHeaderField: "Accept-Language")

        let (data, _) = try await session.data(for: request)
        guard let html = String(data: data, encoding: .utf8) else {
            throw ChannelResolverError.channelNotFound
        }

        let channelId = fallbackChannelId
            ?? firstMatch(in: html, pattern: #"https://www\.youtube\.com/channel/(UC[\w-]{20,})"#)
            ?? firstMatch(in: html, pattern: #""channelId":"(UC[\w-]{20,})""#)
            ?? firstMatch(in: html, pattern: #""externalId":"(UC[\w-]{20,})""#)

        guard let channelId else { throw ChannelResolverError.channelNotFound }

        let title = firstMatch(in: html, pattern: #"<meta property="og:title" content="([^"]+)""#)
            ?? firstMatch(in: html, pattern: #""title":"([^"]+)""#)
            ?? "Channel"

        let thumbnail = firstMatch(in: html, pattern: #"<meta property="og:image" content="([^"]+)""#)

        return ResolvedChannel(
            channelId: channelId,
            title: decodeHTMLEntities(title),
            handle: fallbackHandle,
            thumbnailURL: thumbnail
        )
    }

    private func firstMatch(in text: String, pattern: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else { return nil }
        let range = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, options: [], range: range), match.numberOfRanges > 1,
              let r = Range(match.range(at: 1), in: text) else { return nil }
        return String(text[r])
    }

    private func decodeHTMLEntities(_ string: String) -> String {
        string
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'")
    }
}
