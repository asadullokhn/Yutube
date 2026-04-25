import SwiftUI
import SwiftData

struct SubsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Subscription.title) private var subscriptions: [Subscription]
    @State private var model = SubsViewModel()
    @State private var showingAdd = false
    @State private var watchVideoId: String?

    var body: some View {
        Group {
            if subscriptions.isEmpty {
                emptyState
            } else {
                feedList
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showingAdd = true } label: {
                    Image(systemName: "plus.circle.fill")
                }
            }
            if !subscriptions.isEmpty {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        ForEach(subscriptions) { sub in
                            Button(role: .destructive) {
                                context.delete(sub)
                                Task { await model.refresh(subs: subscriptions) }
                            } label: {
                                Label("Remove \(sub.title)", systemImage: "minus.circle")
                            }
                        }
                    } label: {
                        Image(systemName: "person.2")
                    }
                }
            }
        }
        .sheet(isPresented: $showingAdd) {
            AddSubscriptionView()
        }
        .task(id: subscriptions.count) {
            await model.refresh(subs: subscriptions)
        }
        .refreshable {
            await model.refresh(subs: subscriptions, force: true)
        }
        .fullScreenCover(item: Binding(
            get: { watchVideoId.map { IdBox(id: $0) } },
            set: { watchVideoId = $0?.id }
        )) { box in
            WatchView(videoId: box.id)
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No subscriptions", systemImage: "rectangle.stack.badge.plus")
        } description: {
            Text("Add a YouTube channel by handle (@MKBHD) or URL.\nYour feed will appear here, in chronological order — no algorithm.")
        } actions: {
            Button { showingAdd = true } label: {
                Label("Add channel", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var feedList: some View {
        List {
            if model.isLoading && model.items.isEmpty {
                ForEach(0..<6, id: \.self) { _ in
                    HStack {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(.gray.opacity(0.2))
                            .frame(width: 120, height: 68)
                        VStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 4).fill(.gray.opacity(0.2)).frame(height: 12)
                            RoundedRectangle(cornerRadius: 4).fill(.gray.opacity(0.2)).frame(width: 100, height: 10)
                        }
                    }
                    .redacted(reason: .placeholder)
                }
            } else {
                ForEach(model.items) { item in
                    Button { watchVideoId = item.videoId } label: {
                        FeedItemRow(item: item)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .listStyle(.plain)
        .overlay(alignment: .top) {
            if model.isLoading && !model.items.isEmpty {
                ProgressView().padding(.top, 4)
            }
        }
    }
}

private struct IdBox: Identifiable { let id: String }

struct FeedItemRow: View {
    let item: ChannelFeedItem

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            AsyncImage(url: item.thumbnailURL) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().aspectRatio(16/9, contentMode: .fill)
                default:
                    Rectangle().fill(.gray.opacity(0.2))
                }
            }
            .frame(width: 140, height: 79)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(.subheadline)
                    .lineLimit(2)
                Text(item.channelTitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(item.publishedAt, format: .relative(presentation: .named))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
