import SwiftUI

struct KeyboardThemePalette {
    let background: Color
    let previewBackground: Color
    let keyBackground: Color
    let specialKeyBackground: Color
    let pressedKeyBackground: Color
    let keyForeground: Color
    let accentColor: Color

    static func palette(for theme: KeyboardTheme) -> KeyboardThemePalette {
        switch theme {
        case .system:
            return KeyboardThemePalette(
                background: Color(UIColor.systemGray5),
                previewBackground: Color(UIColor.secondarySystemBackground),
                keyBackground: Color(UIColor.systemBackground),
                specialKeyBackground: Color(UIColor.systemGray3).opacity(0.85),
                pressedKeyBackground: Color(UIColor.systemGray3),
                keyForeground: .primary,
                accentColor: .accentColor
            )
        case .midnight:
            return KeyboardThemePalette(
                background: Color(red: 0.08, green: 0.09, blue: 0.12),
                previewBackground: Color(red: 0.12, green: 0.13, blue: 0.17),
                keyBackground: Color(red: 0.20, green: 0.22, blue: 0.27),
                specialKeyBackground: Color(red: 0.14, green: 0.16, blue: 0.21),
                pressedKeyBackground: Color(red: 0.30, green: 0.33, blue: 0.40),
                keyForeground: .white,
                accentColor: Color(red: 0.36, green: 0.62, blue: 1.0)
            )
        case .ocean:
            return KeyboardThemePalette(
                background: Color(red: 0.06, green: 0.16, blue: 0.26),
                previewBackground: Color(red: 0.09, green: 0.21, blue: 0.33),
                keyBackground: Color(red: 0.14, green: 0.30, blue: 0.45),
                specialKeyBackground: Color(red: 0.10, green: 0.23, blue: 0.36),
                pressedKeyBackground: Color(red: 0.22, green: 0.42, blue: 0.60),
                keyForeground: .white,
                accentColor: Color(red: 0.25, green: 0.80, blue: 0.85)
            )
        case .forest:
            return KeyboardThemePalette(
                background: Color(red: 0.08, green: 0.17, blue: 0.13),
                previewBackground: Color(red: 0.11, green: 0.22, blue: 0.17),
                keyBackground: Color(red: 0.16, green: 0.30, blue: 0.23),
                specialKeyBackground: Color(red: 0.12, green: 0.24, blue: 0.18),
                pressedKeyBackground: Color(red: 0.24, green: 0.42, blue: 0.33),
                keyForeground: .white,
                accentColor: Color(red: 0.38, green: 0.82, blue: 0.55)
            )
        }
    }
}
