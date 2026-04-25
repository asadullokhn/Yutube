import Foundation

enum YouTubeURL {
    static func videoId(from url: URL) -> String? {
        // Internal `yutube://watch?v=ID` deep link (also used for sim debugging).
        if url.scheme == "yutube" {
            if let comps = URLComponents(url: url, resolvingAgainstBaseURL: false),
               let v = comps.queryItems?.first(where: { $0.name == "v" })?.value,
               !v.isEmpty {
                return v
            }
            return nil
        }

        guard let host = url.host?.lowercased() else { return nil }

        if host.contains("youtu.be") {
            let id = url.lastPathComponent
            return id.isEmpty ? nil : id
        }

        guard host.contains("youtube.com") else { return nil }

        if url.path == "/watch", let comps = URLComponents(url: url, resolvingAgainstBaseURL: false) {
            return comps.queryItems?.first(where: { $0.name == "v" })?.value
        }

        if url.path.hasPrefix("/shorts/") {
            return String(url.path.dropFirst("/shorts/".count))
        }

        if url.path.hasPrefix("/embed/") {
            return String(url.path.dropFirst("/embed/".count))
        }

        return nil
    }

    static func watchURL(videoId: String) -> URL {
        URL(string: "https://www.youtube.com/watch?v=\(videoId)")!
    }
}
