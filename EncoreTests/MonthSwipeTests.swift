import CoreGraphics
import Testing
@testable import Encore

/// The arithmetic behind swiping between months on the calendar card.
struct MonthSwipeTests {

    @Test func aSidewaysFingerIsASwipeAndAnythingElseIsTheScrollingPage() {
        #expect(MonthSwipe.isSideways(CGSize(width: 100, height: 10)))
        #expect(MonthSwipe.isSideways(CGSize(width: -60, height: 20)))
        #expect(!MonthSwipe.isSideways(CGSize(width: 10, height: 100)))
        // A diagonal that is only a little more sideways than upright still counts as scrolling.
        #expect(!MonthSwipe.isSideways(CGSize(width: 100, height: 80)))
        #expect(!MonthSwipe.isSideways(CGSize(width: 150, height: 100)))
    }

    @Test func theGridsFollowTheFingerAndStopAtOnePage() {
        #expect(MonthSwipe.follow(0, pageWidth: 300) == 0)
        #expect(MonthSwipe.follow(-120, pageWidth: 300) == -120)
        #expect(MonthSwipe.follow(120, pageWidth: 300) == 120)
        #expect(MonthSwipe.follow(-900, pageWidth: 300) == -300)
        #expect(MonthSwipe.follow(900, pageWidth: 300) == 300)
    }

    @Test(arguments: [
        (-200.0, 1),    // dragged far to the left: the next month
        (200.0, -1),    // dragged far to the right: the previous month
        (-90.0, 0),     // a short, slow drag goes back
        (90.0, 0),
        (-106.0, 1),    // just past 35 % of a 300 pt page
        (-104.0, 0),    // just short of it
        (-420.0, 1),    // a flick that was heading far beyond the page
    ])
    func aSwipeChangesTheMonthOnlyWhenItWentFarOrFastEnough(predicted: Double, expected: Int) {
        #expect(MonthSwipe.step(predicted: predicted, pageWidth: 300) == expected)
    }

    @Test func aPageOfNoWidthNeverChangesTheMonth() {
        #expect(MonthSwipe.step(predicted: -500, pageWidth: 0) == 0)
    }

    @Test func theSpringStartsWithTheFingersSpeedTowardsRest() {
        // The grids start 240 pt to the right and the finger was going left at 1200 pt/s: five pages' worth per second.
        #expect(MonthSwipe.launchSpeed(fingerSpeed: -1200, distance: 240) == 5)
        // Same on the other side.
        #expect(MonthSwipe.launchSpeed(fingerSpeed: 1200, distance: -240) == 5)
    }

    @Test func aFingerGoingTheOtherWayAddsNoSpeed() {
        #expect(MonthSwipe.launchSpeed(fingerSpeed: 800, distance: 240) == 0)
        #expect(MonthSwipe.launchSpeed(fingerSpeed: -800, distance: -240) == 0)
    }

    @Test func aHardFlickIsCappedAndNoDistanceMeansNoSpeed() {
        #expect(MonthSwipe.launchSpeed(fingerSpeed: -9000, distance: 100) == 8)
        #expect(MonthSwipe.launchSpeed(fingerSpeed: -1200, distance: 0) == 0)
    }
}
