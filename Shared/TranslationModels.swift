import Foundation

enum TargetLanguage: String, CaseIterable, Codable, Identifiable {
    case en = "en"
    case de = "de"
    case es = "es"
    case fr = "fr"
    case ar = "ar"
    case ru = "ru"
    case it = "it"
    case pt = "pt"
    case ja = "ja"
    case ko = "ko"

    var id: String { rawValue }

    var turkishName: String {
        switch self {
        case .en: return "İngilizce"
        case .de: return "Almanca"
        case .es: return "İspanyolca"
        case .fr: return "Fransızca"
        case .ar: return "Arapça"
        case .ru: return "Rusça"
        case .it: return "İtalyanca"
        case .pt: return "Portekizce"
        case .ja: return "Japonca"
        case .ko: return "Korece"
        }
    }

    var englishName: String {
        switch self {
        case .en: return "English"
        case .de: return "German"
        case .es: return "Spanish"
        case .fr: return "French"
        case .ar: return "Arabic"
        case .ru: return "Russian"
        case .it: return "Italian"
        case .pt: return "Portuguese"
        case .ja: return "Japanese"
        case .ko: return "Korean"
        }
    }

    var shortBadge: String {
        rawValue.uppercased()
    }

    var googleCode: String {
        rawValue
    }

    var deeplCode: String {
        switch self {
        case .en: return "EN-US"
        case .pt: return "PT-PT"
        default: return rawValue.uppercased()
        }
    }

    var speechVoiceCode: String {
        switch self {
        case .en: return "en-US"
        case .de: return "de-DE"
        case .es: return "es-ES"
        case .fr: return "fr-FR"
        case .ar: return "ar-SA"
        case .ru: return "ru-RU"
        case .it: return "it-IT"
        case .pt: return "pt-BR"
        case .ja: return "ja-JP"
        case .ko: return "ko-KR"
        }
    }
}

enum TranslationProvider: String, CaseIterable, Codable, Identifiable {
    case googleTranslate = "google_translate"
    case deepl = "deepl"
    case gemini = "gemini"
    case openai = "openai"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .googleTranslate: return "Google Translate (Ücretsiz, Anahtarsız)"
        case .deepl: return "DeepL (Ücretsiz / Pro API)"
        case .gemini: return "Gemini (Flash-Lite)"
        case .openai: return "OpenAI (GPT-4o-mini)"
        }
    }

    var requiresApiKey: Bool {
        self != .googleTranslate
    }
}

enum TranslationStage: Equatable {
    case idle
    case instantLocal
    case refining
    case refined
}

struct TranslationPreviewState: Equatable {
    var turkishText: String = ""
    var englishText: String = ""
    var stage: TranslationStage = .idle
}

enum KeyboardTheme: String, CaseIterable, Codable, Identifiable {
    case system = "system"
    case midnight = "midnight"
    case ocean = "ocean"
    case forest = "forest"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return "Klasik Sistem"
        case .midnight: return "Koyu Gece"
        case .ocean: return "Okyanus Mavisi"
        case .forest: return "Orman Yeşili"
        }
    }
}

struct CustomDictionaryEntry: Codable, Identifiable, Equatable {
    let id: UUID
    let turkish: String
    let english: String

    init(id: UUID = UUID(), turkish: String, english: String) {
        self.id = id
        self.turkish = turkish
        self.english = english
    }
}

struct LearnedEntry: Codable, Identifiable, Equatable {
    let id: UUID
    let turkish: String
    let english: String
    let createdAt: Date

    init(id: UUID = UUID(), turkish: String, english: String, createdAt: Date = Date()) {
        self.id = id
        self.turkish = turkish
        self.english = english
        self.createdAt = createdAt
    }
}

/// Manages persistence of settings and learned sentence pairs via App Group UserDefaults.
final class SharedSettingsStore {
    static let shared = SharedSettingsStore()
    private let defaults: UserDefaults
    private let maxHistoryCount = 200

    init(defaults: UserDefaults = AppGroup.defaults) {
        self.defaults = defaults
    }

    var apiKey: String {
        get { defaults.string(forKey: AppGroup.Keys.apiKey) ?? "" }
        set { defaults.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: AppGroup.Keys.apiKey) }
    }

    var provider: TranslationProvider {
        get {
            guard let raw = defaults.string(forKey: AppGroup.Keys.provider),
                  let parsed = TranslationProvider(rawValue: raw) else {
                return .googleTranslate
            }
            return parsed
        }
        set { defaults.set(newValue.rawValue, forKey: AppGroup.Keys.provider) }
    }

    var targetLanguage: TargetLanguage {
        get {
            guard let raw = defaults.string(forKey: AppGroup.Keys.targetLanguage),
                  let parsed = TargetLanguage(rawValue: raw) else {
                return .en
            }
            return parsed
        }
        set { defaults.set(newValue.rawValue, forKey: AppGroup.Keys.targetLanguage) }
    }

    var isContextualRefinementEnabled: Bool {
        get {
            if defaults.object(forKey: AppGroup.Keys.contextualRefinementEnabled) == nil {
                return true
            }
            return defaults.bool(forKey: AppGroup.Keys.contextualRefinementEnabled)
        }
        set { defaults.set(newValue, forKey: AppGroup.Keys.contextualRefinementEnabled) }
    }

    var isSaveHistoryEnabled: Bool {
        get {
            if defaults.object(forKey: AppGroup.Keys.saveHistoryEnabled) == nil {
                return true
            }
            return defaults.bool(forKey: AppGroup.Keys.saveHistoryEnabled)
        }
        set { defaults.set(newValue, forKey: AppGroup.Keys.saveHistoryEnabled) }
    }

    func loadHistory() -> [LearnedEntry] {
        guard let data = defaults.data(forKey: AppGroup.Keys.learnedHistory),
              let decoded = try? JSONDecoder().decode([LearnedEntry].self, from: data) else {
            return []
        }
        return decoded
    }

    func appendHistory(turkish: String, english: String) {
        guard isSaveHistoryEnabled else { return }
        let trimmedTR = turkish.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedEN = english.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTR.isEmpty, !trimmedEN.isEmpty, trimmedTR.count >= 3 else { return }

        var current = loadHistory()
        if let first = current.first, first.turkish.caseInsensitiveCompare(trimmedTR) == .orderedSame {
            return
        }
        current.insert(LearnedEntry(turkish: trimmedTR, english: trimmedEN), at: 0)
        if current.count > maxHistoryCount {
            current = Array(current.prefix(maxHistoryCount))
        }
        if let data = try? JSONEncoder().encode(current) {
            defaults.set(data, forKey: AppGroup.Keys.learnedHistory)
        }
    }

    func clearHistory() {
        defaults.removeObject(forKey: AppGroup.Keys.learnedHistory)
    }

    var keyboardTheme: KeyboardTheme {
        get {
            guard let raw = defaults.string(forKey: AppGroup.Keys.keyboardTheme),
                  let parsed = KeyboardTheme(rawValue: raw) else {
                return .system
            }
            return parsed
        }
        set { defaults.set(newValue.rawValue, forKey: AppGroup.Keys.keyboardTheme) }
    }

    func loadCustomDictionary() -> [CustomDictionaryEntry] {
        guard let data = defaults.data(forKey: AppGroup.Keys.customDictionary),
              let decoded = try? JSONDecoder().decode([CustomDictionaryEntry].self, from: data) else {
            return []
        }
        return decoded
    }

    func addCustomEntry(turkish: String, english: String) {
        let tr = turkish.trimmingCharacters(in: .whitespacesAndNewlines)
        let en = english.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !tr.isEmpty, !en.isEmpty else { return }

        var current = loadCustomDictionary()
        current.removeAll { $0.turkish.caseInsensitiveCompare(tr) == .orderedSame }
        current.insert(CustomDictionaryEntry(turkish: tr, english: en), at: 0)
        if let data = try? JSONEncoder().encode(current) {
            defaults.set(data, forKey: AppGroup.Keys.customDictionary)
        }
    }

    func deleteCustomEntry(id: UUID) {
        var current = loadCustomDictionary()
        current.removeAll { $0.id == id }
        if let data = try? JSONEncoder().encode(current) {
            defaults.set(data, forKey: AppGroup.Keys.customDictionary)
        }
    }

    func loadRemoteSlangMap() -> [String: String] {
        guard let data = defaults.data(forKey: AppGroup.Keys.remoteSlangMap),
              let decoded = try? JSONDecoder().decode([String: String].self, from: data) else {
            return [:]
        }
        return decoded
    }

    func saveRemoteSlangMap(_ map: [String: String]) {
        if let data = try? JSONEncoder().encode(map) {
            defaults.set(data, forKey: AppGroup.Keys.remoteSlangMap)
            defaults.set(Date().timeIntervalSince1970, forKey: AppGroup.Keys.lastSlangSyncDate)
        }
    }

    var lastSlangSyncDate: Date? {
        let ts = defaults.double(forKey: AppGroup.Keys.lastSlangSyncDate)
        return ts > 0 ? Date(timeIntervalSince1970: ts) : nil
    }
}
