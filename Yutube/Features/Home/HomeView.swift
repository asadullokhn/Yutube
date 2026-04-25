import SwiftUI
import WebKit

struct HomeView: View {
    @State private var showSearch = false
    @State private var webViewRef = WeakBox<WKWebView>()

    var body: some View {
        YouTubeWebView(
            url: URL(string: "https://m.youtube.com/")!,
            bind: { webView in webViewRef.value = webView }
        )
        .ignoresSafeArea(edges: .bottom)
        .navigationTitle("Home")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    webViewRef.value?.reload()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .accessibilityLabel("Reload")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showSearch = true
                } label: {
                    Image(systemName: "magnifyingglass")
                }
                .accessibilityLabel("Search")
            }
        }
        .sheet(isPresented: $showSearch) {
            NavigationStack {
                SearchView()
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Done") { showSearch = false }
                        }
                    }
            }
        }
    }
}
