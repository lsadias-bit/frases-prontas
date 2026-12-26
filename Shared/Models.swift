import Foundation

/// As 10 situações reais da rotina do Lucas (enfermeiro/coordenador APH em São Paulo).
public enum PhraseSituation: String, CaseIterable, Codable, Identifiable {
    case acordar
    case transporte
    case plantao
    case chegandoCasa = "chegando_casa"
    case comida
    case treino
    case conversa
    case compras
    case viagem
    case resgate

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .acordar: return "Acordar e manhã"
        case .transporte: return "Indo para o trabalho"
        case .plantao: return "No plantão / APH"
        case .chegandoCasa: return "Chegando em casa"
        case .comida: return "Comida e dieta"
        case .treino: return "Treino e corpo"
        case .conversa: return "Dia a dia"
        case .compras: return "Compras e dinheiro"
        case .viagem: return "Viagem"
        case .resgate: return "Frases de resgate"
        }
    }

    public var shortTitle: String {
        switch self {
        case .acordar: return "Manhã"
        case .transporte: return "Transporte"
        case .plantao: return "Plantão"
        case .chegandoCasa: return "Casa"
        case .comida: return "Comida"
        case .treino: return "Treino"
        case .conversa: return "Dia a dia"
        case .compras: return "Compras"
        case .viagem: return "Viagem"
        case .resgate: return "Resgate"
        }
    }

    public var symbolName: String {
        switch self {
        case .acordar: return "sunrise.fill"
        case .transporte: return "tram.fill"
        case .plantao: return "cross.case.fill"
        case .chegandoCasa: return "house.fill"
        case .comida: return "fork.knife"
        case .treino: return "figure.strengthtraining.traditional"
        case .conversa: return "bubble.left.and.bubble.right.fill"
        case .compras: return "creditcard.fill"
        case .viagem: return "airplane"
        case .resgate: return "lifepreserver.fill"
        }
    }
}

/// Nível de domínio usado na revisão espaçada simples.
public enum MasteryLevel: String, CaseIterable, Codable, Identifiable {
    case nova
    case travando
    case saindo
    case automatica

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .nova: return "Nova"
        case .travando: return "Travando"
        case .saindo: return "Saindo"
        case .automatica: return "Automática"
        }
    }

    /// Intervalo em dias até a próxima revisão.
    public var intervalDays: Int {
        switch self {
        case .nova: return 0
        case .travando: return 1
        case .saindo: return 3
        case .automatica: return 14
        }
    }
}

public enum PhraseSource: String, Codable {
    case seed
    case keyboard
    case custom
}

public struct PhraseItem: Identifiable, Codable, Equatable, Hashable {
    public let id: UUID
    public var english: String
    public var portuguese: String
    public var situation: PhraseSituation
    public var source: PhraseSource
    public var note: String?
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        english: String,
        portuguese: String,
        situation: PhraseSituation,
        source: PhraseSource = .seed,
        note: String? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.english = english
        self.portuguese = portuguese
        self.situation = situation
        self.source = source
        self.note = note
        self.createdAt = createdAt
    }

    public var isUserSaved: Bool {
        source == .keyboard || source == .custom
    }
}

/// Progresso de revisão espaçada para uma frase específica.
public struct PhraseProgress: Codable, Equatable {
    public var phraseID: UUID
    public var mastery: MasteryLevel
    public var lastReviewedAt: Date?
    public var nextReviewAt: Date?
    public var reviewCount: Int

    public init(
        phraseID: UUID,
        mastery: MasteryLevel = .nova,
        lastReviewedAt: Date? = nil,
        nextReviewAt: Date? = nil,
        reviewCount: Int = 0
    ) {
        self.phraseID = phraseID
        self.mastery = mastery
        self.lastReviewedAt = lastReviewedAt
        self.nextReviewAt = nextReviewAt
        self.reviewCount = reviewCount
    }

    public func isDue(on date: Date = Date()) -> Bool {
        guard let nextReviewAt else { return true }
        return nextReviewAt <= date
    }
}

/// Registro diário de prática para o gráfico de minutos e streak.
public struct DailyPracticeLog: Codable, Equatable, Identifiable {
    /// Formato yyyy-MM-dd no calendário local.
    public var id: String { dayKey }
    public var dayKey: String
    public var minutes: Double
    public var reviewedCount: Int

    public init(dayKey: String, minutes: Double, reviewedCount: Int) {
        self.dayKey = dayKey
        self.minutes = minutes
        self.reviewedCount = reviewedCount
    }

    public static func makeDayKey(for date: Date = Date(), calendar: Calendar = .current) -> String {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        let year = components.year ?? 2026
        let month = components.month ?? 1
        let day = components.day ?? 1
        return String(format: "%04d-%02d-%02d", year, month, day)
    }
}

/// Preferências compartilhadas entre app e teclado (quando App Group está disponível).
public struct UserSettings: Codable, Equatable {
    /// Velocidade normal do AVSpeechSynthesizer (padrão iOS: ~0.50).
    public var speechRate: Float
    /// Velocidade lenta para treinar escuta e pronúncia.
    public var slowSpeechRate: Float
    /// Lembrete diário local opcional.
    public var reminderEnabled: Bool
    public var reminderHour: Int
    public var reminderMinute: Int
    /// Desligado por padrão para garantir 100% offline/privacidade.
    /// Quando ligado explicitamente, permite fallback gratuito via API pública MyMemory
    /// caso o framework Translation da Apple não esteja disponível no teclado.
    public var allowOnlineFallback: Bool

    public init(
        speechRate: Float = 0.48,
        slowSpeechRate: Float = 0.34,
        reminderEnabled: Bool = false,
        reminderHour: Int = AppConfig.defaultReminderHour,
        reminderMinute: Int = AppConfig.defaultReminderMinute,
        allowOnlineFallback: Bool = false
    ) {
        self.speechRate = speechRate
        self.slowSpeechRate = slowSpeechRate
        self.reminderEnabled = reminderEnabled
        self.reminderHour = reminderHour
        self.reminderMinute = reminderMinute
        self.allowOnlineFallback = allowOnlineFallback
    }
}

/// Histórico rápido das traduções feitas no teclado (mantido mesmo sem App Group).
public struct TranslationHistoryEntry: Codable, Equatable, Identifiable {
    public let id: UUID
    public var portuguese: String
    public var english: String
    public var engineLabel: String
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        portuguese: String,
        english: String,
        engineLabel: String,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.portuguese = portuguese
        self.english = english
        self.engineLabel = engineLabel
        self.createdAt = createdAt
    }
}

public enum TranslationEngineKind: String, Codable {
    case localPhraseBank
    case appleTranslation
    case onlineMyMemory
    case unavailable

    public var badgeText: String {
        switch self {
        case .localPhraseBank: return "Acervo local"
        case .appleTranslation: return "Apple Offline"
        case .onlineMyMemory: return "MyMemory"
        case .unavailable: return "Offline"
        }
    }
}
