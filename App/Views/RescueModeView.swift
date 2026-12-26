import SwiftUI

/// Acesso rápido e em tela cheia às frases de resgate para quando bater o branco.
struct RescueModeView: View {
    @EnvironmentObject private var store: SharedStore
    @EnvironmentObject private var speech: SpeechService
    @Environment(\.dismiss) private var dismiss

    private var rescuePhrases: [PhraseItem] {
        store.allPhrases().filter { $0.situation == .resgate }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Respire fundo e toque em qualquer frase para ouvir e destravar na hora.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                        .padding(.horizontal, 4)

                    ForEach(rescuePhrases) { phrase in
                        VStack(alignment: .leading, spacing: 12) {
                            Text(phrase.english)
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                                .foregroundStyle(AppTheme.primaryText)
                                .fixedSize(horizontal: false, vertical: true)

                            Text(phrase.portuguese)
                                .font(.body)
                                .foregroundStyle(AppTheme.secondaryText)

                            HStack(spacing: 10) {
                                Button {
                                    speech.speak(phrase.english, slow: false)
                                } label: {
                                    Label("Ouvir", systemImage: "speaker.wave.2.fill")
                                        .font(.subheadline.weight(.bold))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .foregroundStyle(.black)
                                        .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                }
                                .buttonStyle(.plain)

                                Button {
                                    speech.speak(phrase.english, slow: true)
                                } label: {
                                    Label("Devagar", systemImage: "tortoise.fill")
                                        .font(.subheadline.weight(.semibold))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .foregroundStyle(AppTheme.primaryText)
                                        .background(AppTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .surfaceCard(padding: 18)
                    }
                }
                .padding(16)
            }
            .background(AppTheme.background)
            .navigationTitle("Modo trava")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fechar") {
                        speech.stop()
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
        }
    }
}
