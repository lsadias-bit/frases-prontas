import Foundation

/// Buscador offline instantâneo sobre o acervo curado + frases salvas.
/// Ignora acentos, pontuação e maiúsculas para dar respostas imediatas enquanto
/// o usuário digita no teclado.
public enum PhraseMatcher {
    public struct MatchResult: Equatable {
        public let phrase: PhraseItem
        public let score: Double
        public let isExact: Bool
    }

    public static func normalize(_ text: String) -> String {
        let folded = text
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "pt_BR"))
            .lowercased()

        let cleaned = folded.unicodeScalars.map { scalar -> Character in
            if CharacterSet.alphanumerics.contains(scalar) || CharacterSet.whitespaces.contains(scalar) {
                return Character(scalar)
            }
            return " "
        }

        return String(cleaned)
            .split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
    }

    public static func bestMatch(
        for query: String,
        in phrases: [PhraseItem]
    ) -> MatchResult? {
        let normQuery = normalize(query)
        guard normQuery.count >= 3 else { return nil }

        let queryTokens = Set(normQuery.split(separator: " ").map(String.init)).filter { $0.count >= 2 }
        var best: MatchResult?

        for phrase in phrases {
            let normPT = normalize(phrase.portuguese)
            if normPT == normQuery {
                return MatchResult(phrase: phrase, score: 1.0, isExact: true)
            }

            // Correspondência por substring direta quando a frase digitada tem bom tamanho.
            var score = 0.0
            if normPT.contains(normQuery) && normQuery.count >= 6 {
                score = max(score, Double(normQuery.count) / Double(max(normPT.count, 1)) * 0.94)
            } else if normQuery.contains(normPT) && normPT.count >= 8 {
                score = max(score, Double(normPT.count) / Double(max(normQuery.count, 1)) * 0.90)
            }

            // Jaccard ponderado por palavras úteis.
            let targetTokens = Set(normPT.split(separator: " ").map(String.init)).filter { $0.count >= 2 }
            if !queryTokens.isEmpty && !targetTokens.isEmpty {
                let intersection = queryTokens.intersection(targetTokens).count
                let union = queryTokens.union(targetTokens).count
                if intersection > 0 {
                    let jaccard = Double(intersection) / Double(union)
                    score = max(score, jaccard)
                }
            }

            if score >= 0.72, score > (best?.score ?? 0) {
                best = MatchResult(phrase: phrase, score: score, isExact: score >= 0.98)
            }
        }

        return best
    }
}
