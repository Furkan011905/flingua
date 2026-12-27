import Foundation

enum KeyboardPage {
    case letters
    case numbers
    case symbols
}

enum KeyAction: Hashable {
    case character(String)
    case shift
    case backspace
    case space
    case `return`
    case switchPage(KeyboardPage)
    case nextKeyboard
}

struct KeyItem: Identifiable, Hashable {
    let id: String
    let label: String
    let systemImage: String?
    let action: KeyAction
    let weight: CGFloat

    init(_ label: String, systemImage: String? = nil, action: KeyAction? = nil, weight: CGFloat = 1.0) {
        self.label = label
        self.systemImage = systemImage
        self.action = action ?? .character(label)
        self.weight = weight
        self.id = "\(label)_\(systemImage ?? "")_\(self.action.hashValue)"
    }
}

enum TurkishKeyboardLayout {
    static func rows(for page: KeyboardPage, isShifted: Bool, needsGlobe: Bool) -> [[KeyItem]] {
        switch page {
        case .letters:
            return letterRows(isShifted: isShifted, needsGlobe: needsGlobe)
        case .numbers:
            return numberRows(needsGlobe: needsGlobe)
        case .symbols:
            return symbolRows(needsGlobe: needsGlobe)
        }
    }

    private static func letterRows(isShifted: Bool, needsGlobe: Bool) -> [[KeyItem]] {
        let trLocale = Locale(identifier: "tr_TR")
        func charKey(_ lower: String) -> KeyItem {
            let display = isShifted ? lower.uppercased(with: trLocale) : lower
            return KeyItem(display, action: .character(display))
        }

        // Standard iOS Turkish Q layout
        let row1 = ["q", "w", "e", "r", "t", "y", "u", "ı", "o", "p", "ğ", "ü"].map(charKey)
        let row2 = ["a", "s", "d", "f", "g", "h", "j", "k", "l", "ş", "i"].map(charKey)

        var row3: [KeyItem] = [
            KeyItem("", systemImage: isShifted ? "shift.fill" : "shift", action: .shift, weight: 1.45)
        ]
        row3.append(contentsOf: ["z", "x", "c", "v", "b", "n", "m", "ö", "ç"].map(charKey))
        row3.append(KeyItem("", systemImage: "delete.left", action: .backspace, weight: 1.45))

        var row4: [KeyItem] = [
            KeyItem("123", action: .switchPage(.numbers), weight: 1.4)
        ]
        if needsGlobe {
            row4.append(KeyItem("", systemImage: "globe", action: .nextKeyboard, weight: 1.2))
        }
        row4.append(KeyItem("boşluk", action: .space, weight: needsGlobe ? 5.2 : 6.4))
        row4.append(KeyItem("gönder", systemImage: "return", action: .return, weight: 2.2))

        return [row1, row2, row3, row4]
    }

    private static func numberRows(needsGlobe: Bool) -> [[KeyItem]] {
        let row1 = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"].map { KeyItem($0) }
        let row2 = ["-", "/", ":", ";", "(", ")", "₺", "&", "@", "\""].map { KeyItem($0) }
        let row3: [KeyItem] = [
            KeyItem("#+=", action: .switchPage(.symbols), weight: 1.45),
            KeyItem("."), KeyItem(","), KeyItem("?"), KeyItem("!"), KeyItem("'"),
            KeyItem("", systemImage: "delete.left", action: .backspace, weight: 1.45)
        ]
        var row4: [KeyItem] = [KeyItem("ABC", action: .switchPage(.letters), weight: 1.4)]
        if needsGlobe {
            row4.append(KeyItem("", systemImage: "globe", action: .nextKeyboard, weight: 1.2))
        }
        row4.append(KeyItem("boşluk", action: .space, weight: needsGlobe ? 5.2 : 6.4))
        row4.append(KeyItem("gönder", systemImage: "return", action: .return, weight: 2.2))

        return [row1, row2, row3, row4]
    }

    private static func symbolRows(needsGlobe: Bool) -> [[KeyItem]] {
        let row1 = ["[", "]", "{", "}", "#", "%", "^", "*", "+", "="].map { KeyItem($0) }
        let row2 = ["_", "\\", "|", "~", "<", ">", "€", "$", "£", "•"].map { KeyItem($0) }
        let row3: [KeyItem] = [
            KeyItem("123", action: .switchPage(.numbers), weight: 1.45),
            KeyItem("."), KeyItem(","), KeyItem("?"), KeyItem("!"), KeyItem("'"),
            KeyItem("", systemImage: "delete.left", action: .backspace, weight: 1.45)
        ]
        var row4: [KeyItem] = [KeyItem("ABC", action: .switchPage(.letters), weight: 1.4)]
        if needsGlobe {
            row4.append(KeyItem("", systemImage: "globe", action: .nextKeyboard, weight: 1.2))
        }
        row4.append(KeyItem("boşluk", action: .space, weight: needsGlobe ? 5.2 : 6.4))
        row4.append(KeyItem("gönder", systemImage: "return", action: .return, weight: 2.2))

        return [row1, row2, row3, row4]
    }
}
