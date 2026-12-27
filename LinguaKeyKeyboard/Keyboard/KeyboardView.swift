import SwiftUI

struct KeyboardView: View {
    @ObservedObject var coordinator: HybridTranslationCoordinator
    let needsGlobe: Bool
    let onKeyAction: (KeyAction) -> Void

    @State private var page: KeyboardPage = .letters
    @State private var isShifted: Bool = true
    @State private var deleteTimer: Timer?

    private var palette: KeyboardThemePalette {
        KeyboardThemePalette.palette(for: SharedSettingsStore.shared.keyboardTheme)
    }

    var body: some View {
        VStack(spacing: 0) {
            TranslationPreviewBar(state: coordinator.previewState, palette: palette)

            VStack(spacing: 7) {
                let rows = TurkishKeyboardLayout.rows(
                    for: page,
                    isShifted: isShifted,
                    needsGlobe: needsGlobe
                )

                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    HStack(spacing: 5) {
                        ForEach(row) { item in
                            KeyButton(
                                item: item,
                                isShifted: isShifted,
                                palette: palette,
                                onTap: { handleTap(item.action) },
                                onBackspacePressChanged: { pressing in
                                    handleBackspaceHold(pressing)
                                }
                            )
                        }
                    }
                }
            }
            .padding(.horizontal, 4)
            .padding(.top, 7)
            .padding(.bottom, 6)
            .background(palette.background)
        }
    }

    private func handleTap(_ action: KeyAction) {
        switch action {
        case .shift:
            isShifted.toggle()
        case .switchPage(let newPage):
            page = newPage
        case .character(let char):
            onKeyAction(.character(char))
            if isShifted {
                isShifted = false
            }
            if char == "." || char == "?" || char == "!" {
                isShifted = true
            }
        case .return:
            onKeyAction(.return)
            isShifted = true
        case .space, .backspace, .nextKeyboard:
            onKeyAction(action)
        }
    }

    private func handleBackspaceHold(_ pressing: Bool) {
        deleteTimer?.invalidate()
        deleteTimer = nil
        guard pressing else { return }

        deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.09, repeats: true) { _ in
            onKeyAction(.backspace)
        }
    }
}

private struct KeyButton: View {
    let item: KeyItem
    let isShifted: Bool
    let palette: KeyboardThemePalette
    let onTap: () -> Void
    let onBackspacePressChanged: (Bool) -> Void

    @State private var isPressed = false

    private var isSpecialKey: Bool {
        switch item.action {
        case .character, .space:
            return false
        case .shift, .backspace, .return, .switchPage, .nextKeyboard:
            return true
        }
    }

    private var backgroundColor: Color {
        if isPressed {
            return palette.pressedKeyBackground
        }
        if case .shift = item.action, isShifted {
            return palette.keyBackground
        }
        if case .return = item.action {
            return palette.accentColor
        }
        return isSpecialKey ? palette.specialKeyBackground : palette.keyBackground
    }

    private var foregroundColor: Color {
        if case .return = item.action {
            return .white
        }
        return palette.keyForeground
    }

    var body: some View {
        Button {
            onTap()
        } label: {
            Text(item.label)
                .font(fontForItem)
                .foregroundStyle(foregroundColor)
                .frame(maxWidth: .infinity)
                .frame(height: 43)
                .background(backgroundColor)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .shadow(color: .black.opacity(0.18), radius: 0.5, x: 0, y: 1)
        }
        .buttonStyle(.plain)
        .layoutPriority(Double(item.weight))
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !isPressed {
                        isPressed = true
                        if case .backspace = item.action {
                            onBackspacePressChanged(true)
                        }
                    }
                }
                .onEnded { _ in
                    isPressed = false
                    if case .backspace = item.action {
                        onBackspacePressChanged(false)
                    }
                }
        )
    }

    private var fontForItem: Font {
        switch item.action {
        case .character:
            return .system(size: 20, weight: .regular)
        case .space:
            return .system(size: 14, weight: .regular)
        default:
            return .system(size: 15, weight: .medium)
        }
    }
}
