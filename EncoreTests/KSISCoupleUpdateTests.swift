import Testing
import Foundation
@testable import Encore

/// A button that loads results at one couple reads that couple only: its own KSIS page, its history and its crosses.
/// Without a pick (everyone), or for a couple KSIS has no page of yet, the update reads everyone as before.
struct KSISCoupleUpdateTests {
    private func couple(coupleId: Int?, current: Bool = true) throws -> UserCouple {
        let id = coupleId.map(String.init) ?? "null"
        let json = """
        {"id": "\(UUID().uuidString)", "is_current": \(current), "pair_number": 12, "couple_id": \(id),
         "partner_names": "Čelko Adam - Rešovská Klára", "club": "TŠK TOP DANCE Žilina", "age_category": "Junior II"}
        """
        return try JSONDecoder().decode(UserCouple.self, from: Data(json.utf8))
    }

    @Test func oneCoupleWithAPageOfItsOwnIsReadAlone() throws {
        let picked = try couple(coupleId: 18960)
        let scoped = try #require(KSISUpdateRun.scope(job: .everything, couple: picked))
        #expect(scoped.id == picked.id)
        #expect(KSISUpdateRun.firstPath(of: scoped) == "par.php?id=18960")
    }

    @Test func aCoupleKSISHasNoPageOfIsFoundByNameWithEveryone() throws {
        #expect(KSISUpdateRun.scope(job: .everything, couple: try couple(coupleId: nil)) == nil)
    }

    @Test func nobodyPickedMeansEveryone() {
        #expect(KSISUpdateRun.scope(job: .everything, couple: nil) == nil)
    }

    @Test func theCalendarAndTheCrossesIgnoreAPickedCouple() throws {
        let picked = try couple(coupleId: 18960)
        #expect(KSISUpdateRun.scope(job: .calendar, couple: picked) == nil)
        #expect(KSISUpdateRun.scope(job: .marks, couple: picked) == nil)
    }

    @Test func oneCoupleShowsOnlyItsHistoryAndItsCrosses() throws {
        let picked = try couple(coupleId: 18960)
        #expect(KSISUpdateRun.stages(for: .everything, couple: picked) == [.history, .marks])
    }

    @Test func everyoneKeepsTheStepsItAlwaysHad() {
        #expect(KSISUpdateRun.stages(for: .everything, couple: nil) == [.couples, .history, .marks, .cup, .calendar])
        #expect(KSISUpdateRun.stages(for: .calendar, couple: nil) == [.calendar])
        #expect(KSISUpdateRun.stages(for: .marks, couple: nil) == [.marks])
    }
}
