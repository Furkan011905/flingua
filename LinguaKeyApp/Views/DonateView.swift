import SwiftUI

struct DonateView: View {
    @State private var copiedText: String?
    @State private var selectedTier: String = "☕ Kahve Ismarla (₺50)"

    private let supportURL = URL(string: "https://github.com/sponsors/Furkan011905")!
    private let ibanPlaceholder = "TR00 0000 0000 0000 0000 0000 00"

    private let tiers: [(title: String, subtitle: String, color: Color)] = [
        ("☕ Kahve Ismarla (₺50)", "Geliştirici ekibine küçük bir motivasyon", .orange),
        ("🚀 Geliştirmeye Destek (₺150)", "Yeni özellikler ve sunucu giderleri", .blue),
        ("💎 Süper Destekçi (₺300)", "Projenin büyümesine büyük katkı", .purple)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Hero Gradient Card
                    VStack(spacing: 10) {
                        Image(systemName: "heart.circle.fill")
                            .font(.system(size: 52))
                            .foregroundStyle(.white)
                        Text("LinguaKey Ekibine Destek Ol")
                            .font(.title3.bold())
                            .foregroundStyle(.white)
                        Text("LinguaKey'i ücretsiz, reklamsız ve sürekli güncel tutabilmemiz için maddi destekte bulunabilirsiniz.")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.9))
                            .multilineTextAlignment(.center)
                    }
                    .padding(22)
                    .frame(maxWidth: .infinity)
                    .background(
                        LinearGradient(
                            colors: [Color.pink, Color.purple, Color.indigo],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .shadow(color: .purple.opacity(0.25), radius: 10, x: 0, y: 5)

                    // Tier Selection
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Destek Paketi Seç")
                            .font(.headline)
                            .padding(.horizontal, 4)

                        ForEach(tiers, id: \.title) { tier in
                            Button {
                                selectedTier = tier.title
                            } label: {
                                HStack(spacing: 12) {
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(tier.color.opacity(0.16))
                                        .frame(width: 44, height: 44)
                                        .overlay(
                                            Image(systemName: selectedTier == tier.title ? "checkmark.seal.fill" : "sparkles")
                                                .foregroundStyle(tier.color)
                                        )

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(tier.title)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.primary)
                                        Text(tier.subtitle)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                }
                                .padding(12)
                                .background(Color(UIColor.secondarySystemGroupedBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(selectedTier == tier.title ? tier.color : Color.clear, lineWidth: 2)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Online Support Button
                    Link(destination: supportURL) {
                        HStack {
                            Image(systemName: "gift.fill")
                            Text("Online Destek Sayfasına Git")
                                .fontWeight(.semibold)
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(
                            LinearGradient(
                                colors: [Color.blue, Color.cyan],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }

                    // IBAN / Bank Transfer Card
                    VStack(alignment: .leading, spacing: 10) {
                        Label("IBAN ile Destek", systemImage: "banknote.fill")
                            .font(.subheadline.bold())
                            .foregroundStyle(.green)

                        Text(ibanPlaceholder)
                            .font(.system(.footnote, design: .monospaced))
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(UIColor.tertiarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                        Button {
                            UIPasteboard.general.string = ibanPlaceholder
                            copiedText = "IBAN kopyalandı!"
                        } label: {
                            Label("IBAN'ı Kopyala", systemImage: "doc.on.doc.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color.green)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }
                    .padding(16)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                    if let copiedText {
                        Text(copiedText)
                            .font(.caption.bold())
                            .foregroundStyle(.green)
                    }
                }
                .padding()
            }
            .background(Color(UIColor.systemGroupedBackground))
            .navigationTitle("Destek Ol")
        }
    }
}
