import Foundation

/// Shared App Group storage between the Host App and the Keyboard Extension.
enum AppGroup {
    static let suiteName = "group.com.linguakey.shared"

    static var defaults: UserDefaults {
        UserDefaults(suiteName: suiteName) ?? .standard
    }

    enum Keys {
        static let apiKey = "linguakey.api_key"
        static let provider = "linguakey.provider"
        static let contextualRefinementEnabled = "linguakey.contextual_refinement_enabled"
        static let saveHistoryEnabled = "linguakey.save_history_enabled"
        static let learnedHistory = "linguakey.learned_history"
        static let keyboardTheme = "linguakey.keyboard_theme"
        static let customDictionary = "linguakey.custom_dictionary"
        static let remoteSlangMap = "linguakey.remote_slang_map"
        static let lastSlangSyncDate = "linguakey.last_slang_sync_date"
        static let targetLanguage = "linguakey.target_language"
    }
}
