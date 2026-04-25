import SwiftUI
import SwiftData

struct AddSubscriptionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var input: String = ""
    @State private var isResolving = false
    @State private var errorMessage: String?
    @FocusState private var inputFocused: Bool

    private let resolver = ChannelResolver()

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("@handle or channel URL", text: $input)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                        .focused($inputFocused)
                        .submitLabel(.done)
                        .onSubmit { Task { await submit() } }
                } header: {
                    Text("Add channel")
                } footer: {
                    Text("Examples: @MKBHD · https://youtube.com/@LinusTechTips · UC...")
                }

                if let errorMessage {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("New subscription")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await submit() }
                    } label: {
                        if isResolving { ProgressView() } else { Text("Add") }
                    }
                    .disabled(input.trimmingCharacters(in: .whitespaces).isEmpty || isResolving)
                }
            }
            .onAppear { inputFocused = true }
        }
    }

    private func submit() async {
        let value = input.trimmingCharacters(in: .whitespaces)
        guard !value.isEmpty else { return }
        isResolving = true
        defer { isResolving = false }
        errorMessage = nil

        do {
            let resolved = try await resolver.resolve(input: value)
            let resolvedId = resolved.channelId

            let descriptor = FetchDescriptor<Subscription>(predicate: #Predicate { $0.channelId == resolvedId })
            if (try? context.fetch(descriptor))?.isEmpty == false {
                errorMessage = "Already subscribed to \(resolved.title)."
                return
            }

            let sub = Subscription(
                channelId: resolved.channelId,
                handle: resolved.handle,
                title: resolved.title,
                thumbnailURL: resolved.thumbnailURL
            )
            context.insert(sub)
            try? context.save()
            dismiss()
        } catch {
            errorMessage = "Couldn't find that channel. Check the handle or URL."
        }
    }
}
