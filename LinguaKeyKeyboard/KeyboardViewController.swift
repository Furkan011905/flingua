import UIKit
import SwiftUI

final class KeyboardViewController: UIInputViewController {
    private let coordinator = HybridTranslationCoordinator()
    private var hostingController: UIHostingController<KeyboardView>?

    override func viewDidLoad() {
        super.viewDidLoad()
        setupKeyboardView()
        Task {
            _ = await TurkishSlangNormalizer.syncFromGitHubIfNeeded()
        }
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        refreshTranslation(isSentenceBoundary: false)
    }

    private func setupKeyboardView() {
        let keyboardView = KeyboardView(
            coordinator: coordinator,
            needsGlobe: needsInputModeSwitchKey,
            onKeyAction: { [weak self] action in
                self?.handleKeyAction(action)
            }
        )

        let host = UIHostingController(rootView: keyboardView)
        host.view.translatesAutoresizingMaskIntoConstraints = false
        host.view.backgroundColor = .clear

        addChild(host)
        view.addSubview(host.view)
        host.didMove(toParent: self)

        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        let heightConstraint = view.heightAnchor.constraint(equalToConstant: 262)
        heightConstraint.priority = .init(999)
        heightConstraint.isActive = true

        self.hostingController = host
    }

    private func handleKeyAction(_ action: KeyAction) {
        switch action {
        case .character(let text):
            // Inserts Turkish text directly so the sent message stays in Turkish.
            textDocumentProxy.insertText(text)
            let isBoundary = text == "." || text == "?" || text == "!"
            refreshTranslation(isSentenceBoundary: isBoundary)

        case .space:
            textDocumentProxy.insertText(" ")
            refreshTranslation(isSentenceBoundary: false)

        case .backspace:
            textDocumentProxy.deleteBackward()
            refreshTranslation(isSentenceBoundary: false)

        case .return:
            textDocumentProxy.insertText("\n")
            refreshTranslation(isSentenceBoundary: true)

        case .nextKeyboard:
            advanceToNextInputMode()

        case .shift, .switchPage:
            break
        }
    }

    private func refreshTranslation(isSentenceBoundary: Bool) {
        let context = textDocumentProxy.documentContextBeforeInput ?? ""
        let activeSentence = extractActiveSentence(from: context)
        coordinator.updateText(activeSentence, isSentenceBoundary: isSentenceBoundary)
    }

    private func extractActiveSentence(from context: String) -> String {
        let lines = context.components(separatedBy: .newlines)
        let currentLine = lines.last ?? context
        let clipped = String(currentLine.suffix(180))

        // If the user just typed a sentence-ending punctuation, keep that sentence for refinement.
        let trimmed = clipped.trimmingCharacters(in: .whitespaces)
        if let last = trimmed.last, last == "." || last == "?" || last == "!" {
            let withoutLast = trimmed.dropLast()
            if let prevBoundary = withoutLast.lastIndex(where: { $0 == "." || $0 == "?" || $0 == "!" }) {
                let start = trimmed.index(after: prevBoundary)
                return String(trimmed[start...]).trimmingCharacters(in: .whitespaces)
            }
            return trimmed
        }

        if let lastBoundary = clipped.lastIndex(where: { $0 == "." || $0 == "?" || $0 == "!" }) {
            let start = clipped.index(after: lastBoundary)
            return String(clipped[start...]).trimmingCharacters(in: .whitespaces)
        }

        return clipped
    }
}
