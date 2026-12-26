import SwiftUI

struct TrainingView: View {
    @EnvironmentObject private var store: SharedStore
    @EnvironmentObject private var speech: SpeechService

    @State private var session: [PhraseItem] = []
    @State private var currentIndex: Int = 0
    @State private var isRevealed: Bool = false
    @State private var sessionComplete: Bool = false
    @State private var counts: [MasteryLevel: Int] = [.travando: 0, .saindo: 0, .automatica: 0]

    private var currentPhrase: PhraseItem? {
        guard session.indices.contains(currentIndex) else { return nil }
        return session[currentIndex]
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                if sessionComplete {
                    completionCard
                } else if let phrase = currentPhrase {
                    progressHeader
                    Spacer(minLength: 4)
                    flashcard(phrase)
                    Spacer(minLength: 4)
                    if isRevealed {
                        masteryButtons(for: phrase)
                    } else {
                        revealControls(for: phrase)
                    }
                } else {
                    emptySessionCard
                }
            }
            .padding(16)
            .background(AppTheme.background)
            .navigationTitle("Treino do dia")
            .onAppear {
                if session.isEmpty {
                    startNewSession()
                }
            }
        }
    }

    private var progressHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Frase \(min(currentIndex + 1, session.count)) de \(session.count)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.primaryText)
                Spacer()
                Text("Sequência: \(store.currentStreak()) dia(s)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.accent)
            }
            ProgressView(value: Double(currentIndex), total: Double(max(session.count, 1)))
                .tint(AppTheme.accent)
        }
    }

    private func flashcard(_ phrase: PhraseItem) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Label(phrase.situation.title, systemImage: phrase.situation.symbolName)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.accent)
                    .padding(.vertical, 6)
                    .padding(.horizontal, 10)
                    .background(AppTheme.accentSoft, in: Capsule())

                Spacer()

                if phrase.isUserSaved {
                    Label("Salva", systemImage: "bookmark.fill")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(AppTheme.warning)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Como você falaria isso em inglês?")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.secondaryText)

                Text(phrase.portuguese)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(AppTheme.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Divider().overlay(AppTheme.border)

            if isRevealed {
                VStack(alignment: .leading, spacing: 10) {
                    Text("INGLÊS AMERICANO")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(AppTheme.accent)
                    Text(phrase.english)
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundStyle(AppTheme.accent)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            } else {
                Text("Tente falar em voz alta antes de revelar.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 12)
            }

            HStack(spacing: 10) {
                Button {
                    speech.speak(phrase.english, slow: false)
                } label: {
                    Label("Ouvir", systemImage: "speaker.wave.2.fill")
                        .font(.subheadline.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .foregroundStyle(AppTheme.primaryText)
                        .background(AppTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)

                Button {
                    speech.speak(phrase.english, slow: true)
                } label: {
                    Label("Ouvir devagar", systemImage: "tortoise.fill")
                        .font(.subheadline.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .foregroundStyle(AppTheme.primaryText)
                        .background(AppTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .surfaceCard(padding: 22)
        .animation(.spring(duration: 0.28), value: isRevealed)
    }

    private func revealControls(for phrase: PhraseItem) -> some View {
        Button {
            withAnimation(.spring(duration: 0.28)) {
                isRevealed = true
            }
            speech.speak(phrase.english, slow: false)
        } label: {
            Label("Revelar frase", systemImage: "eye.fill")
                .font(.headline.weight(.bold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .foregroundStyle(.black)
                .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func masteryButtons(for phrase: PhraseItem) -> some View {
        VStack(spacing: 10) {
            Text("Como saiu essa frase?")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)

            HStack(spacing: 10) {
                masteryButton(
                    level: .travando,
                    subtitle: "Hoje / amanhã",
                    color: AppTheme.danger,
                    phrase: phrase
                )
                masteryButton(
                    level: .saindo,
                    subtitle: "3 dias",
                    color: AppTheme.warning,
                    phrase: phrase
                )
                masteryButton(
                    level: .automatica,
                    subtitle: "14 dias",
                    color: AppTheme.accent,
                    phrase: phrase
                )
            }
        }
    }

    private func masteryButton(
        level: MasteryLevel,
        subtitle: String,
        color: Color,
        phrase: PhraseItem
    ) -> some View {
        Button {
            record(level, for: phrase)
        } label: {
            VStack(spacing: 4) {
                Text(level.label)
                    .font(.subheadline.weight(.bold))
                Text(subtitle)
                    .font(.caption2)
                    .opacity(0.9)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .foregroundStyle(level == .automatica ? .black : .white)
            .background(color, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var completionCard: some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 62))
                .foregroundStyle(AppTheme.accent)

            Text("Treino concluído!")
                .font(.title.bold())
                .foregroundStyle(AppTheme.primaryText)

            Text("Mais 10 frases na memória rumo a 31/12/2027.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
                .multilineTextAlignment(.center)

            HStack(spacing: 12) {
                summaryChip(label: "Travando", count: counts[.travando] ?? 0, color: AppTheme.danger)
                summaryChip(label: "Saindo", count: counts[.saindo] ?? 0, color: AppTheme.warning)
                summaryChip(label: "Automática", count: counts[.automatica] ?? 0, color: AppTheme.accent)
            }
            .padding(.top, 4)

            Spacer()

            Button {
                startNewSession()
            } label: {
                Label("Treinar mais 10 frases", systemImage: "arrow.clockwise")
                    .font(.headline.weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .foregroundStyle(.black)
                    .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .surfaceCard(padding: 24)
    }

    private func summaryChip(label: String, count: Int, color: Color) -> some View {
        VStack(spacing: 4) {
            Text("\(count)")
                .font(.title2.bold().monospacedDigit())
                .foregroundStyle(color)
            Text(label)
                .font(.caption2)
                .foregroundStyle(AppTheme.secondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(AppTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var emptySessionCard: some View {
        VStack(spacing: 12) {
            Spacer()
            Text("Tudo pronto para treinar")
                .font(.headline)
                .foregroundStyle(AppTheme.primaryText)
            Button("Começar sessão") {
                startNewSession()
            }
            .buttonStyle(.borderedProminent)
            Spacer()
        }
    }

    private func startNewSession() {
        session = store.buildDailySession(size: AppConfig.dailySessionSize)
        currentIndex = 0
        isRevealed = false
        sessionComplete = false
        counts = [.travando: 0, .saindo: 0, .automatica: 0]
    }

    private func record(_ mastery: MasteryLevel, for phrase: PhraseItem) {
        store.recordReview(phraseID: phrase.id, mastery: mastery)
        counts[mastery, default: 0] += 1

        withAnimation(.spring(duration: 0.25)) {
            isRevealed = false
            if currentIndex + 1 < session.count {
                currentIndex += 1
            } else {
                sessionComplete = true
            }
        }
    }
}
