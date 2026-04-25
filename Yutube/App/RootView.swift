import SwiftUI

struct RootView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var deepLink = DeepLinkRouter.shared
    @State private var watchVideoId: String?

    var body: some View {
        Group {
            if horizontalSizeClass == .regular {
                splitView
            } else {
                tabView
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

    private var tabView: some View {
        TabView {
            NavigationStack { HomeView() }
                .tabItem { Label("Home", systemImage: "house") }
            NavigationStack { LibraryRootView() }
                .tabItem { Label("Library", systemImage: "books.vertical") }
            NavigationStack { SettingsView() }
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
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
