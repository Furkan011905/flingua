import SwiftUI

struct HistoryView: View {
    @State private var entries: [LearnedEntry] = []
    @State private var searchText: String = ""

    private var filteredEntries: [LearnedEntry] {
        guard !searchText.isEmpty else { return entries }
        return entries.filter {
            $0.turkish.localizedCaseInsensitiveContains(searchText) ||
            $0.english.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if filteredEntries.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "text.bubble")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Text("Henüz kaydedilmiş cümle yok")
                            .font(.headline)
                        Text("Klavyeyle yazdığın cümlelerin Türkçe-İngilizce karşılıkları burada birikir.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(filteredEntries) { entry in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(entry.turkish)
                                .font(.body)
                            Text(entry.english)
                                .font(.subheadline)
                                .foregroundStyle(Color.accentColor)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Öğrenilenler")
            .searchable(text: $searchText, prompt: "Türkçe veya İngilizce ara")
            .toolbar {
                if !entries.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Temizle", role: .destructive) {
                            SharedSettingsStore.shared.clearHistory()
                            entries = []
                        }
                    }
                }
            }
            .onAppear {
                entries = SharedSettingsStore.shared.loadHistory()
            }
        }
    }
}
