import SwiftUI

struct PhrasesView: View {
    enum Scope: String, CaseIterable, Identifiable {
        case saved = "Salvas"
        case collection = "Coleção"
        var id: String { rawValue }
    }

    @EnvironmentObject private var store: SharedStore
    @EnvironmentObject private var speech: SpeechService

    @State private var scope: Scope = .collection
    @State private var selectedSituation: PhraseSituation? = nil
    @State private var searchText: String = ""
    @State private var showAddSheet: Bool = false

    private var filteredPhrases: [PhraseItem] {
        let base: [PhraseItem]
        switch scope {
        case .saved:
            base = store.savedPhrases.sorted(by: { $0.createdAt > $1.createdAt })
        case .collection:
            base = store.allPhrases()
        }

        return base.filter { item in
            let matchesSituation = (selectedSituation == nil) || (item.situation == selectedSituation)
            let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            if q.isEmpty { return matchesSituation }

            let normQ = PhraseMatcher.normalize(q)
            let matchesEN = PhraseMatcher.normalize(item.english).contains(normQ)
            let matchesPT = PhraseMatcher.normalize(item.portuguese).contains(normQ)
            return matchesSituation && (matchesEN || matchesPT)
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Picker("Escopo", selection: $scope) {
                    ForEach(Scope.allCases) { item in
                        let label = item == .saved
                            ? "Salvas (\(store.savedPhrases.count))"
                            : "Coleção (\(store.allPhrases().count))"
                        Text(label).tag(item)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)

                situationFilterBar

                if filteredPhrases.isEmpty {
                    emptyStateView
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(filteredPhrases) { item in
                                phraseCard(item)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 20)
                    }
                }
            }
            .padding(.top, 8)
            .background(AppTheme.background)
            .navigationTitle("Frases")
            .searchable(text: $searchText, prompt: "Buscar em inglês ou português")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(AppTheme.accent)
                    }
                    .accessibilityLabel("Adicionar frase")
                }
            }
            .sheet(isPresented: $showAddSheet) {
                AddPhraseSheet()
            }
        }
    }

    private var situationFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(title: "Todas", symbol: "square.grid.2x2.fill", isSelected: selectedSituation == nil) {
                    withAnimation(.spring(duration: 0.25)) { selectedSituation = nil }
                }
                ForEach(PhraseSituation.allCases) { situation in
                    filterChip(
                        title: situation.shortTitle,
                        symbol: situation.symbolName,
                        isSelected: selectedSituation == situation
                    ) {
                        withAnimation(.spring(duration: 0.25)) {
                            selectedSituation = (selectedSituation == situation) ? nil : situation
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private func filterChip(title: String, symbol: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: symbol)
                    .font(.caption2)
                Text(title)
                    .font(.caption.weight(.semibold))
            }
            .padding(.vertical, 7)
            .padding(.horizontal, 11)
            .foregroundStyle(isSelected ? .black : AppTheme.primaryText)
            .background(isSelected ? AppTheme.accent : AppTheme.surface, in: Capsule())
            .overlay(
                Capsule()
                    .strokeBorder(isSelected ? Color.clear : AppTheme.border, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func phraseCard(_ item: PhraseItem) -> some View {
        let progress = store.progress(for: item.id)

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Label(item.situation.shortTitle, systemImage: item.situation.symbolName)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.accent)
                    .padding(.vertical, 4)
                    .padding(.horizontal, 8)
                    .background(AppTheme.accentSoft, in: Capsule())

                if item.source == .keyboard {
                    Text("Teclado")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(AppTheme.warning)
                        .padding(.vertical, 4)
                        .padding(.horizontal, 8)
                        .background(AppTheme.warning.opacity(0.16), in: Capsule())
                } else if item.source == .custom {
                    Text("Minha frase")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(AppTheme.secondaryText)
                        .padding(.vertical, 4)
                        .padding(.horizontal, 8)
                        .background(AppTheme.surfaceElevated, in: Capsule())
                }

                Spacer()

                Text(progress.mastery.label)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(AppTheme.masteryColor(progress.mastery))
            }

            Text(item.english)
                .font(.title3.weight(.bold))
                .foregroundStyle(AppTheme.primaryText)
                .fixedSize(horizontal: false, vertical: true)

            Text(item.portuguese)
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 10) {
                Button {
                    speech.speak(item.english, slow: false)
                } label: {
                    Label("Ouvir", systemImage: "speaker.wave.2.fill")
                        .font(.caption.weight(.bold))
                        .padding(.vertical, 8)
                        .padding(.horizontal, 12)
                        .foregroundStyle(.black)
                        .background(AppTheme.accent, in: Capsule())
                }
                .buttonStyle(.plain)

                Button {
                    speech.speak(item.english, slow: true)
                } label: {
                    Label("Devagar", systemImage: "tortoise.fill")
                        .font(.caption.weight(.semibold))
                        .padding(.vertical, 8)
                        .padding(.horizontal, 12)
                        .foregroundStyle(AppTheme.primaryText)
                        .background(AppTheme.surfaceElevated, in: Capsule())
                }
                .buttonStyle(.plain)

                Spacer()

                if item.isUserSaved {
                    Button(role: .destructive) {
                        withAnimation {
                            store.deleteSavedPhrase(id: item.id)
                        }
                    } label: {
                        Image(systemName: "trash")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.danger)
                            .padding(8)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Apagar frase")
                }
            }
        }
        .surfaceCard(padding: 16)
    }

    private var emptyStateView: some View {
        VStack(spacing: 14) {
            Spacer()
            Image(systemName: scope == .saved ? "bookmark.slash" : "magnifyingglass")
                .font(.system(size: 42))
                .foregroundStyle(AppTheme.secondaryText)
            Text(
                scope == .saved
                    ? "Nenhuma frase salva ainda"
                    : "Nenhuma frase encontrada"
            )
            .font(.headline)
            .foregroundStyle(AppTheme.primaryText)
            Text(
                scope == .saved
                    ? "Salve frases direto pelo botão \"Salvar\" no teclado ou toque no + acima para adicionar uma frase sua."
                    : "Tente limpar a busca ou escolher outra situação."
            )
            .font(.subheadline)
            .foregroundStyle(AppTheme.secondaryText)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 32)
            Spacer()
        }
    }
}
