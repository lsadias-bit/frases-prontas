import SwiftUI

struct AddPhraseSheet: View {
    @EnvironmentObject private var store: SharedStore
    @Environment(\.dismiss) private var dismiss

    @State private var english: String = ""
    @State private var portuguese: String = ""
    @State private var situation: PhraseSituation = .conversa

    private var canSave: Bool {
        !english.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !portuguese.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Frase em inglês americano") {
                    TextField("Ex: I'll call you back in five minutes.", text: $english, axis: .vertical)
                        .lineLimit(2...4)
                        .textInputAutocapitalization(.sentences)
                }

                Section("Tradução em português") {
                    TextField("Ex: Te ligo de volta em cinco minutos.", text: $portuguese, axis: .vertical)
                        .lineLimit(2...4)
                        .textInputAutocapitalization(.sentences)
                }

                Section("Situação") {
                    Picker("Situação", selection: $situation) {
                        ForEach(PhraseSituation.allCases) { item in
                            Label(item.title, systemImage: item.symbolName)
                                .tag(item)
                        }
                    }
                    .pickerStyle(.menu)
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.background)
            .navigationTitle("Nova frase")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") {
                        _ = store.savePhrase(
                            english: english,
                            portuguese: portuguese,
                            situation: situation,
                            source: .custom
                        )
                        dismiss()
                    }
                    .disabled(!canSave)
                    .fontWeight(.bold)
                }
            }
        }
    }
}
