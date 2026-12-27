import Foundation

/// Zero-latency local Turkish -> English translator using an embedded dictionary,
/// phrase matcher, and Turkish morphology/suffix analyzer.
final class InstantLocalTranslator {
    static let shared = InstantLocalTranslator()

    private struct DictionaryPayload: Decodable {
        let phrases: [String: String]
        let words: [String: String]
    }

    private let phrases: [(turkish: String, english: String)]
    private let words: [String: String]
    private let trLocale = Locale(identifier: "tr_TR")

    private init() {
        if let url = Bundle.main.url(forResource: "tr_en_dictionary", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let payload = try? JSONDecoder().decode(DictionaryPayload.self, from: data) {
            self.phrases = payload.phrases
                .map { ($0.key.lowercased(with: Locale(identifier: "tr_TR")), $0.value) }
                .sorted { $0.turkish.count > $1.turkish.count }
            self.words = Dictionary(
                uniqueKeysWithValues: payload.words.map {
                    ($0.key.lowercased(with: Locale(identifier: "tr_TR")), $0.value)
                }
            )
        } else {
            self.phrases = []
            self.words = [:]
        }
    }

    func translate(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }

        var working = trimmed.lowercased(with: trLocale)

        // 0. Check user's custom dictionary first (longest match first)
        let customEntries = SharedSettingsStore.shared.loadCustomDictionary()
            .map { ($0.turkish.lowercased(with: trLocale), $0.english) }
            .sorted { $0.0.count > $1.0.count }

        for entry in customEntries where working.contains(entry.0) {
            let token = "__PHRASE_\(entry.1.replacingOccurrences(of: " ", with: "_"))__"
            working = replaceWholePhrase(entry.0, with: token, in: working)
        }

        // 1. Replace multi-word phrases & idioms first (longest match first)
        for entry in phrases {
            if working.contains(entry.turkish) {
                let token = "__PHRASE_\(entry.english.replacingOccurrences(of: " ", with: "_"))__"
                working = replaceWholePhrase(entry.turkish, with: token, in: working)
            }
        }

        let tokens = working.split(separator: " ", omittingEmptySubsequences: true)
        var translatedTokens: [String] = []

        var i = 0
        while i < tokens.count {
            let rawToken = String(tokens[i])

            if rawToken.hasPrefix("__PHRASE_") && rawToken.hasSuffix("__") {
                let start = rawToken.index(rawToken.startIndex, offsetBy: 9)
                let end = rawToken.index(rawToken.endIndex, offsetBy: -2)
                let restored = String(rawToken[start..<end]).replacingOccurrences(of: "_", with: " ")
                translatedTokens.append(restored)
                i += 1
                continue
            }

            let (cleanWord, trailingPunctuation) = splitTrailingPunctuation(rawToken)

            // Handle Turkish question particle: "geliyor musun", "hazır mısın", "evde mi"
            if i + 1 < tokens.count {
                let (nextClean, nextPunct) = splitTrailingPunctuation(String(tokens[i + 1]))
                if let questionResult = translateWithQuestionParticle(word: cleanWord, particle: nextClean) {
                    translatedTokens.append(questionResult + (nextPunct.isEmpty ? "?" : nextPunct))
                    i += 2
                    continue
                }
            }

            let translated = translateSingleWord(cleanWord)
            translatedTokens.append(translated + trailingPunctuation)
            i += 1
        }

        let joined = translatedTokens.joined(separator: " ")
        return capitalizeFirstLetter(joined)
    }

    // MARK: - Question Particle ("mı / mi / mu / mü / musun / misin...")

    private func translateWithQuestionParticle(word: String, particle: String) -> String? {
        let questionParticles: [String: String] = [
            "mı": "is", "mi": "is", "mu": "is", "mü": "is",
            "mıyım": "am I", "miyim": "am I", "muyum": "am I", "müyüm": "am I",
            "mısın": "are you", "misin": "are you", "musun": "are you", "müsün": "are you",
            "mıyız": "are we", "miyiz": "are we", "muyuz": "are we", "müyüz": "are we",
            "mısınız": "are you", "misiniz": "are you", "musunuz": "are you", "müsünüz": "are you"
        ]
        guard let qPrefix = questionParticles[particle] else { return nil }
        let base = translateSingleWord(word)
        return "\(qPrefix) \(base)"
    }

    // MARK: - Single Word + Morphology Engine

    private func translateSingleWord(_ word: String) -> String {
        guard !word.isEmpty else { return "" }
        if let direct = words[word] {
            return direct
        }

        if let verbTranslation = translateVerb(word) {
            return verbTranslation
        }

        if let nounTranslation = translateNounOrAdjective(word) {
            return nounTranslation
        }

        return word
    }

    private func translateVerb(_ word: String) -> String? {
        // Negative present continuous: -miyorum / -mıyorum / -müyorum / -muyorum
        let negProgMap: [(String, String)] = [
            ("miyorum", "I'm not"), ("mıyorum", "I'm not"), ("muyorum", "I'm not"), ("müyorum", "I'm not"),
            ("miyorsun", "you aren't"), ("mıyorsun", "you aren't"), ("muyorsun", "you aren't"), ("müyorsun", "you aren't"),
            ("miyor", "isn't"), ("mıyor", "isn't"), ("muyor", "isn't"), ("müyor", "isn't"),
            ("miyoruz", "we aren't"), ("mıyoruz", "we aren't"), ("muyoruz", "we aren't"), ("müyoruz", "we aren't")
        ]
        for (suffix, prefix) in negProgMap where word.hasSuffix(suffix) && word.count > suffix.count + 1 {
            let rawStem = String(word.dropLast(suffix.count))
            if let verb = lookupVerbStem(rawStem) {
                return "\(prefix) \(ingForm(verb))"
            }
        }

        // Positive present continuous: -iyorum / -ıyorum / -uyorum / -üyorum / -yorum
        let posProgMap: [(String, String)] = [
            ("iyorum", "I'm"), ("ıyorum", "I'm"), ("uyorum", "I'm"), ("üyorum", "I'm"), ("yorum", "I'm"),
            ("iyorsun", "you're"), ("ıyorsun", "you're"), ("uyorsun", "you're"), ("üyorsun", "you're"), ("yorsun", "you're"),
            ("iyoruz", "we're"), ("ıyoruz", "we're"), ("uyoruz", "we're"), ("üyoruz", "we're"), ("yoruz", "we're"),
            ("iyorlar", "they're"), ("ıyorlar", "they're"), ("uyorlar", "they're"), ("üyorlar", "they're"), ("yorlar", "they're"),
            ("iyor", "is"), ("ıyor", "is"), ("uyor", "is"), ("üyor", "is"), ("yor", "is")
        ]
        for (suffix, prefix) in posProgMap where word.hasSuffix(suffix) && word.count > suffix.count + 1 {
            let rawStem = String(word.dropLast(suffix.count))
            if let verb = lookupVerbStem(rawStem) {
                return "\(prefix) \(ingForm(verb))"
            }
        }

        // Negative past: -medim / -madım...
        let negPastMap: [(String, String)] = [
            ("medim", "I didn't"), ("madım", "I didn't"),
            ("medin", "you didn't"), ("madın", "you didn't"),
            ("medi", "didn't"), ("madı", "didn't"),
            ("medik", "we didn't"), ("madık", "we didn't"),
            ("mediler", "they didn't"), ("madılar", "they didn't")
        ]
        for (suffix, prefix) in negPastMap where word.hasSuffix(suffix) && word.count > suffix.count + 1 {
            let rawStem = String(word.dropLast(suffix.count))
            if let verb = lookupVerbStem(rawStem) {
                return "\(prefix) \(verb)"
            }
        }

        // Positive past: -dim / -dım / -dum / -düm / -tim / -tım / -tum / -tüm
        let posPastMap: [(String, String)] = [
            ("dim", "I"), ("dım", "I"), ("dum", "I"), ("düm", "I"),
            ("tim", "I"), ("tım", "I"), ("tum", "I"), ("tüm", "I"),
            ("din", "you"), ("dın", "you"), ("dun", "you"), ("dün", "you"),
            ("tin", "you"), ("tın", "you"), ("tun", "you"), ("tün", "you"),
            ("dik", "we"), ("dık", "we"), ("duk", "we"), ("dük", "we"),
            ("tik", "we"), ("tık", "we"), ("tuk", "we"), ("tük", "we"),
            ("diler", "they"), ("dılar", "they"), ("dular", "they"), ("düler", "they"),
            ("di", ""), ("dı", ""), ("du", ""), ("dü", ""),
            ("ti", ""), ("tı", ""), ("tu", ""), ("tü", "")
        ]
        for (suffix, subject) in posPastMap where word.hasSuffix(suffix) && word.count > suffix.count + 1 {
            let rawStem = String(word.dropLast(suffix.count))
            if let verb = lookupVerbStem(rawStem) {
                return subject.isEmpty ? "\(verb) (past)" : "\(subject) \(verb) (past)"
            }
        }

        // Future tense: -eceğim / -acağım / -ecek / -acak...
        let futureMap: [(String, String)] = [
            ("eceğim", "I will"), ("acağım", "I will"),
            ("yeceğim", "I will"), ("yacağım", "I will"),
            ("eceksin", "you will"), ("acaksın", "you will"),
            ("ecek", "will"), ("acak", "will"),
            ("eceğiz", "we will"), ("acağız", "we will"),
            ("ecekler", "they will"), ("acaklar", "they will")
        ]
        for (suffix, prefix) in futureMap where word.hasSuffix(suffix) && word.count > suffix.count + 1 {
            let rawStem = String(word.dropLast(suffix.count))
            if let verb = lookupVerbStem(rawStem) {
                return "\(prefix) \(verb)"
            }
        }

        // Ability: -abilirim / -ebilirim
        let canMap: [(String, String)] = [
            ("ebilirim", "I can"), ("abilirim", "I can"),
            ("ebilirsin", "you can"), ("abilirsin", "you can"),
            ("ebilir", "can"), ("abilir", "can"),
            ("ebiliriz", "we can"), ("abiliriz", "we can")
        ]
        for (suffix, prefix) in canMap where word.hasSuffix(suffix) && word.count > suffix.count + 1 {
            let rawStem = String(word.dropLast(suffix.count))
            if let verb = lookupVerbStem(rawStem) {
                return "\(prefix) \(verb)"
            }
        }

        // Optative "let's": -elim / -alım / -yelim / -yalım
        for suffix in ["yelim", "yalım", "elim", "alım"] where word.hasSuffix(suffix) && word.count > suffix.count + 1 {
            let rawStem = String(word.dropLast(suffix.count))
            if let verb = lookupVerbStem(rawStem) {
                return "let's \(verb)"
            }
        }

        return nil
    }

    private func translateNounOrAdjective(_ word: String) -> String? {
        // Copula ("I am ...", "you are ...", "we are ..."): -im/-ım/-um/-üm/-yim/-sin/-iz
        let copulaMap: [(String, String)] = [
            ("yim", "I'm"), ("yım", "I'm"), ("yum", "I'm"), ("yüm", "I'm"),
            ("im", "I'm"), ("ım", "I'm"), ("um", "I'm"), ("üm", "I'm"),
            ("sin", "you're"), ("sın", "you're"), ("sun", "you're"), ("sün", "you're"),
            ("yiz", "we're"), ("yız", "we're"), ("yuz", "we're"), ("yüz", "we're")
        ]
        for (suffix, prefix) in copulaMap where word.hasSuffix(suffix) && word.count > suffix.count + 1 {
            let stem = String(word.dropLast(suffix.count))
            if let resolved = lookupNounOrPlace(stem) {
                return "\(prefix) \(resolved)"
            }
        }

        return lookupNounOrPlace(word)
    }

    private func lookupNounOrPlace(_ word: String) -> String? {
        if let direct = words[word] {
            return direct
        }

        // Locative: -de/-da/-te/-ta
        for suffix in ["de", "da", "te", "ta"] where word.hasSuffix(suffix) && word.count > suffix.count + 1 {
            let stem = String(word.dropLast(suffix.count))
            if let base = lookupPluralOrPossessive(stem) {
                return "at \(base)"
            }
        }

        // Ablative: -den/-dan/-ten/-tan
        for suffix in ["den", "dan", "ten", "tan"] where word.hasSuffix(suffix) && word.count > suffix.count + 1 {
            let stem = String(word.dropLast(suffix.count))
            if let base = lookupPluralOrPossessive(stem) {
                return "from \(base)"
            }
        }

        // Instrumental: -le/-la/-yle/-yla
        for suffix in ["yle", "yla", "le", "la"] where word.hasSuffix(suffix) && word.count > suffix.count + 1 {
            let stem = String(word.dropLast(suffix.count))
            if let base = lookupPluralOrPossessive(stem) {
                return "with \(base)"
            }
        }

        // Dative: -e/-a/-ye/-ya
        for suffix in ["ye", "ya", "e", "a"] where word.hasSuffix(suffix) && word.count > suffix.count + 1 {
            let stem = String(word.dropLast(suffix.count))
            if let base = lookupPluralOrPossessive(stem) {
                return "to \(base)"
            }
        }

        return lookupPluralOrPossessive(word)
    }

    private func lookupPluralOrPossessive(_ word: String) -> String? {
        if let direct = words[word] {
            return direct
        }

        // Consonant softening reverse check (e.g. kitab -> kitap, yemeğ -> yemek)
        if let softened = unsoftenStem(word), let direct = words[softened] {
            return direct
        }

        for suffix in ["ler", "lar"] where word.hasSuffix(suffix) && word.count > suffix.count + 1 {
            let stem = String(word.dropLast(suffix.count))
            if let base = words[stem] ?? unsoftenStem(stem).flatMap({ words[$0] }) {
                return "\(base)s"
            }
        }

        return nil
    }

    private func lookupVerbStem(_ rawStem: String) -> String? {
        if let direct = words[rawStem] {
            return firstMeaning(direct)
        }
        // Handle consonant softening: gid -> git, ed -> et, yap, diy -> de, yiy -> ye
        let irregularStems: [String: String] = [
            "gid": "git", "ed": "et", "diy": "de", "yiy": "ye"
        ]
        if let mapped = irregularStems[rawStem], let direct = words[mapped] {
            return firstMeaning(direct)
        }
        if let softened = unsoftenStem(rawStem), let direct = words[softened] {
            return firstMeaning(direct)
        }
        return nil
    }

    private func unsoftenStem(_ stem: String) -> String? {
        if stem.hasSuffix("b") { return String(stem.dropLast()) + "p" }
        if stem.hasSuffix("c") { return String(stem.dropLast()) + "ç" }
        if stem.hasSuffix("d") { return String(stem.dropLast()) + "t" }
        if stem.hasSuffix("ğ") { return String(stem.dropLast()) + "k" }
        return nil
    }

    private func firstMeaning(_ raw: String) -> String {
        raw.components(separatedBy: "/").first?.trimmingCharacters(in: .whitespaces) ?? raw
    }

    private func ingForm(_ verb: String) -> String {
        if verb.hasSuffix("e") && !verb.hasSuffix("ee") && verb.count > 2 {
            return String(verb.dropLast()) + "ing"
        }
        return "\(verb)ing"
    }

    private func replaceWholePhrase(_ phrase: String, with replacement: String, in text: String) -> String {
        let escaped = NSRegularExpression.escapedPattern(for: phrase)
        let pattern = "(?<!\\p{L})\(escaped)(?!\\p{L})"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else {
            return text
        }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        return regex.stringByReplacingMatches(in: text, options: [], range: range, withTemplate: replacement)
    }

    private func splitTrailingPunctuation(_ token: String) -> (String, String) {
        let punctuation = CharacterSet.punctuationCharacters
        var scalars = Array(token.unicodeScalars)
        var trailing: [UnicodeScalar] = []
        while let last = scalars.last, punctuation.contains(last) {
            trailing.insert(scalars.removeLast(), at: 0)
        }
        return (String(String.UnicodeScalarView(scalars)), String(String.UnicodeScalarView(trailing)))
    }

    private func capitalizeFirstLetter(_ text: String) -> String {
        guard let first = text.first else { return text }
        return String(first).uppercased() + text.dropFirst()
    }
}
