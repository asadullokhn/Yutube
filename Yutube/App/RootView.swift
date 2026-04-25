import SwiftUI

struct RootView: View {
    enum Tab: Hashable, CaseIterable {
        case home, library, settings

        var label: String {
            switch self {
            case .home: return "Home"
            case .library: return "Library"
            case .settings: return "Settings"
            }
        }

        var icon: String {
            switch self {
            case .home: return "house"
            case .library: return "books.vertical"
            case .settings: return "gearshape"
            }
        }
    }

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var selected: Tab = .home
    @State private var deepLink = DeepLinkRouter.shared
    @State private var watchVideoId: String?

    var body: some View {
        Group {
            if horizontalSizeClass == .regular {
                splitView
            } else {
                phoneLayout
            }
        }
        .onChange(of: deepLink.requestedVideoId) { _, newValue in
            if let id = newValue {
                watchVideoId = id
                deepLink.requestedVideoId = nil
            }
        }
        .fullScreenCover(item: Binding(
            get: { watchVideoId.map { VideoIdBox(id: $0) } },
            set: { watchVideoId = $0?.id }
        )) { box in
            WatchView(videoId: box.id)
        }
    }

    private var phoneLayout: some View {
        VStack(spacing: 0) {
            topTabBar

            ZStack {
                NavigationStack { HomeView() }
                    .opacity(selected == .home ? 1 : 0)
                    .allowsHitTesting(selected == .home)
                NavigationStack { LibraryRootView() }
                    .opacity(selected == .library ? 1 : 0)
                    .allowsHitTesting(selected == .library)
                NavigationStack { SettingsView() }
                    .opacity(selected == .settings ? 1 : 0)
                    .allowsHitTesting(selected == .settings)
            }
        }
    }

    private var topTabBar: some View {
        HStack(spacing: 0) {
            ForEach(Tab.allCases, id: \.self) { tab in
                Button {
                    selected = tab
                } label: {
                    VStack(spacing: 2) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 18, weight: .regular))
                        Text(tab.label)
                            .font(.caption2)
                    }
                    .foregroundStyle(selected == tab ? Color.accentColor : Color.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .background(.bar)
        .overlay(alignment: .bottom) { Divider() }
    }

    private var splitView: some View {
        NavigationSplitView {
            List {
                NavigationLink { HomeView() } label: { Label("Home", systemImage: "house") }
                NavigationLink { LibraryRootView() } label: { Label("Library", systemImage: "books.vertical") }
                NavigationLink { SettingsView() } label: { Label("Settings", systemImage: "gearshape") }
            }
            .navigationTitle("Yutube")
            .listStyle(.sidebar)
        } detail: {
            HomeView()
        }
    }
}

private struct VideoIdBox: Identifiable {
    let id: String
}
