import SwiftUI
import Charts

struct ProgressDashboardView: View {
    @EnvironmentObject private var store: SharedStore

    private var allPhrases: [PhraseItem] { store.allPhrases() }

    private var masterySlices: [(level: MasteryLevel, count: Int, color: Color)] {
        MasteryLevel.allCases.map { level in
            let count = allPhrases.filter { store.progress(for: $0.id).mastery == level }.count
            return (level: level, count: count, color: AppTheme.masteryColor(level))
        }
    }

    private var situationStats: [(situation: PhraseSituation, mastered: Int, total: Int)] {
        PhraseSituation.allCases.map { situation in
            let items = allPhrases.filter { $0.situation == situation }
            let mastered = items.filter { store.progress(for: $0.id).mastery == .automatica }.count
            return (situation: situation, mastered: mastered, total: items.count)
        }
    }

    private var goalProgress: Double {
        let total = max(AppConfig.goalTargetDate.timeIntervalSince(AppConfig.goalStartDate), 1)
        let elapsed = Date().timeIntervalSince(AppConfig.goalStartDate)
        return min(max(elapsed / total, 0.02), 1.0)
    }

    private var daysRemaining: Int {
        max(0, Calendar.current.dateComponents([.day], from: Date(), to: AppConfig.goalTargetDate).day ?? 0)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    streakAndGoalCard
                    masteryDonutCard
                    minutesLast7DaysCard
                    situationBarsCard
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(AppTheme.background)
            .navigationTitle("Progresso")
        }
    }

    private var streakAndGoalCard: some View {
        let streak = store.currentStreak()
        let automaticCount = allPhrases.filter { store.progress(for: $0.id).mastery == .automatica }.count
        let pct = Double(automaticCount) / Double(max(allPhrases.count, 1))

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Sequência atual")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.secondaryText)
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("\(streak)")
                            .font(.system(size: 38, weight: .bold, design: .rounded))
                            .foregroundStyle(AppTheme.accent)
                        Text(streak == 1 ? "dia" : "dias")
                            .font(.headline)
                            .foregroundStyle(AppTheme.primaryText)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Faltam")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                    Text("\(daysRemaining) dias")
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(AppTheme.primaryText)
                    Text("até 31/12/2027")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Linha do tempo rumo a 31/12/2027")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.primaryText)
                    Spacer()
                    Text("\(Int(goalProgress * 100))%")
                        .font(.caption.bold().monospacedDigit())
                        .foregroundStyle(AppTheme.accent)
                }
                ProgressView(value: goalProgress)
                    .tint(AppTheme.accent)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Frases no automático")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.primaryText)
                    Spacer()
                    Text("\(automaticCount) / \(allPhrases.count)")
                        .font(.caption.bold().monospacedDigit())
                        .foregroundStyle(AppTheme.accent)
                }
                ProgressView(value: pct)
                    .tint(AppTheme.accent)
            }
        }
        .surfaceCard()
    }

    private var masteryDonutCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Domínio das frases")
                .font(.headline)
                .foregroundStyle(AppTheme.primaryText)

            Chart(masterySlices, id: \.level.id) { slice in
                SectorMark(
                    angle: .value("Frases", max(slice.count, 0)),
                    innerRadius: .ratio(0.58),
                    angularInset: 2
                )
                .cornerRadius(6)
                .foregroundStyle(slice.color)
            }
            .frame(height: 190)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(masterySlices, id: \.level.id) { slice in
                    HStack(spacing: 8) {
                        Circle()
                            .fill(slice.color)
                            .frame(width: 10, height: 10)
                        Text(slice.level.label)
                            .font(.caption)
                            .foregroundStyle(AppTheme.secondaryText)
                        Spacer()
                        Text("\(slice.count)")
                            .font(.caption.bold().monospacedDigit())
                            .foregroundStyle(AppTheme.primaryText)
                    }
                    .padding(.vertical, 6)
                    .padding(.horizontal, 10)
                    .background(AppTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            }
        }
        .surfaceCard()
    }

    private var minutesLast7DaysCard: some View {
        let data = store.last7DaysLogs()

        return VStack(alignment: .leading, spacing: 12) {
            Text("Minutos treinados (7 dias)")
                .font(.headline)
                .foregroundStyle(AppTheme.primaryText)

            Chart(data, id: \.date) { item in
                BarMark(
                    x: .value("Dia", item.label),
                    y: .value("Minutos", item.minutes)
                )
                .foregroundStyle(AppTheme.accent)
                .cornerRadius(6)
            }
            .frame(height: 170)
            .chartYAxis {
                AxisMarks(position: .leading)
            }
        }
        .surfaceCard()
    }

    private var situationBarsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Automáticas por situação")
                .font(.headline)
                .foregroundStyle(AppTheme.primaryText)

            Chart(situationStats, id: \.situation.id) { stat in
                let pct = stat.total > 0 ? (Double(stat.mastered) / Double(stat.total)) * 100.0 : 0
                BarMark(
                    x: .value("Porcentagem", pct),
                    y: .value("Situação", stat.situation.shortTitle)
                )
                .foregroundStyle(AppTheme.accent)
                .cornerRadius(5)
                .annotation(position: .trailing) {
                    Text("\(stat.mastered)/\(stat.total)")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
            .chartXScale(domain: 0...100)
            .frame(height: 290)
        }
        .surfaceCard()
    }
}
