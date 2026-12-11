import Foundation
import Testing
@testable import Encore

@MainActor
struct DanceRadarTests {
    private func day(_ year: Int, _ month: Int, _ day: Int) throws -> Date {
        try #require(PlannerCalendar.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 18)))
    }

    private func log(_ date: Date, dance: String?, moments: [TrainingMoment] = []) -> TrainingLogEntry {
        let entry = TrainingLogEntry(day: date, cadenceId: nil, title: "Tréning")
        entry.danceName = dance
        entry.moments = moments
        return entry
    }

    /// Season 2025/26: Waltz twice, Tango once. Season 2026/27: Waltz, Tango and Quickstep once each.
    private func logs() throws -> [TrainingLogEntry] {
        [
            log(try day(2025, 10, 10), dance: "Waltz"),
            log(try day(2026, 3, 12), dance: "Waltz"),
            log(try day(2026, 5, 14), dance: "Tango"),
            log(try day(2026, 10, 20), dance: "Waltz", moments: [TrainingMoment(feelingRaw: "great", danceName: "Tango", note: "")]),
            log(try day(2026, 10, 22), dance: nil, moments: [TrainingMoment(feelingRaw: "tired", danceName: "Quickstep", note: "")]),
        ]
    }

    /// One round with three judges: Waltz gets `waltz` crosses, Quickstep one.
    private func result(_ date: String, waltz: Int) throws -> CompetitionResult {
        let marks = (0..<3).map { #"{"letter":"\#(["A", "B", "C"][$0])","mark":"\#($0 < waltz ? "X" : ".")"}"# }
        let json = """
        {"id":"\(UUID().uuidString)","sutaz_id":1,"couple_id":7,"event_name":"GP","category_name":"Dospelí D",
         "discipline":"STT","date":"\(date)","couple_count":12,"placement_text":"3.","placement":3,"points_earned":0,
         "rounds":[{"round":"1.kolo","kind":"crosses","dances":[
           {"dance":"WALTZ","marks":[\(marks.joined(separator: ","))],"crosses":\(waltz)},
           {"dance":"QUICKSTEP","marks":[{"letter":"A","mark":"X"},{"letter":"B","mark":"."},{"letter":"C","mark":"."}],"crosses":1}],
           "sum":3,"couplesInRound":12}]}
        """
        return try JSONDecoder().decode(CompetitionResult.self, from: Data(json.utf8))
    }

    @Test func trainingComparesThisSeasonWithTheLastOne() throws {
        let radar = DanceRadar.make(.training, .standard, logs: try logs(), results: [], today: try day(2026, 10, 25))
        #expect(radar.dances == ["Waltz", "Tango", "Viennese Waltz", "Slowfoxtrot", "Quickstep"])
        #expect(radar.before.numbers == [2, 1, 0, 0, 0])
        // The dance of a feeling counts too (Tango on 20. 10., Quickstep on 22. 10.).
        #expect(radar.now.numbers == [1, 1, 0, 0, 1])
        // Each season is drawn against its own busiest dance.
        #expect(radar.before.values == [1, 0.5, 0, 0, 0])
        #expect(radar.now.values == [1, 1, 0, 0, 1])
        #expect(radar.words(for: "Waltz").now == "1× na tréningu")
        #expect(radar.words(for: "Waltz").before == "minulú sezónu 2×")
    }

    @Test func competitionsSayTheCrossesOutOfTen() throws {
        let radar = DanceRadar.make(.competitions, .standard, logs: [], results: [try result("2025-11-08", waltz: 2), try result("2026-10-03", waltz: 3)],
                                    today: try day(2026, 10, 25))
        #expect(radar.before.numbers == [7, nil, nil, nil, 3])
        #expect(radar.now.numbers == [10, nil, nil, nil, 3])
        #expect(radar.best == "Waltz")
        #expect(radar.words(for: "Waltz").now == "10 z 10 krížikov")
        #expect(radar.words(for: "Waltz").before == "minulú sezónu 7 z 10")
        #expect(radar.words(for: "Tango").now == "túto sezónu ešte nič")
        #expect(radar.words(for: "Tango").before == nil)
    }

    @Test func theLastSeasonAnswersWhileThisOneIsEmpty() throws {
        let radar = DanceRadar.make(.competitions, .standard, logs: [], results: [try result("2025-11-08", waltz: 0)],
                                    today: try day(2026, 10, 25))
        #expect(radar.hasData)
        #expect(radar.best == "Quickstep")
    }

    @Test func noRecordsMeansNoShape() throws {
        let radar = DanceRadar.make(.training, .latin, logs: [], results: [], today: try day(2026, 10, 25))
        #expect(!radar.hasData)
        #expect(radar.best == nil)
    }
}
