import Foundation
#if canImport(Translation)
import Translation
#endif

public enum TranslationPackStatus: Equatable {
    case installed
    case supportedNeedsDownload
    case unsupported
    case requiresIOS18
    case unknown
}

public struct TranslationResult: Equatable {
    public let sourceText: String
    public let translatedText: String
    public let engine: TranslationEngineKind
    public let statusMessage: String?

    public init(
        sourceText: String,
        translatedText: String,
        engine: TranslationEngineKind,
        statusMessage: String? = nil
    ) {
        self.sourceText = sourceText
        self.translatedText = translatedText
        self.engine = engine
        self.statusMessage = statusMessage
    }
}

/// Serviço de tradução PT-BR → en-US em camadas, 100% gratuito e sem chaves pagas:
///
/// 1. **Acervo local instantâneo** (`PhraseMatcher`): frases salvas + 150 frases embutidas.
/// 2. **Apple Translation Framework** (on-device, gratuito, offline após download):
///    - No app principal (iOS 18+): `TranslationDownloadView` usa `.translationTask` para baixar o pacote.
///    - Na extensão de teclado:
///      - Em iOS 26+ (compilado com Swift 6.2+/Xcode 26+): `TranslationSession(installedSource:target:)` direto e leve.
///      - Em iOS 18–25: ponte opcional via SwiftUI `.translationTask` quando o pacote já está instalado.
/// 3. **Fallback online gratuito (MyMemory, sem chave)** — **desligado por padrão** para preservar
///    privacidade 100% offline. Só é usado se você ativar manualmente em Ajustes e o teclado
///    tiver Acesso Total.
public final class TranslationService {
    public static let shared = TranslationService()

    public static let sourceLanguage = Locale.Language(identifier: "pt-BR")
    public static let targetLanguage = Locale.Language(identifier: "en-US")

    private var memoryCache: [String: TranslationResult] = [:]
    private let cacheLock = NSLock()
    private let session: URLSession

    public init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 3.5
        config.timeoutIntervalForResource = 4.0
        config.waitsForConnectivity = false
        self.session = URLSession(configuration: config)
    }

    // MARK: - Status do pacote offline da Apple

    public func checkApplePackStatus() async -> TranslationPackStatus {
        #if canImport(Translation)
        if #available(iOS 18.0, *) {
            let availability = LanguageAvailability()
            let status = await availability.status(from: Self.sourceLanguage, to: Self.targetLanguage)
            switch status {
            case .installed:
                return .installed
            case .supported:
                return .supportedNeedsDownload
            case .unsupported:
                return .unsupported
            @unknown default:
                return .unknown
            }
        }
        #endif
        return .requiresIOS18
    }

    // MARK: - Tradução principal

    /// Traduz uma frase inteira do português brasileiro para o inglês americano.
    /// - Parameters:
    ///   - text: Texto em português.
    ///   - allowNetwork: `true` somente quando o teclado tem `hasFullAccess == true` (ou no app).
    ///   - preferredStore: `SharedStore` para consultar frases salvas e preferências.
    public func translate(
        _ text: String,
        allowNetwork: Bool,
        store: SharedStore = .shared
    ) async -> TranslationResult {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else {
            return TranslationResult(sourceText: "", translatedText: "", engine: .localPhraseBank)
        }

        let cacheKey = PhraseMatcher.normalize(cleaned)
        if let cached = cachedResult(for: cacheKey) {
            return cached
        }

        // Camada 1: busca exata ou muito próxima no acervo local (150+ frases + salvas).
        let phrases = store.allPhrases()
        if let match = PhraseMatcher.bestMatch(for: cleaned, in: phrases), match.score >= 0.86 {
            let result = TranslationResult(
                sourceText: cleaned,
                translatedText: match.phrase.english,
                engine: .localPhraseBank,
                statusMessage: match.isExact ? "Match exato" : "Frase parecida"
            )
            storeCache(result, for: cacheKey)
            return result
        }

        // Camada 2: Apple Translation Framework (on-device, headless no iOS 26+).
        if let appleTranslated = await translateWithAppleDirectSession(cleaned) {
            let result = TranslationResult(
                sourceText: cleaned,
                translatedText: appleTranslated,
                engine: .appleTranslation,
                statusMessage: nil
            )
            storeCache(result, for: cacheKey)
            return result
        }

        // Camada 3: Fallback online gratuito (MyMemory), somente se habilitado explicitamente pelo usuário.
        let userEnabledFallback = store.cachedAllowOnlineFallback()
        if allowNetwork && userEnabledFallback {
            if let remote = await translateWithMyMemory(cleaned) {
                let result = TranslationResult(
                    sourceText: cleaned,
                    translatedText: remote,
                    engine: .onlineMyMemory,
                    statusMessage: nil
                )
                storeCache(result, for: cacheKey)
                return result
            }
        }

        // Se houver match parcial razoável no acervo local, mostra como sugestão útil.
        if let fallbackMatch = PhraseMatcher.bestMatch(for: cleaned, in: phrases) {
            return TranslationResult(
                sourceText: cleaned,
                translatedText: fallbackMatch.phrase.english,
                engine: .localPhraseBank,
                statusMessage: "Sugestão local"
            )
        }

        let status = await checkApplePackStatus()
        let hint: String
        switch status {
        case .supportedNeedsDownload:
            hint = "Baixe o pacote PT-EN no app (Início)"
        case .requiresIOS18:
            hint = "iOS 17: ative fallback gratuito em Ajustes"
        case .unsupported:
            hint = "Par PT-EN indisponível neste iPhone"
        default:
            if !allowNetwork {
                hint = "Ative Permitir Acesso Total nos Ajustes"
            } else if !userEnabledFallback {
                hint = "Sem pacote offline · veja Ajustes"
            } else {
                hint = "Sem tradução agora"
            }
        }

        return TranslationResult(
            sourceText: cleaned,
            translatedText: "",
            engine: .unavailable,
            statusMessage: hint
        )
    }

    /// Tenta tradução offline direta usando `TranslationSession(installedSource:target:)` (iOS 26+).
    /// Nunca exibe popup nem falha o teclado caso o pacote não esteja instalado ou o iOS seja anterior.
    private func translateWithAppleDirectSession(_ text: String) async -> String? {
        #if canImport(Translation) && compiler(>=6.2)
        if #available(iOS 26.0, *) {
            do {
                let availability = LanguageAvailability()
                let status = await availability.status(from: Self.sourceLanguage, to: Self.targetLanguage)
                guard status == .installed else { return nil }

                let session = TranslationSession(installedSource: Self.sourceLanguage, target: Self.targetLanguage)
                let response = try await session.translate(text)
                let output = response.targetText.trimmingCharacters(in: .whitespacesAndNewlines)
                return output.isEmpty ? nil : output
            } catch {
                return nil
            }
        }
        #endif
        return nil
    }

    // MARK: - Fallback gratuito MyMemory (opt-in)

    private struct MyMemoryResponse: Decodable {
        struct ResponseData: Decodable {
            let translatedText: String?
        }
        let responseData: ResponseData?
        let responseStatus: Int?
    }

    private func translateWithMyMemory(_ text: String) async -> String? {
        guard var components = URLComponents(string: "https://api.mymemory.translated.net/get") else {
            return nil
        }
        components.queryItems = [
            URLQueryItem(name: "q", value: text),
            URLQueryItem(name: "langpair", value: "pt-BR|en-US")
        ]
        guard let url = components.url else { return nil }

        var request = URLRequest(url: url)
        request.timeoutInterval = 3.5

        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                return nil
            }
            let decoded = try JSONDecoder().decode(MyMemoryResponse.self, from: data)
            let raw = decoded.responseData?.translatedText?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !raw.isEmpty else { return nil }
            // Remove entidades HTML simples eventualmente retornadas pela API.
            return raw
                .replacingOccurrences(of: "&quot;", with: "\"")
                .replacingOccurrences(of: "&#39;", with: "'")
                .replacingOccurrences(of: "&amp;", with: "&")
                .replacingOccurrences(of: "&lt;", with: "<")
                .replacingOccurrences(of: "&gt;", with: ">")
        } catch {
            return nil
        }
    }

    // MARK: - Cache em memória

    private func cachedResult(for key: String) -> TranslationResult? {
        cacheLock.lock()
        defer { cacheLock.unlock() }
        return memoryCache[key]
    }

    private func storeCache(_ result: TranslationResult, for key: String) {
        guard !key.isEmpty else { return }
        cacheLock.lock()
        defer { cacheLock.unlock() }
        if memoryCache.count > 120 {
            memoryCache.removeAll(keepingCapacity: true)
        }
        memoryCache[key] = result
    }

    public func clearCache() {
        cacheLock.lock()
        defer { cacheLock.unlock() }
        memoryCache.removeAll()
    }
}
