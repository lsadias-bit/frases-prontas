import Foundation
import Combine

/// Camada de persistência defensiva compartilhada entre o app principal e o teclado.
///
/// Estratégia para Apple ID gratuito / sideload:
/// 1. Tenta abrir o container do App Group (`group.com.lucas.frasesprontas`).
/// 2. Se o sideload remover ou invalidar a entitlement de App Group (comum em contas
///    gratuitas com Sideloadly/AltStore), cai automaticamente para armazenamento local
///    (`Application Support`/`Documents` + `UserDefaults.standard`) sem crashar.
public final class SharedStore: ObservableObject {
    public static let shared = SharedStore()

    @Published public private(set) var savedPhrases: [PhraseItem] = []
    @Published public private(set) var progressByID: [String: PhraseProgress] = [:]
    @Published public private(set) var practiceLogs: [String: DailyPracticeLog] = [:]
    @Published public private(set) var settings: UserSettings = UserSettings()
    @Published public private(set) var keyboardHistory: [TranslationHistoryEntry] = []

    /// Indica se o container compartilhado (App Group) realmente funcionou neste dispositivo.
    public let isAppGroupAvailable: Bool
    public let storageDirectoryURL: URL
    private let defaults: UserDefaults

    private let encoder: JSONEncoder = {
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        return enc
    }()

    private let decoder: JSONDecoder = {
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        return dec
    }()

    private enum Files {
        static let savedPhrases = "saved_phrases.json"
        static let progress = "phrase_progress.json"
        static let practiceLogs = "practice_logs.json"
        static let settings = "user_settings.json"
        static let history = "keyboard_history.json"
    }

    private enum Keys {
        static let allowOnlineFallback = "fp_allow_online_fallback"
        static let speechRate = "fp_speech_rate"
        static let slowSpeechRate = "fp_slow_speech_rate"
    }

    public init(appGroupID: String = AppConfig.appGroupID) {
        let fm = FileManager.default
        if let containerURL = fm.containerURL(forSecurityApplicationGroupIdentifier: appGroupID),
           let groupDefaults = UserDefaults(suiteName: appGroupID),
           SharedStore.canWrite(to: containerURL) {
            self.isAppGroupAvailable = true
            self.storageDirectoryURL = containerURL.appendingPathComponent("FrasesProntasData", isDirectory: true)
            self.defaults = groupDefaults
        } else {
            self.isAppGroupAvailable = false
            let fallbackBase = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? fm.urls(for: .documentDirectory, in: .userDomainMask).first
                ?? fm.temporaryDirectory
            self.storageDirectoryURL = fallbackBase.appendingPathComponent("FrasesProntasData", isDirectory: true)
            self.defaults = .standard
        }

        try? fm.createDirectory(at: storageDirectoryURL, withIntermediateDirectories: true)
        reloadAll()
    }

    private static func canWrite(to directory: URL) -> Bool {
        let probe = directory.appendingPathComponent(".fp_probe_\(ProcessInfo.processInfo.processIdentifier)")
        do {
            try Data("ok".utf8).write(to: probe, options: .atomic)
            try? FileManager.default.removeItem(at: probe)
            return true
        } catch {
            return false
        }
    }

    // MARK: - Reload

    public func reloadAll() {
        savedPhrases = load([PhraseItem].self, from: Files.savedPhrases) ?? []
        progressByID = load([String: PhraseProgress].self, from: Files.progress) ?? [:]
        practiceLogs = load([String: DailyPracticeLog].self, from: Files.practiceLogs) ?? [:]
        settings = load(UserSettings.self, from: Files.settings) ?? UserSettings()
        keyboardHistory = load([TranslationHistoryEntry].self, from: Files.history) ?? []
    }

    public func allPhrases(seed: [PhraseItem] = PhraseSeed.all) -> [PhraseItem] {
        // Frases salvas aparecem primeiro para fácil revisão.
        savedPhrases.sorted(by: { $0.createdAt > $1.createdAt }) + seed
    }

    // MARK: - Frases salvas

    @discardableResult
    public func savePhrase(
        english: String,
        portuguese: String,
        situation: PhraseSituation = .conversa,
        source: PhraseSource = .keyboard,
        note: String? = nil
    ) -> PhraseItem? {
        let cleanEN = english.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPT = portuguese.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanEN.isEmpty, !cleanPT.isEmpty else { return nil }

        // Evita duplicatas idênticas (case-insensitive).
        if let existing = savedPhrases.first(where: {
            $0.english.caseInsensitiveCompare(cleanEN) == .orderedSame &&
            $0.portuguese.caseInsensitiveCompare(cleanPT) == .orderedSame
        }) {
            return existing
        }

        let item = PhraseItem(
            english: cleanEN,
            portuguese: cleanPT,
            situation: situation,
            source: source,
            note: note
        )
        savedPhrases.insert(item, at: 0)
        persist(savedPhrases, to: Files.savedPhrases)
        return item
    }

    public func deleteSavedPhrase(id: UUID) {
        savedPhrases.removeAll { $0.id == id }
        progressByID.removeValue(forKey: id.uuidString)
        persist(savedPhrases, to: Files.savedPhrases)
        persist(progressByID, to: Files.progress)
    }

    public func deleteSavedPhrase(at offsets: IndexSet, in filteredList: [PhraseItem]) {
        for index in offsets {
            guard filteredList.indices.contains(index) else { continue }
            let item = filteredList[index]
            if item.isUserSaved {
                deleteSavedPhrase(id: item.id)
            }
        }
    }

    // MARK: - Histórico local do teclado

    public func recordKeyboardTranslation(
        portuguese: String,
        english: String,
        engineLabel: String
    ) {
        let cleanPT = portuguese.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanEN = english.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanPT.isEmpty, !cleanEN.isEmpty else { return }

        if keyboardHistory.first?.portuguese == cleanPT && keyboardHistory.first?.english == cleanEN {
            return
        }

        let entry = TranslationHistoryEntry(
            portuguese: cleanPT,
            english: cleanEN,
            engineLabel: engineLabel
        )
        keyboardHistory.insert(entry, at: 0)
        if keyboardHistory.count > 60 {
            keyboardHistory = Array(keyboardHistory.prefix(60))
        }
        persist(keyboardHistory, to: Files.history)
    }

    // MARK: - Revisão espaçada & treino

    public func progress(for phraseID: UUID) -> PhraseProgress {
        progressByID[phraseID.uuidString] ?? PhraseProgress(phraseID: phraseID)
    }

    public func recordReview(
        phraseID: UUID,
        mastery: MasteryLevel,
        sessionMinutesDelta: Double = 0.45,
        now: Date = Date()
    ) {
        let calendar = Calendar.current
        var item = progress(for: phraseID)
        item.mastery = mastery
        item.lastReviewedAt = now
        item.reviewCount += 1

        switch mastery {
        case .travando:
            // Volta ainda hoje / no máximo amanhã.
            item.nextReviewAt = calendar.date(byAdding: .hour, value: 6, to: now)
                ?? now.addingTimeInterval(6 * 3600)
        case .saindo:
            item.nextReviewAt = calendar.date(byAdding: .day, value: 3, to: now)
                ?? now.addingTimeInterval(3 * 24 * 3600)
        case .automatica:
            item.nextReviewAt = calendar.date(byAdding: .day, value: 14, to: now)
                ?? now.addingTimeInterval(14 * 24 * 3600)
        case .nova:
            item.nextReviewAt = now
        }

        progressByID[phraseID.uuidString] = item
        persist(progressByID, to: Files.progress)

        let key = DailyPracticeLog.makeDayKey(for: now, calendar: calendar)
        var log = practiceLogs[key] ?? DailyPracticeLog(dayKey: key, minutes: 0, reviewedCount: 0)
        log.minutes += max(0, sessionMinutesDelta)
        log.reviewedCount += 1
        practiceLogs[key] = log
        persist(practiceLogs, to: Files.practiceLogs)
    }

    public func buildDailySession(
        size: Int = AppConfig.dailySessionSize,
        now: Date = Date()
    ) -> [PhraseItem] {
        let all = allPhrases()
        let dueSaved = all.filter { $0.isUserSaved && progress(for: $0.id).isDue(on: now) }
        let dueStruggling = all.filter { !$0.isUserSaved && progress(for: $0.id).mastery == .travando && progress(for: $0.id).isDue(on: now) }
        let dueSaindo = all.filter { !$0.isUserSaved && progress(for: $0.id).mastery == .saindo && progress(for: $0.id).isDue(on: now) }
        let unreviewed = all.filter { !$0.isUserSaved && progress(for: $0.id).reviewCount == 0 }.shuffled()
        let remaining = all.filter { !$0.isUserSaved && progress(for: $0.id).mastery == .automatica }.shuffled()

        var picked: [PhraseItem] = []
        var usedIDs = Set<UUID>()

        for pool in [dueSaved, dueStruggling, dueSaindo, unreviewed, remaining, all.shuffled()] {
            for item in pool where !usedIDs.contains(item.id) {
                picked.append(item)
                usedIDs.insert(item.id)
                if picked.count >= size { return picked }
            }
        }
        return picked
    }

    public func currentStreak(asOf now: Date = Date()) -> Int {
        let calendar = Calendar.current
        var streak = 0
        var day = calendar.startOfDay(for: now)

        // Se ainda não treinou hoje, permite manter o streak contado até ontem.
        let todayKey = DailyPracticeLog.makeDayKey(for: day, calendar: calendar)
        if (practiceLogs[todayKey]?.reviewedCount ?? 0) == 0 {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: day) else { return 0 }
            day = yesterday
        }

        while true {
            let key = DailyPracticeLog.makeDayKey(for: day, calendar: calendar)
            guard let log = practiceLogs[key], log.reviewedCount > 0 else { break }
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return streak
    }

    public func last7DaysLogs(asOf now: Date = Date()) -> [(label: String, minutes: Double, reviews: Int, date: Date)] {
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pt_BR")
        formatter.dateFormat = "EEE"

        let today = calendar.startOfDay(for: now)
        return (0..<7).reversed().compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let key = DailyPracticeLog.makeDayKey(for: date, calendar: calendar)
            let log = practiceLogs[key]
            let short = formatter.string(from: date).replacingOccurrences(of: ".", with: "").capitalized
            return (label: short, minutes: log?.minutes ?? 0, reviews: log?.reviewedCount ?? 0, date: date)
        }
    }

    // MARK: - Configurações

    public func updateSettings(_ transform: (inout UserSettings) -> Void) {
        var copy = settings
        transform(&copy)
        settings = copy
        persist(settings, to: Files.settings)

        // Espelha flags leves no UserDefaults para leitura imediata na extensão de teclado.
        defaults.set(settings.allowOnlineFallback, forKey: Keys.allowOnlineFallback)
        defaults.set(settings.speechRate, forKey: Keys.speechRate)
        defaults.set(settings.slowSpeechRate, forKey: Keys.slowSpeechRate)
    }

    public func cachedAllowOnlineFallback() -> Bool {
        if defaults.object(forKey: Keys.allowOnlineFallback) != nil {
            return defaults.bool(forKey: Keys.allowOnlineFallback)
        }
        return settings.allowOnlineFallback
    }

    public func resetProgressOnly() {
        progressByID = [:]
        practiceLogs = [:]
        persist(progressByID, to: Files.progress)
        persist(practiceLogs, to: Files.practiceLogs)
    }

    public func resetEverythingIncludingSaved() {
        progressByID = [:]
        practiceLogs = [:]
        savedPhrases = []
        keyboardHistory = []
        persist(progressByID, to: Files.progress)
        persist(practiceLogs, to: Files.practiceLogs)
        persist(savedPhrases, to: Files.savedPhrases)
        persist(keyboardHistory, to: Files.history)
    }

    // MARK: - IO JSON

    private func load<T: Decodable>(_ type: T.Type, from filename: String) -> T? {
        let url = storageDirectoryURL.appendingPathComponent(filename)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? decoder.decode(T.self, from: data)
    }

    private func persist<T: Encodable>(_ value: T, to filename: String) {
        let url = storageDirectoryURL.appendingPathComponent(filename)
        guard let data = try? encoder.encode(value) else { return }
        try? data.write(to: url, options: .atomic)
    }
}
