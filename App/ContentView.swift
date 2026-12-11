import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var queue: DownloadQueue
    @State private var manualURL = ""

    var body: some View {
        NavigationStack {
            VStack {
                HStack {
                    TextField("動画URL", text: $manualURL)
                        .textFieldStyle(.roundedBorder)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    Button("追加") {
                        let trimmed = manualURL.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        queue.add(sourceURL: trimmed, title: nil)
                        manualURL = ""
                    }
                }
                .padding(.horizontal)

                List {
                    ForEach(queue.items) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.title ?? item.sourceURL)
                                .lineLimit(2)
                            Text(item.status.label)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if let message = item.message {
                                Text(message)
                                    .font(.caption)
                                    .foregroundStyle(.red)
                            }
                        }
                    }
                    .onDelete { queue.remove(at: $0) }
                }
            }
            .navigationTitle("OfflineSaver")
        }
    }
}
