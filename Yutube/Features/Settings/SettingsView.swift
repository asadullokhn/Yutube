import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var context
    @Query private var subscriptions: [Subscription]
    @Query private var watched: [WatchedVideo]
    @AppStorage("preferDesktopSite") private var preferDesktopSite = false
    @State private var showingClearConfirm = false

    var body: some View {
        Form {
            Section("Reading") {
                Toggle("Prefer desktop YouTube", isOn: $preferDesktopSite)
                Text(preferDesktopSite
                     ? "Pages load www.youtube.com (desktop layout)."
                     : "Pages load m.youtube.com (mobile layout, recommended).")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section("Stats") {
                LabeledContent("Subscriptions") { Text("\(subscriptions.count)") }
                LabeledContent("History entries") { Text("\(watched.count)") }
            }

            Section("Privacy") {
                Button(role: .destructive) {
                    showingClearConfirm = true
                } label: {
                    Label("Clear watch history", systemImage: "trash")
                }
                .disabled(watched.isEmpty)
            }

            Section("About") {
                LabeledContent("Version") {
                    Text(Bundle.main.shortVersion)
                }
                Link("Why no App Store",
                     destination: URL(string: "https://developer.apple.com/app-store/review/guidelines/#legal")!)
            }

            Section {
                Text("Yutube renders YouTube via WebKit with a content blocker that strips ads, Shorts, and dopamine-loop UI. No login. No tracking. No App Store.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Settings")
        .confirmationDialog("Clear watch history?", isPresented: $showingClearConfirm, titleVisibility: .visible) {
            Button("Clear", role: .destructive) {
                for w in watched { context.delete(w) }
                try? context.save()
            }
            Button("Cancel", role: .cancel) { }
        }
    }
}

extension Bundle {
    var shortVersion: String {
        (infoDictionary?["CFBundleShortVersionString"] as? String) ?? "0.0"
    }
}
