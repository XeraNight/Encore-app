import Charts
import SwiftData
import SwiftUI

// MARK: - Vývoj tréningov (Kalendár)
/// The weeks and months behind "Tento týždeň": how many weeks in a row had a training, hours trained in the last
/// 12 weeks (samotréning apart), each month of the season with trainings done and cancelled, the dances worked on
/// most, how trainings felt and how many Top 3 items were ticked off. A training counts once it ended and was not
/// cancelled, like in "Tento týždeň"; a weekly training counts from the day it was added.
struct TrainingTrends: Equatable {
    /// What a day of the calendar shows; `ahead` is a day still to come.
    enum Day: Equatable { case trained, cancelled, free, ahead }

    struct Week: Identifiable, Equatable {
        let start: Date
        let soloMinutes: Int
        let otherMinutes: Int
        /// Monday to Sunday.
        let days: [Day]
        var id: Date { start }
        var totalMinutes: Int { soloMinutes + otherMinutes }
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

    static let weekCount = 12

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

    var isEmpty: Bool { weeks.allSatisfy { $0.totalMinutes == 0 } && months.allSatisfy { $0.done + $0.cancelled == 0 } }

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

        var weekSolo: [Date: Int] = [:], weekOther: [Date: Int] = [:]
        var monthDone: [Date: Int] = [:], monthCancelled: [Date: Int] = [:]
        var marks: [Date: Day] = [:]
        var day = from
        while day <= today {
            let monday = cal.date(byAdding: .day, value: 1 - PlannerCalendar.isoWeekday(of: day), to: day) ?? day
            let month = cal.date(from: cal.dateComponents([.year, .month], from: day)) ?? day
            let (done, cancelled) = ended(on: day)
            for occurrence in done {
                let minutes = Int(occurrence.end.timeIntervalSince(occurrence.start) / 60)
                if occurrence.isSolo { weekSolo[monday, default: 0] += minutes } else { weekOther[monday, default: 0] += minutes }
            }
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
            return Week(start: start, soloMinutes: weekSolo[start] ?? 0, otherMinutes: weekOther[start] ?? 0, days: days)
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

        dances = Dictionary(grouping: seasonLogs.compactMap(\.danceName), by: { $0 })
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
    /// The two series of the hours chart; the same words name them in the legend.
    private static let trainingsSeries: String = String(localized: "Tréningy")
    private static let soloSeries: String = String(localized: "Samotréning")

    let trends: TrainingTrends

    private func hoursBar(week: Date, minutes: Int, series: String) -> some ChartContent {
        BarMark(x: .value("Týždeň", week, unit: .weekOfYear), y: .value("Hodiny", Double(minutes) / 60))
            .foregroundStyle(by: .value("Druh", series))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            if trends.isEmpty {
                Text("Keď budeš mať za sebou pár tréningov, uvidíš tu hodiny po týždňoch, mesiace sezóny a tance, ktoré riešiš najviac.")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.7))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .homeCard(cornerRadius: 20)
            } else {
                monthsSection
                weeksSection
                if !trends.dances.isEmpty || !trends.feelings.isEmpty || trends.prioritiesDone > 0 {
                    seasonSection
                }
            }
            Text("Tréning sa ráta, keď skončil a nie je zrušený. Týždenný tréning od dňa jeho pridania.")
                .font(.caption)
                .foregroundColor(.white.opacity(0.45))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Weeks
    private var weeksSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HomeSectionHeader(title: String(localized: "HODINY ZA \(TrainingTrends.weekCount) TÝŽDŇOV"), systemImage: "chart.bar.fill")
            VStack(alignment: .leading, spacing: 10) {
                Chart {
                    ForEach(trends.weeks) { week in
                        hoursBar(week: week.start, minutes: week.otherMinutes, series: Self.trainingsSeries)
                        hoursBar(week: week.start, minutes: week.soloMinutes, series: Self.soloSeries)
                    }
                }
                .chartForegroundStyleScale(domain: [Self.trainingsSeries, Self.soloSeries], range: [Color.white.opacity(0.75), Color.gold400])
                .chartLegend(position: .bottom, alignment: .leading)
                .chartYAxis {
                    AxisMarks(position: .trailing) { value in
                        AxisGridLine().foregroundStyle(ChartAxisText.grid)
                        // "0,5 h" instead of a second "0 h" when the weeks are short.
                        AxisValueLabel {
                            ChartAxisText("\((value.as(Double.self) ?? 0).formatted(.number.precision(.fractionLength(0...1)))) h")
                        }
                    }
                }
                .chartXAxis {
                    // Every third week, its date centred under its bar. The newest bar stands at the card's edge, where
                    // a date had no room and was cut to "1…".
                    AxisMarks(values: trends.weeks.enumerated().filter { $0.offset % 3 == 1 }
                        .map { $0.element.start.addingTimeInterval(3 * 24 * 3600) }) { value in
                        AxisValueLabel(anchor: .top) {
                            if let date = value.as(Date.self),
                               let week = trends.weeks.last(where: { $0.start <= date }) {
                                ChartAxisText(week.start.formatted(.dateTime.day().month(.defaultDigits)))
                            }
                        }
                    }
                }
                .frame(height: 190)
            }
            .padding(14)
            .homeCard(cornerRadius: 20)
        }
    }

    // MARK: Months
    private var monthsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HomeSectionHeader(title: String(localized: "MESIACE SEZÓNY"), systemImage: "calendar")
            VStack(spacing: 0) {
                ForEach(trends.months.reversed()) { month in
                    HStack(spacing: 12) {
                        Text(month.start.formatted(.dateTime.month(.wide)).capitalized)
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .frame(width: 96, alignment: .leading)
                        VStack(alignment: .leading, spacing: 4) {
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Color.white.opacity(0.08))
                                    Capsule()
                                        .fill(LinearGradient(colors: [Color.gold400, Color.gold500], startPoint: .leading, endPoint: .trailing))
                                        .frame(width: geo.size.width * (month.attendance ?? 0))
                                }
                            }
                            .frame(height: 6)
                            Text(monthDetail(month))
                                .font(.caption2)
                                .foregroundColor(Color.textSecondary)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .accessibilityElement(children: .combine)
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

    // MARK: Season
    private var seasonSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HomeSectionHeader(title: String(localized: "TÁTO SEZÓNA"), systemImage: "sparkles")
            VStack(alignment: .leading, spacing: 14) {
                if trends.prioritiesDone > 0 {
                    Label("Zvládnuté priority z Top 3: \(trends.prioritiesDone)", systemImage: "checkmark.seal.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(Color.syncEmerald)
                }
                if !trends.dances.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Najviac riešené tance")
                            .font(.caption.weight(.bold))
                            .foregroundColor(Color.textSecondary)
                        ForEach(trends.dances.prefix(5)) { dance in
                            HStack {
                                Text(DanceNames.display(dance.dance))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundColor(.white)
                                Spacer()
                                Text("\(dance.count)×")
                                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                                    .monospacedDigit()
                                    .foregroundColor(Color.gold300)
                            }
                        }
                    }
                }
                if !trends.feelings.isEmpty {
                    HStack(spacing: 10) {
                        ForEach(TrainingFeeling.allCases) { feeling in
                            VStack(spacing: 2) {
                                Image(systemName: feeling.symbol).font(.title2).foregroundStyle(Color.gold400)
                                Text("\(trends.feelings[feeling] ?? 0)")
                                    .font(.system(.subheadline, design: .rounded).weight(.heavy))
                                    .foregroundColor(.white)
                                Text(feeling.title)
                                    .font(.caption2)
                                    .foregroundColor(Color.textSecondary)
                                    .multilineTextAlignment(.center)
                                if let top = trends.feelingDances[feeling] {
                                    Text("najčastejšie \(DanceNames.display(top.dance)) \(top.count)×")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundColor(Color.gold300)
                                        .multilineTextAlignment(.center)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .homeCard(cornerRadius: 20)
        }
    }
}
