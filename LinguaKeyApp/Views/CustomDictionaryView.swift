import SwiftUI

struct CustomDictionaryView: View {
    @State private var entries: [CustomDictionaryEntry] = []
    @State private var newTurkish: String = ""
    @State private var newEnglish: String = ""

    var body: some View {
        NavigationStack {
            List {
                Section("Yeni Kelime veya Kalıp Ekle") {
                    TextField("Türkçe (ör. kanka, hallederiz)", text: $newTurkish)
                        .textInputAutocapitalization(.never)
                    TextField("İngilizce karşılığı (ör. bro, we'll handle it)", text: $newEnglish)
                        .textInputAutocapitalization(.never)

                    Button {
                        SharedSettingsStore.shared.addCustomEntry(turkish: newTurkish, english: newEnglish)
                        newTurkish = ""
                        newEnglish = ""
                        entries = SharedSettingsStore.shared.loadCustomDictionary()
                    } label: {
                        Label("Sözlüğe Ekle", systemImage: "plus.circle.fill")
                    }
                    .disabled(newTurkish.trimmingCharacters(in: .whitespaces).isEmpty || newEnglish.trimmingCharacters(in: .whitespaces).isEmpty)
                }

                Section("Özel Sözlüğüm (\(entries.count))") {
                    if entries.isEmpty {
                        Text("Eklediğin kelimeler ve kalıplar anlık çeviride en yüksek öncelikle kullanılır.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(entries) { entry in
                            HStack {
                                Text(entry.turkish)
                                    .font(.body)
                                Spacer()
                                Text(entry.english)
                                    .font(.subheadline)
                                    .foregroundStyle(Color.accentColor)
                            }
                        }
                        .onDelete { indexSet in
                            for index in indexSet {
                                SharedSettingsStore.shared.deleteCustomEntry(id: entries[index].id)
                            }
                            entries = SharedSettingsStore.shared.loadCustomDictionary()
                        }
                    }
                }
            }
            .navigationTitle("Özel Sözlük")
            .onAppear {
                entries = SharedSettingsStore.shared.loadCustomDictionary()
            }
        }
    }
}
