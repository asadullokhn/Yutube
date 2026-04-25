import SwiftUI

struct LibraryRootView: View {
    enum Section: String, CaseIterable, Identifiable {
        case subscriptions = "Subscriptions"
        case history = "History"
        var id: Self { self }
    }

    @State private var section: Section = .subscriptions

    var body: some View {
        VStack(spacing: 0) {
            Picker("", selection: $section) {
                ForEach(Section.allCases) { s in Text(s.rawValue).tag(s) }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.vertical, 8)

            Group {
                switch section {
                case .subscriptions: SubsView()
                case .history: LibraryView()
                }
            }
        }
        .navigationTitle("Library")
    }
}
