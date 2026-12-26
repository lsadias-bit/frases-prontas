import SwiftUI
import UIKit

struct HomeView: View {
    @EnvironmentObject private var store: SharedStore
    @Binding var selectedTab: MainTabView.Tab

    @State private var testInput: String = ""
    @State private var showRescueMode: Bool = false
    @State private var showTranslationSheet: Bool = false
    @State private var packStatus: TranslationPackStatus = .unknown
    @FocusState private var isTestFieldFocused: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    heroCard
                    quickActionsRow
                    testKeyboardCard
                    setupStepsCard
                    privacyAndSideloadCard
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(AppTheme.background)
            .navigationTitle(AppConfig.appName)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Fechar") {
                        isTestFieldFocused = false
                    }
                }
            }
            .task {
                packStatus = await TranslationService.shared.checkApplePackStatus()
            }
            .fullScreenCover(isPresented: $showRescueMode) {
                RescueModeView()
            }
            .sheet(isPresented: $showTranslationSheet) {
                TranslationDownloadView(packStatus: $packStatus)
            }
        }
    }

    // MARK: - Hero

    private var heroCard: some View {
        let streak = store.currentStreak()
        let savedCount = store.savedPhrases.count
        let automaticCount = store.allPhrases().filter { store.progress(for: $0.id).mastery == .automatica }.count

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("META · 31/12/2027")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppTheme.accent)
                    Text("Falar inglês sem travar")
                        .font(.title2.bold())
                        .foregroundStyle(AppTheme.primaryText)
                }
                Spacer()
                Image(systemName: "waveform.and.mic")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(AppTheme.accent)
                    .padding(12)
                    .background(AppTheme.accentSoft, in: Circle())
            }

            HStack(spacing: 12) {
                statPill(value: "\(streak)d", label: "Sequência", icon: "flame.fill")
                statPill(value: "\(automaticCount)", label: "Automáticas", icon: "checkmark.seal.fill")
                statPill(value: "\(savedCount)", label: "Salvas", icon: "bookmark.fill")
            }

            Button {
                selectedTab = .training
            } label: {
                HStack {
                    Image(systemName: "play.fill")
                    Text("Começar treino de 10 frases")
                        .fontWeight(.bold)
                    Spacer()
                    Image(systemName: "chevron.right")
                }
                .padding(.vertical, 13)
                .padding(.horizontal, 16)
                .foregroundStyle(.black)
                .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .surfaceCard()
    }

    private func statPill(value: String, label: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundStyle(AppTheme.accent)
                Text(value)
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(AppTheme.primaryText)
            }
            Text(label)
                .font(.caption2)
                .foregroundStyle(AppTheme.secondaryText)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Ações rápidas (Modo trava + Pacote offline)

    private var quickActionsRow: some View {
        HStack(spacing: 12) {
            Button {
                showRescueMode = true
            } label: {
                VStack(alignment: .leading, spacing: 8) {
                    Image(systemName: "lifepreserver.fill")
                        .font(.title2)
                        .foregroundStyle(AppTheme.danger)
                    Text("Modo trava")
                        .font(.headline)
                        .foregroundStyle(AppTheme.primaryText)
                    Text("Frases de resgate rápidas")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                        .lineLimit(2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .surfaceCard(padding: 15)
            }
            .buttonStyle(.plain)

            Button {
                showTranslationSheet = true
            } label: {
                VStack(alignment: .leading, spacing: 8) {
                    Image(systemName: packStatus == .installed ? "checkmark.circle.fill" : "arrow.down.circle.fill")
                        .font(.title2)
                        .foregroundStyle(AppTheme.accent)
                    Text("Tradução offline")
                        .font(.headline)
                        .foregroundStyle(AppTheme.primaryText)
                    Text(packStatusLabel)
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                        .lineLimit(2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .surfaceCard(padding: 15)
            }
            .buttonStyle(.plain)
        }
    }

    private var packStatusLabel: String {
        switch packStatus {
        case .installed: return "Pacote PT-EN instalado"
        case .supportedNeedsDownload: return "Toque para baixar PT-EN"
        case .requiresIOS18: return "Requer iOS 18+ · ver opções"
        case .unsupported: return "Não suportado neste aparelho"
        case .unknown: return "Toque para verificar"
        }
    }

    // MARK: - Campo de teste do teclado

    private var testKeyboardCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Testar teclado agora", systemImage: "keyboard.fill")
                    .font(.headline)
                    .foregroundStyle(AppTheme.primaryText)
                Spacer()
                if !testInput.isEmpty {
                    Button("Limpar") {
                        testInput = ""
                    }
                    .font(.caption.bold())
                    .foregroundStyle(AppTheme.accent)
                }
            }

            Text("Toque abaixo, mude no globo para \"Frases Prontas\" e digite: Estou quase em casa")
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)

            TextField("Digite em português para testar...", text: $testInput, axis: .vertical)
                .lineLimit(2...4)
                .focused($isTestFieldFocused)
                .padding(12)
                .background(AppTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(AppTheme.border, lineWidth: 1)
                )
        }
        .surfaceCard()
    }

    // MARK: - Passo a passo visual de ativação

    private var setupStepsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Ativar teclado em 3 passos", systemImage: "list.number")
                .font(.headline)
                .foregroundStyle(AppTheme.primaryText)

            stepRow(
                number: "1",
                title: "Adicione o teclado no iOS",
                detail: "Ajustes > Geral > Teclado > Teclados > Adicionar novo teclado > Frases Prontas."
            )
            stepRow(
                number: "2",
                title: "Ative \"Permitir Acesso Total\"",
                detail: "Toque em Frases Prontas na lista de teclados e ligue Permitir Acesso Total."
            )
            stepRow(
                number: "3",
                title: "Por que pedimos Acesso Total?",
                detail: "O iOS bloqueia áudio (AVSpeechSynthesizer), tradução completa e compartilhamento com o app sem isso. Este app é pessoal, sem anúncios, sem login e por padrão nada sai do seu iPhone."
            )

            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            } label: {
                HStack {
                    Image(systemName: "gear")
                    Text("Abrir Ajustes do iOS")
                        .fontWeight(.semibold)
                    Spacer()
                    Image(systemName: "arrow.up.right")
                }
                .padding(.vertical, 12)
                .padding(.horizontal, 14)
                .foregroundStyle(AppTheme.accent)
                .background(AppTheme.accentSoft, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .surfaceCard()
    }

    private func stepRow(number: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .font(.subheadline.bold())
                .foregroundStyle(.black)
                .frame(width: 26, height: 26)
                .background(AppTheme.accent, in: Circle())

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.primaryText)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
            }
        }
    }

    // MARK: - Aviso honesto sobre 7 dias & App Group

    private var privacyAndSideloadCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Sobre Apple ID gratuito (7 dias)", systemImage: "clock.badge.exclamationmark")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(AppTheme.warning)

            Text("Apps instalados com Apple ID gratuito expiram em 7 dias. Para renovar sem perder seus dados, basta reinstalar o mesmo .ipa por cima no Sideloadly ou deixar o AltStore renovar automaticamente pelo Wi-Fi.")
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)

            Divider()
                .overlay(AppTheme.border)

            HStack(spacing: 8) {
                Image(systemName: store.isAppGroupAvailable ? "checkmark.shield.fill" : "internaldrive.fill")
                    .foregroundStyle(store.isAppGroupAvailable ? AppTheme.accent : AppTheme.warning)
                Text(
                    store.isAppGroupAvailable
                        ? "App Group ativo: frases salvas no teclado aparecem aqui na hora."
                        : "Modo local defensivo: o sideload desativou App Group. O teclado continua traduzindo e salva seu histórico localmente sem quebrar."
                )
                .font(.caption2)
                .foregroundStyle(AppTheme.secondaryText)
            }
        }
        .surfaceCard()
    }
}
