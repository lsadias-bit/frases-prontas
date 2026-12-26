import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: SharedStore
    @EnvironmentObject private var speech: SpeechService

    @State private var showResetConfirm: Bool = false
    @State private var showTranslationSheet: Bool = false
    @State private var packStatus: TranslationPackStatus = .unknown
    @State private var reminderPermissionDenied: Bool = false

    private var reminderTimeBinding: Binding<Date> {
        Binding(
            get: {
                var components = DateComponents()
                components.hour = store.settings.reminderHour
                components.minute = store.settings.reminderMinute
                return Calendar.current.date(from: components) ?? Date()
            },
            set: { newDate in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                let h = parts.hour ?? AppConfig.defaultReminderHour
                let m = parts.minute ?? AppConfig.defaultReminderMinute
                store.updateSettings {
                    $0.reminderHour = h
                    $0.reminderMinute = m
                }
                if store.settings.reminderEnabled {
                    NotificationService.shared.scheduleDailyReminder(hour: h, minute: m)
                }
            }
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Voz em inglês (en-US)") {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Velocidade normal")
                            Spacer()
                            Text(String(format: "%.2f", store.settings.speechRate))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(AppTheme.secondaryText)
                        }
                        Slider(
                            value: Binding(
                                get: { Double(store.settings.speechRate) },
                                set: { val in
                                    store.updateSettings { $0.speechRate = Float(val) }
                                }
                            ),
                            in: 0.35...0.60,
                            step: 0.01
                        )
                        .tint(AppTheme.accent)
                    }

                    Button {
                        speech.speak("I'm almost home. I need a shower and some water.", slow: false)
                    } label: {
                        Label("Testar velocidade normal", systemImage: "speaker.wave.2.fill")
                    }

                    Button {
                        speech.speak("Can you say that again, slowly?", slow: true)
                    } label: {
                        Label("Testar velocidade devagar", systemImage: "tortoise.fill")
                    }
                }

                Section("Tradução no teclado") {
                    Button {
                        showTranslationSheet = true
                    } label: {
                        HStack {
                            Label("Pacote offline da Apple", systemImage: "arrow.down.circle")
                            Spacer()
                            Text(packStatus == .installed ? "Instalado" : "Verificar")
                                .font(.caption)
                                .foregroundStyle(packStatus == .installed ? AppTheme.accent : AppTheme.secondaryText)
                        }
                    }

                    Toggle(
                        isOn: Binding(
                            get: { store.settings.allowOnlineFallback },
                            set: { enabled in
                                store.updateSettings { $0.allowOnlineFallback = enabled }
                            }
                        )
                    ) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Fallback online gratuito (MyMemory)")
                            Text("Desligado por padrão para manter 100% offline. Se ligado, frases sem tradução local usam a API pública MyMemory (sem chave).")
                                .font(.caption2)
                                .foregroundStyle(AppTheme.secondaryText)
                        }
                    }
                    .tint(AppTheme.accent)
                }

                Section("Lembrete diário local") {
                    Toggle("Ativar lembrete diário", isOn: Binding(
                        get: { store.settings.reminderEnabled },
                        set: { enabled in
                            handleReminderToggle(enabled)
                        }
                    ))
                    .tint(AppTheme.accent)

                    if store.settings.reminderEnabled {
                        DatePicker(
                            "Horário",
                            selection: reminderTimeBinding,
                            displayedComponents: .hourAndMinute
                        )
                    }

                    if reminderPermissionDenied {
                        Text("Permissão de notificações negada no iOS. Ative em Ajustes > Notificações > Frases Prontas.")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.warning)
                    }
                }

                Section("Dados e progresso") {
                    HStack {
                        Text("Compartilhamento com teclado")
                        Spacer()
                        Text(store.isAppGroupAvailable ? "App Group ativo" : "Modo local")
                            .font(.caption)
                            .foregroundStyle(store.isAppGroupAvailable ? AppTheme.accent : AppTheme.warning)
                    }

                    Button(role: .destructive) {
                        showResetConfirm = true
                    } label: {
                        Label("Zerar progresso de treino", systemImage: "arrow.counterclockwise")
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.background)
            .navigationTitle("Ajustes")
            .task {
                packStatus = await TranslationService.shared.checkApplePackStatus()
            }
            .sheet(isPresented: $showTranslationSheet) {
                TranslationDownloadView(packStatus: $packStatus)
            }
            .confirmationDialog(
                "Zerar todo o progresso de treino?",
                isPresented: $showResetConfirm,
                titleVisibility: .visible
            ) {
                Button("Zerar progresso (manter frases salvas)", role: .destructive) {
                    store.resetProgressOnly()
                }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("Isso limpa níveis de domínio, revisões e minutos treinados. Suas frases salvas continuam intactas.")
            }
        }
    }

    private func handleReminderToggle(_ enabled: Bool) {
        if enabled {
            Task {
                let ok = await NotificationService.shared.requestPermissionAndSchedule(
                    hour: store.settings.reminderHour,
                    minute: store.settings.reminderMinute
                )
                await MainActor.run {
                    reminderPermissionDenied = !ok
                    store.updateSettings { $0.reminderEnabled = ok }
                }
            }
        } else {
            reminderPermissionDenied = false
            NotificationService.shared.cancelDailyReminder()
            store.updateSettings { $0.reminderEnabled = false }
        }
    }
}
