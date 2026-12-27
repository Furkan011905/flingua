import Foundation

/// Refines Turkish -> English sentences using an LLM provider when the user pauses
/// or finishes a sentence, fixing grammar and context while preserving exact meaning.
final class ContextualRefiner {
    static let shared = ContextualRefiner()

    private let cache = NSCache<NSString, NSString>()
    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 5.0
        config.timeoutIntervalForResource = 6.0
        self.session = URLSession(configuration: config)
        self.cache.countLimit = 100
    }

    func refine(
        turkishText: String,
        targetLanguage: TargetLanguage,
        provider: TranslationProvider,
        apiKey: String
    ) async -> String? {
        let trimmed = turkishText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if provider.requiresApiKey && apiKey.isEmpty { return nil }

        let normalized = TurkishSlangNormalizer.normalize(trimmed)
        let cacheKey = "\(provider.rawValue):\(targetLanguage.rawValue):\(normalized)" as NSString
        if let cached = cache.object(forKey: cacheKey) {
            return cached as String
        }

        let result: String?
        switch provider {
        case .googleTranslate:
            result = await translateWithGoogle(text: normalized, targetCode: targetLanguage.googleCode)
        case .deepl:
            result = await refineWithDeepL(text: normalized, targetCode: targetLanguage.deeplCode, apiKey: apiKey)
        case .gemini:
            result = await refineWithGemini(text: normalized, targetLanguageName: targetLanguage.englishName, apiKey: apiKey)
        case .openai:
            result = await refineWithOpenAI(text: normalized, targetLanguageName: targetLanguage.englishName, apiKey: apiKey)
        }

        if let result, !result.isEmpty {
            cache.setObject(result as NSString, forKey: cacheKey)
        }
        return result
    }

    private func translateWithGoogle(text: String, targetCode: String) async -> String? {
        guard var components = URLComponents(string: "https://translate.googleapis.com/translate_a/single") else {
            return nil
        }
        components.queryItems = [
            URLQueryItem(name: "client", value: "gtx"),
            URLQueryItem(name: "sl", value: "tr"),
            URLQueryItem(name: "tl", value: targetCode),
            URLQueryItem(name: "dt", value: "t"),
            URLQueryItem(name: "q", value: text)
        ]
        guard let url = components.url else { return nil }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")

        guard let (data, response) = try? await session.data(for: request),
              let httpResponse = response as? HTTPURLResponse,
              (200..<300).contains(httpResponse.statusCode),
              let json = try? JSONSerialization.jsonObject(with: data) as? [Any],
              let sentences = json.first as? [[Any]] else {
            return nil
        }

        let translated = sentences.compactMap { $0.first as? String }.joined()
        let cleaned = translated.trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? nil : cleaned
    }

    private func systemInstruction(targetLanguageName: String) -> String {
        """
        You are a Turkish-to-\(targetLanguageName) translator inside a language-learning keyboard.
        Translate the user's Turkish text into natural, grammatically correct \(targetLanguageName).
        Strictly preserve the exact meaning, tone, and intent of the original Turkish text.
        Do not add explanations, quotes, or extra commentary. Output ONLY the \(targetLanguageName) translation.
        """
    }

    private func refineWithDeepL(text: String, targetCode: String, apiKey: String) async -> String? {
        let isFreeKey = apiKey.hasSuffix(":fx")
        let endpoint = isFreeKey
            ? "https://api-free.deepl.com/v2/translate"
            : "https://api.deepl.com/v2/translate"
        guard let url = URL(string: endpoint) else { return nil }

        let body: [String: Any] = [
            "text": [text],
            "source_lang": "TR",
            "target_lang": targetCode
        ]

        guard let requestData = try? JSONSerialization.data(withJSONObject: body) else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("DeepL-Auth-Key \(apiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = requestData

        guard let (data, response) = try? await session.data(for: request),
              let httpResponse = response as? HTTPURLResponse,
              (200..<300).contains(httpResponse.statusCode),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let translations = json["translations"] as? [[String: Any]],
              let output = translations.first?["text"] as? String else {
            return nil
        }

        return output.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func refineWithGemini(text: String, targetLanguageName: String, apiKey: String) async -> String? {
        guard let encodedKey = apiKey.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash-lite:generateContent?key=\(encodedKey)") else {
            return nil
        }

        let body: [String: Any] = [
            "systemInstruction": [
                "parts": [["text": systemInstruction(targetLanguageName: targetLanguageName)]]
            ],
            "contents": [
                ["parts": [["text": text]]]
            ],
            "generationConfig": [
                "temperature": 0.1,
                "maxOutputTokens": 128
            ]
        ]

        guard let requestData = try? JSONSerialization.data(withJSONObject: body) else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = requestData

        guard let (data, response) = try? await session.data(for: request),
              let httpResponse = response as? HTTPURLResponse,
              (200..<300).contains(httpResponse.statusCode),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let candidates = json["candidates"] as? [[String: Any]],
              let first = candidates.first,
              let content = first["content"] as? [String: Any],
              let parts = content["parts"] as? [[String: Any]],
              let output = parts.first?["text"] as? String else {
            return nil
        }

        return output.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func refineWithOpenAI(text: String, targetLanguageName: String, apiKey: String) async -> String? {
        guard let url = URL(string: "https://api.openai.com/v1/chat/completions") else {
            return nil
        }

        let body: [String: Any] = [
            "model": "gpt-4o-mini",
            "temperature": 0.1,
            "max_tokens": 128,
            "messages": [
                ["role": "system", "content": systemInstruction(targetLanguageName: targetLanguageName)],
                ["role": "user", "content": text]
            ]
        ]

        guard let requestData = try? JSONSerialization.data(withJSONObject: body) else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = requestData

        guard let (data, response) = try? await session.data(for: request),
              let httpResponse = response as? HTTPURLResponse,
              (200..<300).contains(httpResponse.statusCode),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any],
              let output = message["content"] as? String else {
            return nil
        }

        return output.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
