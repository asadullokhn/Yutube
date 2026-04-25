import SwiftUI

struct HomeView: View {
    @State private var showSearch = false

    var body: some View {
        YouTubeWebView(url: URL(string: "https://m.youtube.com/")!)
            .ignoresSafeArea(edges: .bottom)
            .navigationTitle("Home")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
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
