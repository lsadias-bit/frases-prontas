import SwiftUI
#if canImport(Translation)
import Translation
#endif

/// Tela para verificar e baixar o pacote offline Português ↔ Inglês do framework Translation da Apple.
struct TranslationDownloadView: View {
    @Binding var packStatus: TranslationPackStatus
    @Environment(\.dismiss) private var dismiss

    @State private var samplePortuguese: String = "Estou quase em casa e preciso de um banho."
    @State private var sampleEnglish: String = ""
    @State private var statusMessage: String = ""
    @State private var showIOS17Sheet: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    statusCard
                    downloadActionCard
                    testCard
                }
                .padding(16)
            }
            .background(AppTheme.background)
            .navigationTitle("Tradução offline")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fechar") { dismiss() }
                }
            }
            .task {
                packStatus = await TranslationService.shared.checkApplePackStatus()
            }
        }
    }

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: packStatus == .installed ? "checkmark.circle.fill" : "globe")
                    .font(.title2)
                    .foregroundStyle(packStatus == .installed ? AppTheme.accent : AppTheme.warning)
                Text(titleForStatus)
                    .font(.headline)
                    .foregroundStyle(AppTheme.primaryText)
            }
            Text(detailForStatus)
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)

            if !statusMessage.isEmpty {
                Text(statusMessage)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.accent)
            }
        }
        .surfaceCard()
    }

    private var titleForStatus: String {
        switch packStatus {
        case .installed: return "Pacote PT-BR → en-US instalado"
        case .supportedNeedsDownload: return "Pacote disponível para download"
        case .requiresIOS18: return "Seu iOS está no 17.x"
        case .unsupported: return "Idioma não suportado neste aparelho"
        case .unknown: return "Verificando disponibilidade..."
        }
    }

    private var detailForStatus: String {
        switch packStatus {
        case .installed:
            return "Tudo pronto! A tradução offline funciona no aparelho. No iOS 26+ o teclado também chama esse pacote direto, sem sair da tela."
        case .supportedNeedsDownload:
            return "Baixe uma única vez pelo Wi-Fi. Depois disso, a tradução roda offline no iPhone, de graça e sem enviar texto para servidores."
        case .requiresIOS18:
            return "A API programática de tradução da Apple exige iOS 18+. No iOS 17 você pode usar a folha de tradução do sistema aqui no app ou ativar o fallback gratuito (MyMemory) em Ajustes."
        case .unsupported:
            return "Este dispositivo não suporta o par Português/Inglês no framework Translation. O acervo local de 150+ frases continua funcionando normalmente."
        case .unknown:
            return "Consultando os modelos instalados no sistema..."
        }
    }

    @ViewBuilder
    private var downloadActionCard: some View {
        #if canImport(Translation)
        if #available(iOS 18.0, *) {
            TranslationDownloadButtonIOS18(
                sampleText: samplePortuguese,
                onFinished: { newStatus, translated, message in
                    packStatus = newStatus
                    if let translated { sampleEnglish = translated }
                    statusMessage = message
                }
            )
        } else {
            ios17FallbackCard
        }
        #else
        ios17FallbackCard
        #endif
    }

    private var ios17FallbackCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Fallback no iOS 17.4+")
                .font(.headline)
                .foregroundStyle(AppTheme.primaryText)
            Text("No iOS 17, use o botão abaixo para abrir a folha nativa de tradução da Apple no app.")
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)

            Button {
                showIOS17Sheet = true
            } label: {
                Label("Abrir tradutor do iOS", systemImage: "character.bubble.fill")
                    .font(.headline.weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .foregroundStyle(.black)
                    .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
            .modifier(IOS17TranslationSheetModifier(isPresented: $showIOS17Sheet, text: samplePortuguese) { replaced in
                sampleEnglish = replaced
            })
        }
        .surfaceCard()
    }

    private var testCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Frase de teste")
                .font(.headline)
                .foregroundStyle(AppTheme.primaryText)

            TextField("Digite em português...", text: $samplePortuguese, axis: .vertical)
                .lineLimit(2...4)
                .padding(12)
                .background(AppTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            if !sampleEnglish.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Resultado em inglês")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppTheme.accent)
                    Text(sampleEnglish)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(AppTheme.primaryText)
                }
                .padding(.top, 4)
            }
        }
        .surfaceCard()
    }
}

#if canImport(Translation)
@available(iOS 18.0, *)
private struct TranslationDownloadButtonIOS18: View {
    let sampleText: String
    let onFinished: (TranslationPackStatus, String?, String) -> Void

    @State private var config: TranslationSession.Configuration?
    @State private var isWorking: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                isWorking = true
                if config == nil {
                    config = TranslationSession.Configuration(
                        source: TranslationService.sourceLanguage,
                        target: TranslationService.targetLanguage
                    )
                } else {
                    config?.invalidate()
                }
            } label: {
                HStack {
                    if isWorking {
                        ProgressView()
                            .tint(.black)
                    } else {
                        Image(systemName: "arrow.down.circle.fill")
                    }
                    Text(isWorking ? "Preparando pacote..." : "Baixar / testar pacote PT-EN")
                        .fontWeight(.bold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .foregroundStyle(.black)
                .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(isWorking)
            .translationTask(config) { session in
                do {
                    try await session.prepareTranslation()
                    let response = try await session.translate(sampleText)
                    let updated = await TranslationService.shared.checkApplePackStatus()
                    await MainActor.run {
                        isWorking = false
                        onFinished(updated, response.targetText, "Pacote pronto e testado com sucesso!")
                    }
                } catch {
                    let updated = await TranslationService.shared.checkApplePackStatus()
                    await MainActor.run {
                        isWorking = false
                        onFinished(updated, nil, "Não foi possível preparar o pacote agora (teste em iPhone real com Wi-Fi).")
                    }
                }
            }

            Text("Dica: o framework Translation da Apple só funciona em iPhone físico (não roda no simulador).")
                .font(.caption2)
                .foregroundStyle(AppTheme.secondaryText)
        }
        .surfaceCard()
    }
}
#endif

private struct IOS17TranslationSheetModifier: ViewModifier {
    @Binding var isPresented: Bool
    let text: String
    let onReplace: (String) -> Void

    func body(content: Content) -> some View {
        #if canImport(Translation)
        if #available(iOS 17.4, *) {
            content.translationPresentation(isPresented: $isPresented, text: text) { replaced in
                onReplace(replaced)
            }
        } else {
            content
        }
        #else
        content
        #endif
    }
}
