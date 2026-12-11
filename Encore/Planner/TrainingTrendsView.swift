import SwiftData
import SwiftUI

// MARK: - Vývoj tréningov (Kalendár)
/// The weeks and months behind "Tento týždeň": how many weeks in a row had a training, the last weeks as a small
/// calendar, each month of the season with trainings done and cancelled, the dances worked on most, how trainings
/// felt and how many Top 3 items were ticked off. A training counts once it ended and was not cancelled, like in
/// "Tento týždeň"; a weekly training counts from the day it was added.
struct TrainingTrends: Equatable {
    /// What a day of the calendar shows; `ahead` is a day still to come.
    enum Day: Equatable { case trained, cancelled, free, ahead }

    struct Week: Identifiable, Equatable {
        let start: Date
        /// Monday to Sunday.
        let days: [Day]
        var id: Date { start }
    }

    struct Month: Identifiable, Equatable {
        let start: Date
        let done: Int
        let cancelled: Int
        let reflections: Int
        var id: Date { start }
        var attendance: Double? { done + cancelled > 0 ? Double(done) / Double(done + cancelled) : nil }
    }

    struct DanceCount: Identifiable, Equatable {
        let dance: String
        let count: Int
        var id: String { dance }
    }

    /// The weeks of the small calendar, this one last: about a month. The row of weeks above it counts every week.
    static let weekCount = 4

    let weeks: [Week]
    /// Weeks in a row with a training, up to this one.
    let weekStreak: Int
    let months: [Month]
    let dances: [DanceCount]
    let feelings: [TrainingFeeling: Int]
    /// The dance named most often with each feeling ("Únava: Jive 3×").
    let feelingDances: [TrainingFeeling: DanceCount]
    let prioritiesDone: Int
    let seasonStart: Date

    var isEmpty: Bool {
        weeks.allSatisfy { $0.days.allSatisfy { $0 == .free || $0 == .ahead } }
            && months.allSatisfy { $0.done + $0.cancelled == 0 }
    }

    init(cadences: [TrainingCadence], sessions: [PlannedSession], logs: [TrainingLogEntry],
         priorities: [LessonPriority], now: Date = Date()) {
        let cal = PlannerCalendar.calendar
        let today = cal.startOfDay(for: now)
        let thisMonday = cal.date(byAdding: .day, value: 1 - PlannerCalendar.isoWeekday(of: today), to: today) ?? today
        let firstMonday = cal.date(byAdding: .weekOfYear, value: -(Self.weekCount - 1), to: thisMonday) ?? thisMonday
        let seasonStart = PlannerCalendar.seasonStart(of: now)
        self.seasonStart = seasonStart
        let from = min(firstMonday, seasonStart)

        /// The day's trainings that are over: the ones done, and how many were cancelled.
        func ended(on day: Date) -> (done: [TrainingOccurrence], cancelled: Int) {
            let over = TrainingOccurrence.on(day, cadences: cadences, sessions: sessions, logs: logs, wholePast: true)
                .filter { $0.hasTime && $0.end <= now }
            let done = over.filter { $0.entry(in: logs)?.status != .skipped }
            return (done, over.count - done.count)
        }

        var monthDone: [Date: Int] = [:], monthCancelled: [Date: Int] = [:]
        var marks: [Date: Day] = [:]
        var day = from
        while day <= today {
            let month = cal.date(from: cal.dateComponents([.year, .month], from: day)) ?? day
            let (done, cancelled) = ended(on: day)
            if day >= seasonStart {
                monthDone[month, default: 0] += done.count
                monthCancelled[month, default: 0] += cancelled
            }
            marks[day] = !done.isEmpty ? .trained : cancelled > 0 ? .cancelled : .free
            guard let next = cal.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }

        weeks = (0..<Self.weekCount).compactMap { offset in
            guard let start = cal.date(byAdding: .weekOfYear, value: offset, to: firstMonday) else { return nil }
            let days: [Day] = (0..<7).map { weekday in
                guard let date = cal.date(byAdding: .day, value: weekday, to: start), date <= today else { return .ahead }
                return marks[date] ?? .free
            }
            return Week(start: start, days: days)
        }

        func hasTraining(weekOf monday: Date) -> Bool {
            (0..<7).contains { weekday in
                guard let date = cal.date(byAdding: .day, value: weekday, to: monday), date <= today else { return false }
                return !ended(on: date).done.isEmpty
            }
        }
        // This week joins the row once it has a training, and does not end it before that. Ten years is far enough.
        var streak = hasTraining(weekOf: thisMonday) ? 1 : 0
        var monday = thisMonday
        while streak < 520, let earlier = cal.date(byAdding: .weekOfYear, value: -1, to: monday), hasTraining(weekOf: earlier) {
            streak += 1
            monday = earlier
        }
        weekStreak = streak

        let seasonLogs = logs.filter { $0.day >= seasonStart && $0.day <= now }
        var monthReflections: [Date: Int] = [:]
        for entry in seasonLogs where !entry.reflectionNote.isEmpty {
            let month = cal.date(from: cal.dateComponents([.year, .month], from: entry.day)) ?? entry.day
            monthReflections[month, default: 0] += 1
        }
        var monthStarts: [Date] = []
        var month = seasonStart
        while month <= today {
            monthStarts.append(month)
            guard let next = cal.date(byAdding: .month, value: 1, to: month) else { break }
            month = next
        }
        months = monthStarts.map {
            Month(start: $0, done: monthDone[$0] ?? 0, cancelled: monthCancelled[$0] ?? 0, reflections: monthReflections[$0] ?? 0)
        }

        // Counted like the radar: a training counts once for every dance its reflection names.
        dances = Dictionary(grouping: seasonLogs.flatMap { Array($0.dancesNamed) }, by: { $0 })
            .map { DanceCount(dance: $0.key, count: $0.value.count) }
            .sorted { ($0.count, -DanceNames.rank($0.dance)) > ($1.count, -DanceNames.rank($1.dance)) }
        let moments = seasonLogs.flatMap(\.moments)
        feelings = Dictionary(grouping: moments.compactMap(\.feeling), by: { $0 }).mapValues(\.count)
        feelingDances = Dictionary(grouping: moments.filter { $0.danceName != nil }, by: { $0.feeling })
            .reduce(into: [:]) { result, group in
                guard let feeling = group.key else { return }
                let counts = Dictionary(grouping: group.value.compactMap(\.danceName), by: { $0 }).mapValues(\.count)
                if let top = counts.max(by: { ($0.value, -DanceNames.rank($0.key)) < ($1.value, -DanceNames.rank($1.key)) }) {
                    result[feeling] = DanceCount(dance: top.key, count: top.value)
                }
            }
        prioritiesDone = priorities.filter { ($0.doneAt ?? .distantPast) >= seasonStart }.count
    }
}

// MARK: - Screen
struct TrainingTrendsView: View {
    let cadences: [TrainingCadence]
    let sessions: [PlannedSession]
    let logs: [TrainingLogEntry]

    @Environment(\.dismiss) private var dismiss
    @Query private var priorities: [LessonPriority]
    @State private var trends: TrainingTrends?

    var body: some View {
        NavigationStack {
            ZStack {
                EllegancePageBackground()
                ScrollView {
                    if let trends {
                        VStack(alignment: .leading, spacing: 22) {
                            if !trends.isEmpty { TrainingStreakCard(trends: trends) }
                            DanceRadarSection(logs: logs)
                            TrainingTrendsContent(trends: trends)
                        }
                            .padding(.horizontal, 20)
                            .padding(.top, 8)
                            .padding(.bottom, 40)
                            .transition(.opacity)
                    } else {
                        ProgressView().tint(Color.gold400).padding(.top, 80)
                    }
                }
                .softTopEdge()
            }
            .navigationTitle("Vývoj")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Zavrieť") { dismiss() } }
            }
        }
        .preferredColorScheme(.dark)
        .task {
            // A season of days is counted once when the screen opens, not on every redraw.
            let counted = TrainingTrends(cadences: cadences, sessions: sessions, logs: logs, priorities: priorities)
            withAnimation(.easeOut(duration: 0.25)) { trends = counted }
        }
    }
}

struct TrainingTrendsContent: View {
    let trends: TrainingTrends

    /// The feelings noted this season, in their usual order.
    private var feelings: [TrainingFeeling] {
        TrainingFeeling.allCases.filter { (trends.feelings[$0] ?? 0) > 0 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            if trends.isEmpty {
                Text("Keď budeš mať za sebou pár tréningov, uvidíš tu, ako chodíš na tréningy, mesiace sezóny a tance, ktoré riešiš najviac.")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.7))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .homeCard(cornerRadius: 20)
            } else {
                monthsSection
                if !trends.dances.isEmpty { dancesSection }
                if !feelings.isEmpty { feelingsSection }
                if trends.prioritiesDone > 0 { prioritiesSection }
            }
            Text("Tréning sa ráta, keď skončil a nie je zrušený. Týždenný tréning od dňa jeho pridania.")
                .font(.caption)
                .foregroundColor(.white.opacity(0.45))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Months
    private var monthsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HomeSectionHeader(title: String(localized: "MESIACE SEZÓNY"), systemImage: "calendar")
            VStack(spacing: 0) {
                ForEach(trends.months.reversed()) { month in
                    BarRow(title: month.start.formatted(.dateTime.month(.wide)).capitalized,
                           fraction: month.attendance ?? 0, detail: monthDetail(month))
                    if month.id != trends.months.first?.id { HomeRowDivider() }
                }
            }
            .homeCard(cornerRadius: 20)
        }
    }

    private func monthDetail(_ month: TrainingTrends.Month) -> String {
        var parts = [String(localized: "\(month.done) tréningov")]
        if month.cancelled > 0 { parts.append(String(localized: "\(month.cancelled) zrušené")) }
        if month.reflections > 0 {
            parts.append(String(localized: "\(month.reflections) reflexií"))
        }
        return parts.joined(separator: " · ")
    }

    // MARK: This season
    /// The five dances named most often, each with a bar against the busiest one: the same counts as the radar.
    private var dancesSection: some View {
        let top = Array(trends.dances.prefix(5))
        let most = Double(max(top.first?.count ?? 1, 1))
        return seasonCard(title: String(localized: "NAJVIAC RIEŠENÉ TANCE"), icon: "figure.dance") {
            ForEach(top) { dance in
                BarRow(title: DanceNames.display(dance.dance), fraction: Double(dance.count) / most,
                       detail: String(localized: "\(dance.count)× na tréningu"))
                if dance.id != top.last?.id { HomeRowDivider() }
            }
        }
    }

    /// Each feeling noted this season with how often, and the dance it came with most.
    private var feelingsSection: some View {
        seasonCard(title: String(localized: "AKO SA TI TRÉNOVALO?"), icon: "face.smiling") {
            ForEach(feelings) { feeling in
                HomeRow(icon: feeling.symbol, title: feeling.title, subtitle: feelingDance(feeling),
                        detail: "\(trends.feelings[feeling] ?? 0)×", showsChevron: false)
                if feeling != feelings.last { HomeRowDivider() }
            }
        }
    }

    private func feelingDance(_ feeling: TrainingFeeling) -> String? {
        trends.feelingDances[feeling].map { String(localized: "najčastejšie \(DanceNames.display($0.dance)) \($0.count)×") }
    }

    private var prioritiesSection: some View {
        seasonCard(title: String(localized: "TOP 3 OD TRÉNERA"), icon: "list.number") {
            HomeRow(icon: "checkmark.seal.fill", title: String(localized: "Zvládnuté priority"),
                    detail: "\(trends.prioritiesDone)", showsChevron: false)
        }
    }

    /// A card of what this season brought: the gold title with its icon, "Táto sezóna" on the right, rows in glass.
    private func seasonCard<Rows: View>(title: String, icon: String, @ViewBuilder rows: () -> Rows) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HomeSectionHeader(title: title, systemImage: icon) {
                Text("Táto sezóna")
                    .font(.caption)
                    .foregroundColor(Color.textSecondary)
            }
            VStack(spacing: 0) { rows() }
                .homeCard(cornerRadius: 20)
        }
    }
}

/// A name, a gold bar and a line of words under it: one row of the months and of the dances.
private struct BarRow: View {
    let title: String
    /// 0…1.
    let fraction: Double
    let detail: String

    var body: some View {
        HStack(spacing: 12) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(width: 96, alignment: .leading)
            VStack(alignment: .leading, spacing: 4) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.08))
                        Capsule()
                            .fill(LinearGradient(colors: [Color.gold400, Color.gold500], startPoint: .leading, endPoint: .trailing))
                            .frame(width: geo.size.width * fraction)
                    }
                }
                .frame(height: 6)
                Text(detail)
                    .font(.caption2)
                    .foregroundColor(Color.textSecondary)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }
}
