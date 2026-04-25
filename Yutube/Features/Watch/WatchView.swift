import SwiftUI
import SwiftData
import WebKit

struct WatchView: View {
    let videoId: String
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var webViewRef: WeakBox<WKWebView> = WeakBox()

    var body: some View {
        NavigationStack {
            YouTubeWebView(
                url: YouTubeURL.watchURL(videoId: videoId),
                onWatchPage: { id, title in
                    recordWatched(id: id, title: title)
                },
                bind: { webView in
                    webViewRef.value = webView
                }
            )
            .ignoresSafeArea(edges: .bottom)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .symbolRenderingMode(.hierarchical)
                            .font(.title2)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        triggerPiP()
                    } label: {
                        Image(systemName: "pip.enter")
                    }
                    .accessibilityLabel("Picture in picture")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            UIPasteboard.general.string = YouTubeURL.watchURL(videoId: videoId).absoluteString
                        } label: { Label("Copy link", systemImage: "link") }
                        ShareLink(item: YouTubeURL.watchURL(videoId: videoId)) {
                            Label("Share", systemImage: "square.and.arrow.up")
                        }
                        Button {
                            UIApplication.shared.open(YouTubeURL.watchURL(videoId: videoId))
                        } label: { Label("Open in Safari", systemImage: "safari") }
                    } label: { Image(systemName: "ellipsis.circle") }
                }
            }
        }
    }

    private func triggerPiP() {
        guard let webView = webViewRef.value else { return }
        webView.evaluateJavaScript(WebPiP.triggerScript) { result, error in
            if let error {
                print("Yutube PiP error: \(error)")
            } else if let s = result as? String {
                print("Yutube PiP: \(s)")
            }
        }
    }

    private func recordWatched(id: String, title: String?) {
        let descriptor = FetchDescriptor<WatchedVideo>(predicate: #Predicate { $0.videoId == id })
        if let existing = (try? context.fetch(descriptor))?.first {
            existing.watchedAt = Date()
            if let title, existing.title.isEmpty { existing.title = title }
        } else {
            let entry = WatchedVideo(
                videoId: id,
                title: title ?? "",
                channelTitle: nil,
                thumbnailURL: "https://i.ytimg.com/vi/\(id)/hqdefault.jpg"
            )
            context.insert(entry)
        }
        try? context.save()
    }
}

@MainActor
final class WeakBox<T: AnyObject> {
    weak var value: T?
}
