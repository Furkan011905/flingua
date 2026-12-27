import SwiftUI

struct TranslationPreviewBar: View {
    let state: TranslationPreviewState
    let targetLanguage: TargetLanguage
    let palette: KeyboardThemePalette

    @State private var selectedWord: String?

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                stageBadge

                if state.englishText.isEmpty {
                    Text("Türkçe yaz, \(targetLanguage.turkishName) karşılığı burada görünsün...")
                        .font(.caption)
                        .foregroundStyle(palette.keyForeground.opacity(0.6))
                        .lineLimit(1)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 4) {
                            ForEach(Array(translatedWords.enumerated()), id: \.offset) { _, word in
                                Button {
                                    selectedWord = word
                                    SpeechHelper.shared.speak(word, languageCode: targetLanguage.speechVoiceCode)
                                } label: {
                                    Text(word)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(selectedWord == word ? palette.accentColor : palette.keyForeground)
                                        .padding(.horizontal, 4)
                                        .padding(.vertical, 2)
                                        .background(
                                            selectedWord == word
                                                ? palette.accentColor.opacity(0.15)
                                                : Color.clear
                                        )
                                        .clipShape(RoundedRectangle(cornerRadius: 4))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Button {
                        SpeechHelper.shared.speak(state.englishText, languageCode: targetLanguage.speechVoiceCode)
                    } label: {
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.caption)
                            .foregroundStyle(palette.accentColor)
                            .padding(6)
                            .background(palette.accentColor.opacity(0.14))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .frame(height: 40)
            .background(palette.previewBackground)
            .overlay(
                Rectangle()
                    .frame(height: 0.5)
                    .foregroundStyle(Color(UIColor.separator)),
                alignment: .bottom
            )

            if let word = selectedWord, !state.englishText.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "waveform")
                        .font(.caption2)
                        .foregroundStyle(palette.accentColor)
                    Text("Telaffuz: \"\(word)\"")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(palette.keyForeground)
                    Spacer()
                    Button("Tekrar Dinle") {
                        SpeechHelper.shared.speak(word, languageCode: targetLanguage.speechVoiceCode)
                    }
                    .font(.caption2.bold())
                    .foregroundStyle(palette.accentColor)

                    Button {
                        selectedWord = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(palette.keyForeground.opacity(0.5))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(palette.previewBackground.opacity(0.95))
            }
        }
    }

    private var translatedWords: [String] {
        state.englishText
            .split(separator: " ", omittingEmptySubsequences: true)
            .map(String.init)
    }

    @ViewBuilder
    private var stageBadge: some View {
        switch state.stage {
        case .idle:
            Label(targetLanguage.shortBadge, systemImage: "character.book.closed")
                .font(.caption2.bold())
                .foregroundStyle(palette.keyForeground.opacity(0.8))
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(Color.gray.opacity(0.22))
                .clipShape(Capsule())
        case .instantLocal:
            Label("Anlık", systemImage: "bolt.fill")
                .font(.caption2.bold())
                .foregroundStyle(.orange)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(Color.orange.opacity(0.18))
                .clipShape(Capsule())
        case .refining:
            HStack(spacing: 4) {
                ProgressView()
                    .scaleEffect(0.65)
                Text(targetLanguage.shortBadge)
                    .font(.caption2.bold())
            }
            .foregroundStyle(.blue)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(Color.blue.opacity(0.18))
            .clipShape(Capsule())
        case .refined:
            Label(targetLanguage.shortBadge, systemImage: "checkmark.circle.fill")
                .font(.caption2.bold())
                .foregroundStyle(.green)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(Color.green.opacity(0.18))
                .clipShape(Capsule())
        }
    }
}
