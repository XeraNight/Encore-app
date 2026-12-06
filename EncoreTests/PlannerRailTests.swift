import Testing
import Foundation
@testable import Encore

/// Which part of the Kalendár the rail on its right edge shows, from where the parts' tops are in the scroll area.
struct PlannerRailTests {

    @Test func startsOnTheCalendarAtTheTopOfThePage() {
        let tops: [PlannerStop: CGFloat] = [.calendar: 0, .day: 420, .competitions: 760, .week: 1100, .past: 1500]
        #expect(PlannerStop.current(tops: tops, atEnd: false) == .calendar)
    }

    @Test func aPartCountsOnceItsTopIsCloseToTheTop() {
        let tops: [PlannerStop: CGFloat] = [.calendar: -370, .day: 50, .competitions: 390, .week: 730, .past: 1130]
        #expect(PlannerStop.current(tops: tops, atEnd: false) == .day)
    }

    @Test func aPartJustBelowTheReachDoesNotCountYet() {
        let tops: [PlannerStop: CGFloat] = [.calendar: -400, .day: -20, .competitions: PlannerStop.reach + 1]
        #expect(PlannerStop.current(tops: tops, atEnd: false) == .day)
    }

    /// After a jump a short part sits at the very top and the next part starts right under it.
    @Test func aShortPartStaysCurrentAfterAJumpToIt() {
        let tops: [PlannerStop: CGFloat] = [.calendar: -420, .day: 0, .competitions: 130, .week: 470]
        #expect(PlannerStop.current(tops: tops, atEnd: false) == .day)
    }

    @Test func partsThatAreNotOnThePageAreSkipped() {
        let tops: [PlannerStop: CGFloat] = [.calendar: -900, .day: -480, .competitions: -140, .past: 300]
        #expect(PlannerStop.current(tops: tops, atEnd: false) == .competitions)
    }

    @Test func theEndOfThePageShowsTheLastPartEvenWhenItIsTooShortToReachTheTop() {
        let tops: [PlannerStop: CGFloat] = [.calendar: -2000, .day: -1500, .competitions: -1000, .week: -400, .past: 210]
        #expect(PlannerStop.current(tops: tops, atEnd: false) == .week)
        #expect(PlannerStop.current(tops: tops, atEnd: true) == .past)
    }

    @Test func pullingTheTopOfThePageDownKeepsTheCalendar() {
        let tops: [PlannerStop: CGFloat] = [.calendar: 90, .day: 510, .competitions: 850]
        #expect(PlannerStop.current(tops: tops, atEnd: false) == .calendar)
    }

    @Test func nothingReportedMeansNoPart() {
        #expect(PlannerStop.current(tops: [:], atEnd: false) == nil)
        #expect(PlannerStop.current(tops: [:], atEnd: true) == nil)
    }

    @Test func thePartWithTheChosenDayIsCalledTodayOnlyOnToday() {
        #expect(PlannerStop.day.title(dayIsToday: true) == "Dnes")
        #expect(PlannerStop.day.title(dayIsToday: false) == "Deň")
    }

    // MARK: The part the rail jumped to

    private let start = Date(timeIntervalSinceReferenceDate: 1_000)

    private func at(_ seconds: TimeInterval) -> Date { start.addingTimeInterval(seconds) }

    @Test func aJumpHoldsWhileThePageIsStillArriving() {
        var choice = PlannerRailChoice(stop: .week, now: start)
        let early = choice.holds(top: 400, now: at(0.2))
        let later = choice.holds(top: 90, now: at(0.6))
        #expect(early && later)
    }

    @Test func aJumpHoldsAfterItArrivedWhileThePageStaysPut() {
        var choice = PlannerRailChoice(stop: .week, now: start)
        let arrived = choice.holds(top: 0, now: at(0.8))
        let later = choice.holds(top: 0, now: at(5))
        let nudged = choice.holds(top: PlannerRailChoice.moved - 1, now: at(5))
        #expect(arrived && later && nudged)
    }

    @Test func aJumpEndsWhenThePageIsMovedByHand() {
        var down = PlannerRailChoice(stop: .week, now: start)
        _ = down.holds(top: 0, now: at(0.8))
        let movedDown = down.holds(top: PlannerRailChoice.moved + 1, now: at(3))
        #expect(!movedDown)

        var up = PlannerRailChoice(stop: .week, now: start)
        _ = up.holds(top: 0, now: at(0.8))
        let movedUp = up.holds(top: -(PlannerRailChoice.moved + 1), now: at(3))
        #expect(!movedUp)
    }

    @Test func aJumpEndsWhenItsPartLeavesThePage() {
        var choice = PlannerRailChoice(stop: .past, now: start)
        let gone = choice.holds(top: nil, now: at(0.3))
        #expect(!gone)
    }
}
