import Foundation

/// Centraliza identificadores fáceis de trocar caso você altere o nome do app ou o Bundle ID.
/// Ao mudar esses valores, atualize também `project.yml`, os arquivos em `Config/`
/// e o `README.md`.
public enum AppConfig {
    public static let appName = "Frases Prontas"
    public static let appBundleID = "com.lucas.frasesprontas"
    public static let keyboardBundleID = "com.lucas.frasesprontas.teclado"

    /// Deve coincidir exatamente com `com.apple.security.application-groups` em
    /// `Config/App.entitlements` e `Config/Keyboard.entitlements`.
    /// Com Apple ID gratuito/sideload, esse container pode ficar indisponível;
    /// o `SharedStore` faz fallback defensivo automático para armazenamento local.
    public static let appGroupID = "group.com.lucas.frasesprontas"

    /// Meta de fluência do Lucas: 31/12/2027.
    public static let goalStartDate: Date = {
        var components = DateComponents()
        components.year = 2026
        components.month = 12
        components.day = 26
        return Calendar.current.date(from: components) ?? Date()
    }()

    public static let goalTargetDate: Date = {
        var components = DateComponents()
        components.year = 2027
        components.month = 12
        components.day = 31
        return Calendar.current.date(from: components) ?? Date().addingTimeInterval(365 * 24 * 3600)
    }()

    public static let dailySessionSize = 10
    public static let defaultReminderHour = 20
    public static let defaultReminderMinute = 0
}
