import Testing
import Foundation
@testable import Encore

/// The list of results comes without the marks (nine tenths of its bytes); they are downloaded once and kept on the
/// iPhone. These tests are the rules of that: what a row says, what is kept, what is let go, what is asked again.
@MainActor
struct ResultMarksTests {

    // MARK: Helpers
    private static let round = #"{"round":"1.kolo","kind":"crosses","dances":[{"dance":"WALTZ","marks":[{"letter":"A","mark":"X"}],"crosses":1}],"sum":1,"couplesInRound":12}"#
    private static let judge = #"{"letter":"A","name":"Novák","city":"Žilina","hidden":false}"#

    private func row(id: UUID = UUID(), sutaz: Int = 12_094, extra: String = "") -> String {
        """
        {"id":"\(id.uuidString)","sutaz_id":\(sutaz),"couple_id":7,"event_name":"GP","category_name":"Dospelí D","discipline":"STT",
         "date":"2026-10-03","couple_count":12,"placement_text":"3.","placement":3,"points_earned":0\(extra)}
        """
    }

    private func decode(_ json: String) throws -> CompetitionResult {
        try JSONDecoder().decode(CompetitionResult.self, from: Data(json.utf8))
    }

    private func marks(_ rounds: Int = 1) throws -> ResultMarks {
        let json = #"{"rounds":[\#(Array(repeating: Self.round, count: rounds).joined(separator: ","))],"judges":[\#(Self.judge)]}"#
        return try JSONDecoder().decode(ResultMarks.self, from: Data(json.utf8))
    }

    // MARK: What a row of the list says
    @Test func theListAsksForEverythingButTheMarks() {
        let columns = CompetitionResult.listColumns
        #expect(columns.contains("first_round:rounds->0->>round"))
        #expect(!columns.contains(", rounds") && !columns.contains("judges"))
    }

    @Test func aRowWithTheFirstRoundHasMarksThatAreNotHereYet() throws {
        let result = try decode(row(extra: #","first_round":"1.kolo""#))
        #expect(result.hasMarks)
        #expect(result.rounds == nil && result.judges == nil)
    }

    @Test func aRowWithoutItHasNone() throws {
        #expect(try !decode(row(extra: #","first_round":null"#)).hasMarks)
        #expect(try !decode(row()).hasMarks)
    }

    @Test func aCopyKeptByAnOlderVersionStillHasItsMarksInside() throws {
        let result = try decode(row(extra: #","rounds":[\#(Self.round)],"judges":[\#(Self.judge)]"#))
        #expect(result.hasMarks)
        #expect(result.rounds?.count == 1)
    }

    @Test func marksThatCannotBeReadDoNotMakeTheRowHaveSome() throws {
        #expect(try !decode(row(extra: #","rounds":[{"round":1}]"#)).hasMarks)
    }

    // MARK: What is kept
    @Test func keptMarksAreAttachedToTheListThatCameWithout() throws {
        let id = UUID()
        var cache = ResultMarksCache()
        cache.store([id: try marks()])
        let list = try [decode(row(id: id, extra: #","first_round":"1.kolo""#))]
        let updated = cache.update(with: list)
        #expect(updated.results.first?.rounds?.count == 1)
        #expect(updated.results.first?.judges?.first?.letter == "A")
        #expect(!updated.changed)
    }

    @Test func aResultWhoseMarksWereNeverDownloadedComesBackWithoutThem() throws {
        var cache = ResultMarksCache()
        let list = try [decode(row(extra: #","first_round":"1.kolo""#))]
        let updated = cache.update(with: list)
        #expect(updated.results.first?.hasMarks == true)
        #expect(updated.results.first?.rounds == nil)
    }

    @Test func marksInsideAnOlderCopyAreKeptSoTheyAreNotDownloadedAgain() throws {
        let id = UUID()
        var cache = ResultMarksCache()
        let old = try [decode(row(id: id, extra: #","rounds":[\#(Self.round),\#(Self.round)],"judges":[\#(Self.judge)]"#))]
        #expect(cache.update(with: old).changed)
        // The next answer of the server has none inside: the kept ones come back on it.
        let light = try [decode(row(id: id, extra: #","first_round":"1.kolo""#))]
        #expect(cache.update(with: light).results.first?.rounds?.count == 2)
    }

    @Test func marksOfAResultThatIsGoneOrHasNoneAnyMoreAreLetGo() throws {
        let kept = UUID(), gone = UUID(), emptied = UUID()
        var cache = ResultMarksCache()
        cache.store([kept: try marks(), gone: try marks(), emptied: try marks()])
        let list = try [
            decode(row(id: kept, sutaz: 1, extra: #","first_round":"1.kolo""#)),
            decode(row(id: emptied, sutaz: 2)),   // the server has no marks for it any more
        ]
        let updated = cache.update(with: list)
        #expect(updated.changed)
        #expect(updated.results.first { $0.id == kept }?.rounds != nil)
        #expect(updated.results.first { $0.id == emptied }?.rounds == nil)
        // What was let go does not come back from the file either.
        var reread = ResultMarksCache(stored: cache.stored)
        #expect(reread.update(with: [try decode(row(id: gone, extra: #","first_round":"1.kolo""#))]).results.first?.rounds == nil)
    }

    @Test func newMarksSavedForACompetitionMakeTheKeptOnesOutOfDate() throws {
        let id = UUID()
        var cache = ResultMarksCache()
        cache.store([id: try marks()])
        cache.drop([id])
        let list = try [decode(row(id: id, extra: #","first_round":"1.kolo""#))]
        #expect(cache.update(with: list).results.first?.rounds == nil)
    }

    @Test func theFileKeepsTheMarksAndAnUnreadableOneGivesNone() throws {
        let id = UUID()
        var cache = ResultMarksCache()
        cache.store([id: try marks(2)])
        var reread = ResultMarksCache(stored: cache.stored)
        let list = try [decode(row(id: id, extra: #","first_round":"1.kolo""#))]
        #expect(reread.update(with: list).results.first?.rounds?.count == 2)

        var broken = ResultMarksCache(stored: Data("not json".utf8))
        #expect(broken.update(with: list).results.first?.rounds == nil)
        var missing = ResultMarksCache(stored: nil)
        #expect(missing.update(with: list).results.first?.rounds == nil)
    }

    // MARK: What the server answers
    @Test func theAnswerIsReadByIdAndAnUnreadableMarkIsEmptyNotAFailure() throws {
        let good = UUID(), odd = UUID()
        let json = #"[{"id":"\#(good.uuidString)","rounds":[\#(Self.round)],"judges":[\#(Self.judge)]},{"id":"\#(odd.uuidString)","rounds":[{"round":1}],"judges":"oops"},{"rounds":[]}]"#
        let rows = try ResultMarks.decodeRows(Data(json.utf8))
        #expect(rows[good]?.rounds.count == 1)
        // Kept empty, so it is not asked for again at every load.
        #expect(rows[odd]?.rounds.isEmpty == true && rows[odd]?.judges.isEmpty == true)
        #expect(rows.count == 2)
    }

    // MARK: When the diary is asked for again
    @Test func theDiaryIsNotAskedForAgainWithinTenMinutes() {
        let loaded = Date(timeIntervalSince1970: 1_800_000_000)
        #expect(CompetitionManager.isFresh(loaded, now: loaded.addingTimeInterval(5)))
        #expect(CompetitionManager.isFresh(loaded, now: loaded.addingTimeInterval(599)))
        #expect(!CompetitionManager.isFresh(loaded, now: loaded.addingTimeInterval(600)))
        #expect(!CompetitionManager.isFresh(loaded, now: loaded.addingTimeInterval(3_600)))
    }

    @Test func aDiaryNeverLoadedOrLoadedByAClockSetBackIsNotFresh() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        #expect(!CompetitionManager.isFresh(nil, now: now))
        #expect(!CompetitionManager.isFresh(now.addingTimeInterval(120), now: now))
    }

    // MARK: What the update asks KSIS for
    @Test func marksTheServerHasAreNotMissingEvenBeforeTheyAreDownloaded() throws {
        let manager = CompetitionManager.shared
        #expect(try !manager.isMissingMarks(decode(row(sutaz: 51_001, extra: #","first_round":"1.kolo""#))))
        #expect(try manager.isMissingMarks(decode(row(sutaz: 51_002))))
    }

    @Test func marksThatCameDownEmptyAreReadAgainByTheUpdate() throws {
        let unreadable = try decode(row(sutaz: 51_003, extra: #","first_round":"1.kolo""#)).attaching(ResultMarks(rounds: [], judges: []))
        #expect(CompetitionManager.shared.isMissingMarks(unreadable))
    }
}
