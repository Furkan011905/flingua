import SwiftUI

struct SetupGuideView: View {
    @State private var testMessage: String = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Türkçe Yaz, İngilizcesini Gör")
                            .font(.headline)
                        Text("Mesajların karşı tarafa tamamen senin yazdığın Türkçe haliyle gider. Klavyenin üst çubuğunda ise yazdıklarının anlık İngilizce karşılığını görürsün.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }

                Section("Klavyeyi Etkinleştirme") {
                    StepRow(number: 1, title: "Ayarlar'ı Aç", detail: "Ayarlar → Genel → Klavye → Klavyeler yoluna git.")
                    StepRow(number: 2, title: "Klavye Ekle", detail: "\"Yeni Klavye Ekle...\" seçeneğinden LinguaKey'i seç.")
                    StepRow(number: 3, title: "Tam Erişime İzin Ver", detail: "Cümle sonu bağlamsal düzeltme ve öğrenme geçmişi için \"Tam Erişime İzin Ver\"i aç.")
                    StepRow(number: 4, title: "Dillerden Seç", detail: "Mesaj yazarken sol alttaki dünya (🌐) simgesine basılı tutup LinguaKey TR-EN'i seç.")

                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Label("iOS Ayarlarını Aç", systemImage: "arrow.up.forward.app")
                    }
                }

                Section("Burada Test Et") {
                    TextField("Türkçe bir şeyler yazmayı dene...", text: $testMessage, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .navigationTitle("LinguaKey")
        }
    }
}

private struct StepRow: View {
    let number: Int
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.caption.bold())
                .frame(width: 24, height: 24)
                .background(Color.accentColor.opacity(0.15))
                .foregroundStyle(Color.accentColor)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}
