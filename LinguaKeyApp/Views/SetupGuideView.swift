import SwiftUI

struct SetupGuideView: View {
    @State private var testMessage: String = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Colorful Hero Card
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 10) {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color.white.opacity(0.2))
                                .frame(width: 44, height: 44)
                                .overlay(
                                    Image(systemName: "character.bubble.fill")
                                        .font(.title3)
                                        .foregroundStyle(.white)
                                )
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Türkçe Yaz, Anında Öğren")
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                Text("10 Dilde Canlı Çeviri Klavyesi")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.85))
                            }
                        }

                        Text("Mesajların karşı tarafa tamamen senin yazdığın Türkçe haliyle gider. Klavyenin üst çubuğunda ise seçtiğin dildeki karşılığını görür ve sesli dinlersin.")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.92))
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        LinearGradient(
                            colors: [Color.indigo, Color.blue, Color.cyan],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .shadow(color: .blue.opacity(0.22), radius: 10, x: 0, y: 5)

                    // Steps Card
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Klavyeyi Etkinleştirme")
                            .font(.headline)

                        StepRow(number: 1, color: .blue, title: "Ayarlar'ı Aç", detail: "Ayarlar → Genel → Klavye → Klavyeler yoluna git.")
                        StepRow(number: 2, color: .indigo, title: "Klavye Ekle", detail: "\"Yeni Klavye Ekle...\" seçeneğinden LinguaKey'i seç.")
                        StepRow(number: 3, color: .purple, title: "Tam Erişime İzin Ver", detail: "Google Translate ve öğrenme geçmişi için \"Tam Erişime İzin Ver\"i aç.")
                        StepRow(number: 4, color: .teal, title: "Dillerden Seç", detail: "Yazarken sol alttaki dünya (🌐) simgesine basılı tutup LinguaKey TR-EN'i seç.")

                        Button {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        } label: {
                            HStack {
                                Image(systemName: "arrow.up.forward.app.fill")
                                Text("iOS Ayarlarını Aç")
                                    .fontWeight(.semibold)
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(Color.indigo)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }
                    .padding(16)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                    // Live Test Box
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Burada Test Et", systemImage: "hand.tap.fill")
                            .font(.headline)
                            .foregroundStyle(.indigo)

                        TextField("Türkçe bir şeyler yazmayı dene...", text: $testMessage, axis: .vertical)
                            .lineLimit(3...6)
                            .padding(12)
                            .background(Color(UIColor.tertiarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .padding(16)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                }
                .padding()
            }
            .background(Color(UIColor.systemGroupedBackground))
            .navigationTitle("LinguaKey")
        }
    }
}

private struct StepRow: View {
    let number: Int
    let color: Color
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.caption.bold())
                .frame(width: 28, height: 28)
                .background(color.opacity(0.16))
                .foregroundStyle(color)
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
