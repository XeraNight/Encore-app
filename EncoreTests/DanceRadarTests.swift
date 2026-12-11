import CoreGraphics
import Foundation
import SwiftUI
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

    // MARK: The shape that flows

    private func near(_ a: CGPoint, _ b: CGPoint) -> Bool { abs(a.x - b.x) < 0.0001 && abs(a.y - b.y) < 0.0001 }

    private func season(_ values: [Double?]) -> DanceRadar.Season {
        DanceRadar.Season(values: values, numbers: values.map { $0.map { Int($0 * 10) } })
    }

    /// The first dance is at the top, the second a fifth of the way clockwise; a value is how far out, 0…1 at most.
    @Test func aRecordIsDrawnOnItsOwnRay() {
        let corners = season([1, 0.5, 2, -1, 0]).corners
        #expect(near(corners[0], CGPoint(x: 0, y: -1)))
        let second = DanceRadar.Season.direction(1, of: 5)
        #expect(near(corners[1], CGPoint(x: second.x * 0.5, y: second.y * 0.5)))
        // Out of range is held at the edge and at the middle.
        let third = DanceRadar.Season.direction(2, of: 5)
        #expect(near(corners[2], third))
        #expect(near(corners[3], .zero))
    }

    /// A dance without a record lies on the straight line between its neighbours, so the shape has no dent there.
    @Test func aDanceWithoutARecordLiesBetweenItsNeighbours() {
        let corners = season([1, nil, 1, 1, 1]).corners
        let middle = CGPoint(x: (corners[0].x + corners[2].x) / 2, y: (corners[0].y + corners[2].y) / 2)
        #expect(near(corners[1], middle))
        // Two missing in a row split the line in thirds.
        let two = season([1, nil, nil, 1, 1]).corners
        #expect(near(two[1], CGPoint(x: two[0].x + (two[3].x - two[0].x) / 3, y: two[0].y + (two[3].y - two[0].y) / 3)))
        #expect(near(two[2], CGPoint(x: two[0].x + (two[3].x - two[0].x) * 2 / 3, y: two[0].y + (two[3].y - two[0].y) * 2 / 3)))
    }

    @Test func oneRecordPutsEveryCornerOnItAndNoneOnTheMiddle() {
        let one = season([nil, 0.5, nil, nil, nil])
        #expect(one.corners.allSatisfy { near($0, one.corners[1]) })
        let none = season([nil, nil, nil, nil, nil])
        #expect(!none.hasValues)
        #expect(none.corners.allSatisfy { near($0, .zero) })
    }

    @Test func numbersAreMixedOneByOne() {
        let first = RadarNumbers(values: [1, 2, 3]), second = RadarNumbers(values: [3, 2])
        // The shorter list counts as zeros.
        #expect((first + second).values == [4, 4, 3])
        #expect((first - second).values == [-2, 0, 3])
        #expect((RadarNumbers.zero + first).values == first.values)
        var half = first
        half.scale(by: 0.5)
        #expect(half.values == [0.5, 1, 1.5])
        #expect(first.magnitudeSquared == 14)
    }

    @Test func theShapeGrowsOutOfTheMiddleAndFlowsWithItsNumbers() {
        let center = CGPoint(x: 100, y: 100)
        var outline = RadarOutline(corners: RadarNumbers(points: [CGPoint(x: 0, y: -1), CGPoint(x: 1, y: 0), CGPoint(x: 0, y: 1)]),
                                   grow: 0, center: center, radius: 50)
        #expect(outline.points.allSatisfy { near($0, center) })
        outline.grow = 1
        #expect(near(outline.points[0], CGPoint(x: 100, y: 50)))
        #expect(near(outline.points[1], CGPoint(x: 150, y: 100)))
        // Halfway between this shape and nothing: the corners and the growth are mixed together.
        var halfway = outline.animatableData
        halfway.scale(by: 0.5)
        outline.animatableData = halfway
        #expect(near(outline.points[0], CGPoint(x: 100, y: 87.5)))
        #expect(outline.grow == 0.5)
    }
}
