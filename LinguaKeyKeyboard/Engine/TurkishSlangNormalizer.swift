import Foundation

/// Normalizes Turkish texting abbreviations, slang, and colloquialisms
/// before sending to online translation so phrases like "knk", "olm", "amk", "slm", "nbr"
/// translate naturally into English without altering what the user actually types.
enum TurkishSlangNormalizer {
    private static let trLocale = Locale(identifier: "tr_TR")
    private static let remoteURL = URL(string: "https://raw.githubusercontent.com/Furkan011905/flingua/main/slang_map.json")!
    private static let syncIntervalSeconds: TimeInterval = 6 * 60 * 60

    static func syncFromGitHubIfNeeded(force: Bool = false) async -> Bool {
        let store = SharedSettingsStore.shared
        if !force, let lastSync = store.lastSlangSyncDate,
           Date().timeIntervalSince(lastSync) < syncIntervalSeconds {
            return false
        }

        var request = URLRequest(url: remoteURL)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 5.0

        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let httpResponse = response as? HTTPURLResponse,
              (200..<300).contains(httpResponse.statusCode),
              let decoded = try? JSONDecoder().decode([String: String].self, from: data),
              !decoded.isEmpty else {
            return false
        }

        let normalizedKeys = Dictionary(
            uniqueKeysWithValues: decoded.map { ($0.key.lowercased(with: trLocale), $0.value) }
        )
        store.saveRemoteSlangMap(normalizedKeys)
        return true
    }

    private static let slangMap: [String: String] = [
        "knk": "kanka",
        "kank": "kanka",
        "kanki": "kanka",
        "olm": "oğlum",
        "olum": "oğlum",
        "amk": "lanet olsun",
        "mk": "lanet olsun",
        "aq": "lanet olsun",
        "amq": "lanet olsun",
        "slm": "selam",
        "mrb": "merhaba",
        "nbr": "ne haber",
        "naber": "ne haber",
        "nslsn": "nasılsın",
        "tmm": "tamam",
        "tmmdr": "tamamdır",
        "eyw": "eyvallah",
        "eyv": "eyvallah",
        "saol": "sağ ol",
        "tsk": "teşekkürler",
        "tşk": "teşekkürler",
        "hg": "hoş geldin",
        "hb": "hoş bulduk",
        "bb": "görüşürüz",
        "grş": "görüşürüz",
        "kib": "kendine iyi bak",
        "bi": "bir",
        "bişey": "bir şey",
        "bisey": "bir şey",
        "bişi": "bir şey",
        "bisi": "bir şey",
        "şuan": "şu an",
        "herşey": "her şey",
        "napıyorsun": "ne yapıyorsun",
        "napıyon": "ne yapıyorsun",
        "napyon": "ne yapıyorsun",
        "noldu": "ne oldu",
        "noluyo": "ne oluyor",
        "noluyor": "ne oluyor",
        "neden": "neden",
        "niye": "neden",
        "valla": "vallahi",
        "harbi": "gerçekten",
        "harbiden": "gerçekten",
        "cidden": "gerçekten",
        "moruk": "dostum",
        "aga": "dostum",
        "birader": "kardeşim",
        "reis": "patron",
        "lan": "dostum",
        "boşver": "boş ver",
        "salla": "boş ver",
        "oha": "vay canına",
        "yuh": "yok artık",
        "çüş": "yok artık",
        "eyvallah": "teşekkürler",
        "aynen": "kesinlikle",
        "ayn": "aynen",
        "ii": "iyiyim",
        "iyim": "iyiyim",
        "geliyom": "geliyorum",
        "gidiyom": "gidiyorum",
        "yapıyom": "yapıyorum",
        "bilmiyom": "bilmiyorum",
        "istemiyom": "istemiyorum",
        "bekliyom": "bekliyorum",
        "çıkıyom": "çıkıyorum",
        "uyuyom": "uyuyorum"
    ]

    static func normalize(_ text: String) -> String {
        let store = SharedSettingsStore.shared
        let remoteMap = store.loadRemoteSlangMap()
        let customEntries = store.loadCustomDictionary()
        let customMap = Dictionary(
            uniqueKeysWithValues: customEntries.map { ($0.turkish.lowercased(with: trLocale), $0.english) }
        )

        let tokens = text.split(separator: " ", omittingEmptySubsequences: false)
        let normalized = tokens.map { rawSub -> String in
            let token = String(rawSub)
            guard !token.isEmpty else { return "" }

            let (leading, core, trailing) = splitPunctuation(token)
            let lowerCore = core.lowercased(with: trLocale)

            if let custom = customMap[lowerCore] {
                return "\(leading)\(custom)\(trailing)"
            }
            if let remoteExpanded = remoteMap[lowerCore] {
                return "\(leading)\(remoteExpanded)\(trailing)"
            }
            if let expanded = slangMap[lowerCore] {
                return "\(leading)\(expanded)\(trailing)"
            }
            return token
        }

        return normalized.joined(separator: " ")
    }

    private static func splitPunctuation(_ token: String) -> (String, String, String) {
        let punctuation = CharacterSet.punctuationCharacters
        var scalars = Array(token.unicodeScalars)
        var leading: [UnicodeScalar] = []
        var trailing: [UnicodeScalar] = []

        while let first = scalars.first, punctuation.contains(first) {
            leading.append(scalars.removeFirst())
        }
        while let last = scalars.last, punctuation.contains(last) {
            trailing.insert(scalars.removeLast(), at: 0)
        }

        return (
            String(String.UnicodeScalarView(leading)),
            String(String.UnicodeScalarView(scalars)),
            String(String.UnicodeScalarView(trailing))
        )
    }
}
