import SwiftUI
import SwiftData

struct LibraryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \WatchedVideo.watchedAt, order: .reverse) private var watched: [WatchedVideo]
    @State private var watchVideoId: String?

    var body: some View {
        Group {
            if watched.isEmpty {
                ContentUnavailableView {
                    Label("Nothing watched yet", systemImage: "books.vertical")
                } description: {
                    Text("Videos you play will be remembered here, locally.")
                }
            } else {
                List {
                    ForEach(watched) { item in
                        Button { watchVideoId = item.videoId } label: {
                            HStack(alignment: .top, spacing: 12) {
                                AsyncImage(url: thumbnailURL(for: item)) { phase in
                                    switch phase {
                                    case .success(let img): img.resizable().aspectRatio(16/9, contentMode: .fill)
                                    default: Rectangle().fill(.gray.opacity(0.2))
                                    }
                                }
                                .frame(width: 140, height: 79)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.title).font(.subheadline).lineLimit(2)
                                    if let channel = item.channelTitle {
                                        Text(channel).font(.caption).foregroundStyle(.secondary)
                                    }
                                    Text(item.watchedAt, format: .relative(presentation: .named))
                                        .font(.caption2).foregroundStyle(.secondary)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    .onDelete(perform: delete)
                }
                .listStyle(.plain)
            }
        }
        .toolbar {
            if !watched.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button(role: .destructive) { clearAll() } label: {
                            Label("Clear history", systemImage: "trash")
                        }
                    } label: { Image(systemName: "ellipsis.circle") }
                }
            }
        }
        .fullScreenCover(item: Binding(
            get: { watchVideoId.map { IdBox(id: $0) } },
            set: { watchVideoId = $0?.id }
        )) { box in
            WatchView(videoId: box.id)
        }
    }

    private func thumbnailURL(for item: WatchedVideo) -> URL? {
        if let s = item.thumbnailURL, let u = URL(string: s) { return u }
        return URL(string: "https://i.ytimg.com/vi/\(item.videoId)/hqdefault.jpg")
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets { context.delete(watched[index]) }
    }

    private func clearAll() {
        for item in watched { context.delete(item) }
    }
}

private struct IdBox: Identifiable { let id: String }
