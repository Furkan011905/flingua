import Foundation
import Combine

/// Coordinates the 0ms local translator and the pause/sentence-end contextual refiner.
@MainActor
final class HybridTranslationCoordinator: ObservableObject {
    @Published private(set) var previewState = TranslationPreviewState()

    private var refinementTask: Task<Void, Never>?
    private let localTranslator = InstantLocalTranslator.shared
    private let refiner = ContextualRefiner.shared

    func updateText(_ turkishText: String, isSentenceBoundary: Bool) {
        refinementTask?.cancel()

        let trimmed = turkishText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            previewState = TranslationPreviewState(turkishText: "", englishText: "", stage: .idle)
            return
        }

        // 1. Zero-latency instant local translation
        let instant = localTranslator.translate(trimmed)
        previewState = TranslationPreviewState(
            turkishText: trimmed,
            englishText: instant,
            stage: .instantLocal
        )

        // 2. Schedule contextual refinement after sentence end or typing pause
        let store = SharedSettingsStore.shared
        guard store.isContextualRefinementEnabled,
              !store.apiKey.isEmpty,
              shouldRefine(trimmed, provider: store.provider, isSentenceBoundary: isSentenceBoundary) else {
            return
        }

        let delayNs: UInt64
        if isSentenceBoundary {
            delayNs = 80_000_000
        } else {
            delayNs = store.provider == .deepl ? 250_000_000 : 550_000_000
        }
        let targetText = trimmed
        let provider = store.provider
        let apiKey = store.apiKey

        refinementTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: delayNs)
            guard !Task.isCancelled, let self else { return }

            if self.previewState.turkishText == targetText {
                self.previewState.stage = .refining
            }

            if let refined = await self.refiner.refine(turkishText: targetText, provider: provider, apiKey: apiKey),
               !Task.isCancelled,
               self.previewState.turkishText == targetText {
                self.previewState = TranslationPreviewState(
                    turkishText: targetText,
                    englishText: refined,
                    stage: .refined
                )
                SharedSettingsStore.shared.appendHistory(turkish: targetText, english: refined)
            } else if !Task.isCancelled, self.previewState.turkishText == targetText {
                self.previewState.stage = .instantLocal
            }
        }
    }

    private func shouldRefine(_ text: String, provider: TranslationProvider, isSentenceBoundary: Bool) -> Bool {
        if provider == .deepl {
            return text.count >= 2
        }
        if isSentenceBoundary { return text.count >= 2 }
        return text.split(separator: " ").count >= 2
    }
}
