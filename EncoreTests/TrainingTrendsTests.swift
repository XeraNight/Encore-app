import Testing
import Foundation
import SwiftData
@testable import Encore

/// Vývoj: done and cancelled trainings per month of the season, the last weeks as a calendar, the weekly streak and
/// the dances worked on.
@MainActor
struct TrainingTrendsTests {
    private let cal = PlannerCalendar.calendar

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0) throws -> Date {
        try #require(cal.date(from: DateComponents(year: y, month: m, day: d, hour: h)))
    }

    @Test func countsMonthsAndWeeksSinceTheTrainingWasAdded() throws {
        let schema = Schema([TrainingCadence.self, TrainingLogEntry.self, PlannedSession.self, LessonPriority.self])
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
        let context = container.mainContext

        // Tuesdays 6:00–7:00 from 1 Sep 2026; 8 Sep cancelled; a samotréning on Wed 14 Oct.
        let weekly = TrainingCadence(weekday: 2, title: "Vedený", startMinutes: 6 * 60, durationMinutes: 60)
        weekly.createdAt = try date(2026, 9, 1)
        context.insert(weekly)
        let cancelled = TrainingLogEntry(day: try date(2026, 9, 8), cadenceId: weekly.id, title: "Vedený")
        cancelled.status = .skipped
        context.insert(cancelled)
        let solo = PlannedSession(start: try date(2026, 10, 14, 7), durationMinutes: 60, kind: .solo)
        context.insert(solo)

        let trends = TrainingTrends(cadences: [weekly], sessions: [solo], logs: [cancelled], priorities: [],
                                    now: try date(2026, 10, 16, 12))

        #expect(!trends.isEmpty)
        #expect(trends.months.map(\.done) == [4, 3])
        #expect(trends.months.map(\.cancelled) == [1, 0])
        // The calendar has the last four weeks, this one at the end; each had its Tuesday training.
        #expect(trends.weeks.count == TrainingTrends.weekCount)
        #expect(trends.weeks.allSatisfy { $0.days[1] == .trained })
        let lastWeek = try #require(trends.weeks.last)
        #expect(lastWeek.days == [.free, .trained, .trained, .free, .free, .ahead, .ahead])
        // The cancelled week of 7 September ends the row: five weeks since.
        #expect(trends.weekStreak == 5)

        // A cancelled training is a cross on its day, while the calendar still reaches it.
        let early = TrainingTrends(cadences: [weekly], sessions: [solo], logs: [cancelled], priorities: [],
                                   now: try date(2026, 9, 10, 12))
        let cancelledWeek = try date(2026, 9, 7)
        #expect(early.weeks.first { $0.start == cancelledWeek }?.days[1] == .cancelled)

        // On Monday morning, before this week's first training, the row still stands.
        let monday = TrainingTrends(cadences: [weekly], sessions: [solo], logs: [cancelled], priorities: [],
                                    now: try date(2026, 10, 19, 12))
        #expect(monday.weekStreak == 5)
        // A whole week without a training ends it.
        weekly.createdAt = try date(2027, 1, 1)
        let later = TrainingTrends(cadences: [weekly], sessions: [solo], logs: [cancelled], priorities: [],
                                   now: try date(2026, 10, 27, 12))
        #expect(later.weekStreak == 0)
    }

    /// Feelings count for this season only, and each one names the dance it came with most often.
    @Test func countsThisSeasonsFeelingsAndTheirDances() throws {
        let schema = Schema([TrainingCadence.self, TrainingLogEntry.self, PlannedSession.self, LessonPriority.self])
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
        let context = container.mainContext

        let first = TrainingLogEntry(day: try date(2026, 10, 6), cadenceId: nil, title: "Latina")
        first.moments = [TrainingMoment(feelingRaw: TrainingFeeling.great.rawValue, danceName: "Rumba", note: ""),
                         TrainingMoment(feelingRaw: TrainingFeeling.tired.rawValue, danceName: "Jive", note: "")]
        let second = TrainingLogEntry(day: try date(2026, 10, 13), cadenceId: nil, title: "Latina")
        second.moments = [TrainingMoment(feelingRaw: TrainingFeeling.tired.rawValue, danceName: "Jive", note: ""),
                          TrainingMoment(feelingRaw: TrainingFeeling.great.rawValue, danceName: nil, note: "")]
        // A reflection of the last season does not count.
        let old = TrainingLogEntry(day: try date(2026, 6, 2), cadenceId: nil, title: "Latina")
        old.moments = [TrainingMoment(feelingRaw: TrainingFeeling.great.rawValue, danceName: "Waltz", note: "")]
        for entry in [first, second, old] { context.insert(entry) }

        let now = try date(2026, 10, 16, 12)
        let trends = TrainingTrends(cadences: [], sessions: [], logs: [first, second, old], priorities: [], now: now)

        #expect(trends.feelings[.great] == 2)
        #expect(trends.feelings[.tired] == 2)
        #expect(trends.feelings[.breakthrough] == nil)
        #expect(trends.feelingDances[.great] == TrainingTrends.DanceCount(dance: "Rumba", count: 1))
        #expect(trends.feelingDances[.tired] == TrainingTrends.DanceCount(dance: "Jive", count: 2))
        #expect(trends.feelingDances[.breakthrough] == nil)

        // Nothing at all: Vývoj has nothing to show yet.
        #expect(TrainingTrends(cadences: [], sessions: [], logs: [], priorities: [], now: now).isEmpty)
    }
}
