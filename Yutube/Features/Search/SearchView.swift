import SwiftUI

struct SearchView: View {
    @State private var query: String = ""
    @State private var submittedQuery: String?

    var body: some View {
        ZStack {
            if let q = submittedQuery, !q.isEmpty, let url = searchURL(q) {
                YouTubeWebView(url: url)
                    .id(q)
                    .ignoresSafeArea(edges: .bottom)
            } else {
                ContentUnavailableView {
                    Label("Search YouTube", systemImage: "magnifyingglass")
                } description: {
                    Text("Type a query above. Results show without ads or Shorts.")
                }
            }
        }
        .navigationTitle("Search")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, prompt: "Search YouTube")
        .onSubmit(of: .search) {
            let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return }
            submittedQuery = trimmed
        }
    }

    private func searchURL(_ q: String) -> URL? {
        var comps = URLComponents(string: "https://m.youtube.com/results")
        comps?.queryItems = [URLQueryItem(name: "search_query", value: q)]
        return comps?.url
    }
}
