import SwiftData
import SwiftUI

// MARK: - Na čom popracovať
/// The dance with the fewest crosses and how often it was trained lately.
struct WorkOn: Equatable {
    let dance: String
    let crossesOfTen: Int
    let trainedLately: Int

    /// `results` of one couple in one discipline: this season's, or the last one's while this season has no crosses.
    /// nil when neither has any, or when every dance has about as many.
    init?(results: [CompetitionResult], logs: [TrainingLogEntry], today: Date = Date()) {
        let year = SeasonStats.seasonStartYear(of: today)
        let rated = [year, year - 1].lazy
            .compactMap { SeasonStats(results: results, seasonStartYear: $0).disciplines.first { !$0.dances.isEmpty } }
            .first
        guard let weakest = rated?.weakest else { return nil }
        let monthAgo = PlannerCalendar.calendar.date(byAdding: .month, value: -1, to: today) ?? today
        dance = weakest.dance
        crossesOfTen = Int((weakest.rate * 10).rounded())
        trainedLately = logs.filter { $0.day > monthAgo && $0.day <= today && $0.dancesNamed.contains(weakest.dance) }.count
    }
}

/// The weakest dance in big letters, and a button that makes it the goal of a training.
struct WorkOnCard: View {
    let results: [CompetitionResult]

    @Query private var logs: [TrainingLogEntry]
    @Query(sort: \PlannedSession.start) private var sessions: [PlannedSession]
    @State private var planning: Plan?

    /// The training the goal goes to: the next planned one without a goal, or a new one.
    private struct Plan: Identifiable {
        let id = UUID()
        let session: PlannedSession?
        let category: String
        let goal: String
    }

    var body: some View {
        if let work = WorkOn(results: results, logs: logs) {
            VStack(alignment: .leading, spacing: 10) {
                HomeSectionHeader(title: String(localized: "NA ČOM POPRACOVAŤ?"), systemImage: "target")
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(DanceNames.display(work.dance))
                            .font(.system(.largeTitle, design: .rounded).weight(.heavy))
                            .foregroundColor(.white)
                        Text("Najmenej krížikov: \(work.crossesOfTen) z 10")
                        Text("Na tréningu za posledný mesiac: \(work.trainedLately)×")
                    }
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.8))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityElement(children: .combine)
                    Button { planning = plan(for: work) } label: {
                        Label("Dať ako cieľ tréningu", systemImage: "target")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.encorePrimary)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .homeCard(cornerRadius: 20)
            }
            .sheet(item: $planning) { SessionEditorSheet(session: $0.session, initialCategory: $0.category, initialGoal: $0.goal) }
        }
    }

    private func plan(for work: WorkOn) -> Plan {
        let isLatin = DanceRadar.Discipline.latin.dances.contains(work.dance)
        let cancelled = Set(logs.filter { $0.status == .skipped }.compactMap(\.sessionId))
        // A planned Štandard training is no place for a Jive goal; "Obe" and "Voľný" are.
        let next = sessions.first {
            $0.start > Date() && $0.goal.isEmpty && $0.danceCategory != (isLatin ? "Standard" : "Latin") && !cancelled.contains($0.id)
        }
        return Plan(session: next, category: isLatin ? "Latin" : "Standard",
                    goal: String(localized: "Popracovať na tanci \(DanceNames.display(work.dance))"))
    }
}
