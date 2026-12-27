import SwiftUI
import UIKit

struct KeyboardView: View {
    @ObservedObject var coordinator: HybridTranslationCoordinator
    let needsGlobe: Bool
    let onKeyAction: (KeyAction) -> Void

    @State private var page: KeyboardPage = .letters
    @State private var isShifted: Bool = true
    @State private var deleteTimer: Timer?

    private let haptic = UIImpactFeedbackGenerator(style: .light)

    private var palette: KeyboardThemePalette {
        KeyboardThemePalette.palette(for: SharedSettingsStore.shared.keyboardTheme)
    }

    private var targetLanguage: TargetLanguage {
        SharedSettingsStore.shared.targetLanguage
    }

    var body: some View {
        VStack(spacing: 0) {
            TranslationPreviewBar(
                state: coordinator.previewState,
                targetLanguage: targetLanguage,
                palette: palette
            )

            GeometryReader { geo in
                let rows = TurkishKeyboardLayout.rows(
                    for: page,
                    isShifted: isShifted,
                    needsGlobe: needsGlobe
                )
                let horizontalPadding: CGFloat = 3
                let usableWidth = geo.size.width - (horizontalPadding * 2)

                VStack(spacing: 10) {
                    ForEach(Array(rows.enumerated()), id: \.offset) { rowIndex, row in
                        let spacing: CGFloat = rowIndex == 0 ? 3.5 : 5
                        let totalWeight = row.reduce(CGFloat(0)) { $0 + $1.weight }
                        let totalSpacing = spacing * CGFloat(max(0, row.count - 1))
                        let unitWidth = max(10, (usableWidth - totalSpacing) / totalWeight)

                        HStack(spacing: spacing) {
                            ForEach(row) { item in
                                KeyButton(
                                    item: item,
                                    width: unitWidth * item.weight,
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
                .padding(.horizontal, horizontalPadding)
                .padding(.top, 9)
                .padding(.bottom, 6)
            }
            .frame(height: 222)
            .background(palette.background)
        }
        .frame(height: 262)
    }

    private func handleTap(_ action: KeyAction) {
        haptic.impactOccurred()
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

        deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.085, repeats: true) { _ in
            onKeyAction(.backspace)
        }
    }
}

private struct KeyButton: View {
    let item: KeyItem
    let width: CGFloat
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
            Group {
                if let systemImage = item.systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 17, weight: .medium))
                } else {
                    Text(item.label)
                        .font(fontForItem)
                }
            }
            .foregroundStyle(foregroundColor)
            .frame(width: width, height: 42)
            .background(backgroundColor)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .shadow(color: .black.opacity(0.22), radius: 0.8, x: 0, y: 1)
        }
        .buttonStyle(.plain)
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
            return .system(size: 21, weight: .regular)
        case .space:
            return .system(size: 15, weight: .regular)
        default:
            return .system(size: 15, weight: .medium)
        }
    }
}
