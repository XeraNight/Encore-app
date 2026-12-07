import Testing
import Foundation
import Supabase
@testable import Encore

/// What the app knows about the dancer's gender: their own answer (also "Nechcem uviesť"), else the side KSIS gives them in
/// their couple, else nothing. Names are never used to guess.
struct GenderTests {
    @Test func ksisSidesMapToManAndWoman() {
        #expect(Gender(ksisSide: "partner") == .man)
        #expect(Gender(ksisSide: "partnerka") == .woman)
    }

    @Test func anythingElseKSISSaysIsNoAnswer() {
        #expect(Gender(ksisSide: nil) == nil)
        #expect(Gender(ksisSide: "") == nil)
        #expect(Gender(ksisSide: "Partner") == nil)
        #expect(Gender(ksisSide: "man") == nil)
    }

    @Test func theDancersOwnAnswerBeatsKSIS() {
        #expect(Gender.resolved(chosen: .man, ksisSide: "partnerka") == .man)
        #expect(Gender.resolved(chosen: .woman, ksisSide: "partner") == .woman)
    }

    @Test func nechcemUviestIsAnAnswerAndKSISDoesNotOverrideIt() {
        #expect(Gender.resolved(chosen: .undisclosed, ksisSide: "partnerka") == .undisclosed)
        #expect(Gender.resolved(chosen: .undisclosed, ksisSide: "partner") == .undisclosed)
    }

    @Test func withoutAnAnswerKSISFillsIn() {
        #expect(Gender.resolved(chosen: nil, ksisSide: "partnerka") == .woman)
        #expect(Gender.resolved(chosen: nil, ksisSide: "partner") == .man)
    }

    @Test func withoutAnyoneSayingAnythingNothingIsGuessed() {
        #expect(Gender.resolved(chosen: nil, ksisSide: nil) == nil)
        #expect(Gender.resolved(chosen: nil, ksisSide: "?") == nil)
    }

    @Test func theAccountCarriesTheThreeAnswers() {
        #expect(Gender(metadata: ["gender": .string("man")]) == .man)
        #expect(Gender(metadata: ["gender": .string("woman")]) == .woman)
        #expect(Gender(metadata: ["gender": .string("none")]) == .undisclosed)
    }

    @Test func anUnknownOrMissingAccountValueCountsAsNotAnswered() {
        #expect(Gender(metadata: nil) == nil)
        #expect(Gender(metadata: [:]) == nil)
        #expect(Gender(metadata: ["gender": .string("other")]) == nil)
        #expect(Gender(metadata: ["gender": .integer(1)]) == nil)
        #expect(Gender(metadata: ["full_name": .string("Anna")]) == nil)
    }

    @Test func theStoredWordsStayTheSameBecauseOtherDevicesReadThem() {
        #expect(Gender.man.rawValue == "man")
        #expect(Gender.woman.rawValue == "woman")
        #expect(Gender.undisclosed.rawValue == "none")
    }

    @Test func everyAnswerHasItsOwnTitle() {
        let titles = Gender.allCases.map(\.title)
        #expect(Set(titles).count == Gender.allCases.count)
        #expect(titles.allSatisfy { !$0.isEmpty })
    }

    @Test func aCoupleCarriesTheSideKSISGaveIt() throws {
        func couple(side: String?) throws -> UserCouple {
            let sideJSON = side.map { "\"\($0)\"" } ?? "null"
            let json = """
            {"id": "\(UUID().uuidString)", "is_current": true, "side": \(sideJSON), "pair_number": 12,
             "partner_names": "Čelko Adam - Rešovská Klára"}
            """
            return try JSONDecoder().decode(UserCouple.self, from: Data(json.utf8))
        }
        #expect(try couple(side: "partnerka").side == "partnerka")
        #expect(try couple(side: "partner").side == "partner")
        #expect(try couple(side: nil).side == nil)
        // An older answer without the column at all still decodes.
        let withoutColumn = """
        {"id": "\(UUID().uuidString)", "is_current": true, "pair_number": 12}
        """
        #expect(try JSONDecoder().decode(UserCouple.self, from: Data(withoutColumn.utf8)).side == nil)
    }
}
