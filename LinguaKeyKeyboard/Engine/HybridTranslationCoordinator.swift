import Foundation
import Combine

/// Coordinates live online translation (Google Translate / DeepL / Gemini / OpenAI)
/// with slang normalization and in-memory caching.
@MainActor
final class HybridTranslationCoordinator: ObservableObject {
    @Published private(set) var previewState = TranslationPreviewState()

    private var translationTask: Task<Void, Never>?
    private let refiner = ContextualRefiner.shared

    func updateText(_ turkishText: String, isSentenceBoundary: Bool) {
        translationTask?.cancel()

        let trimmed = turkishText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            previewState = TranslationPreviewState(turkishText: "", englishText: "", stage: .idle)
            return
        }

        let store = SharedSettingsStore.shared
        let provider = store.provider
        let targetLanguage = store.targetLanguage
        let apiKey = store.apiKey

        guard store.isContextualRefinementEnabled else {
            previewState = TranslationPreviewState(turkishText: trimmed, englishText: "", stage: .idle)
            return
        }

        if provider.requiresApiKey && apiKey.isEmpty {
            previewState = TranslationPreviewState(
                turkishText: trimmed,
                englishText: "Ayarlar'dan API anahtarı girin veya Google Translate seçin",
                stage: .idle
            )
            return
        }

        // Keep previous translation text visible while fetching so the bar never flickers
        previewState = TranslationPreviewState(
            turkishText: trimmed,
            englishText: previewState.englishText,
            stage: .refining
        )

        guard trimmed.count >= 2 else { return }

        let delayNs: UInt64
        if isSentenceBoundary {
            delayNs = 50_000_000
        } else {
            delayNs = (provider == .googleTranslate || provider == .deepl) ? 180_000_000 : 450_000_000
        }

        let targetText = trimmed

        translationTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: delayNs)
            guard !Task.isCancelled, let self else { return }

            if let translated = await self.refiner.refine(
                turkishText: targetText,
                targetLanguage: targetLanguage,
                provider: provider,
                apiKey: apiKey
            ),
               !Task.isCancelled,
               self.previewState.turkishText == targetText {
                self.previewState = TranslationPreviewState(
                    turkishText: targetText,
                    englishText: translated,
                    stage: .refined
                )
                if isSentenceBoundary || targetText.split(separator: " ").count >= 2 {
                    SharedSettingsStore.shared.appendHistory(turkish: targetText, english: translated)
                }
            } else if !Task.isCancelled, self.previewState.turkishText == targetText {
                self.previewState.stage = .idle
            }
        }
    }
}
