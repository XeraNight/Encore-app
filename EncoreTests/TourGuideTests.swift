import Foundation
import Testing
@testable import Encore

/// When the guided tours show: once per account, never again after "Preskočiť", again after "Spustiť znova".
@MainActor
struct TourGuideTests {
    private let suite = "tour-tests-\(UUID().uuidString)"

    private func guide(account: UUID? = UUID()) -> TourGuide {
        let guide = TourGuide(defaults: UserDefaults(suiteName: suite)!)
        guide.use(account: account)
        return guide
    }

    @Test func aFinishedTourDoesNotComeBack() {
        let guide = guide()
        guide.start(.home)
        #expect(guide.step?.target == .homeField)
        guide.next()
        guide.next()
        guide.next()
        #expect(guide.step == nil && guide.hasSeen(.home))
        guide.start(.home)
        #expect(guide.step == nil)
    }

    @Test func skippedStaysSkippedButAnInterruptedTourReturns() {
        let guide = guide()
        guide.start(.calendar)
        guide.cancel()
        #expect(!guide.hasSeen(.calendar))
        guide.start(.calendar)
        guide.skip()
        #expect(guide.hasSeen(.calendar))
    }

    @Test func nothingShowsOverAnotherCardOrWithoutAnAccount() {
        let signedOut = guide(account: nil)
        signedOut.start(.home)
        #expect(signedOut.step == nil)
        let guide = guide()
        guide.start(.home)
        guide.start(.routines)
        #expect(guide.step?.target == .homeField)
    }

    @Test func anotherAccountSeesItsOwnTours() {
        let first = UUID()
        let guide = guide(account: first)
        guide.start(.profile)
        guide.next()
        guide.use(account: UUID())
        guide.start(.profile)
        #expect(guide.step != nil)
        guide.use(account: first)
        #expect(guide.step == nil)
        guide.start(.profile)
        #expect(guide.step == nil)
    }

    @Test func theCanvasWaitsForTheRealButtonAndMarksTheFirstFigure() {
        let guide = guide()
        guide.start(.canvas)
        #expect(guide.step?.waitsForTap == true && guide.step?.isOnCanvas == true)
        guide.firstFigurePlaced()   // not yet tapped: nothing to celebrate
        #expect(guide.step?.waitsForTap == true)
        guide.didTap(.canvasAddFigure)
        #expect(guide.step == nil && guide.hasSeen(.canvas))
        guide.firstFigurePlaced()
        #expect(guide.step?.target == nil && guide.step?.isOnCanvas == true)
        guide.next()
        guide.firstFigurePlaced()
        #expect(guide.step == nil)
    }

    @Test func replayBringsToursBackButNotTheUnlockedNews() {
        let guide = guide()
        guide.start(.home)
        guide.skip()
        #expect(guide.shouldShowUnlocked(.plus) && !guide.shouldShowUnlocked(.free))
        guide.markUnlockedShown(.plus)
        guide.replay()
        #expect(!guide.hasSeen(.home) && guide.hasSeenPlusUnlocked && guide.replays == 1)
        #expect(!guide.shouldShowUnlocked(.plus) && guide.shouldShowUnlocked(.premium))
    }

    @Test func theOwnersReplayAnnouncesThePlanAgain() {
        let guide = guide()
        guide.markUnlockedShown(.plus)
        guide.markUnlockedShown(.premium)
        guide.replay(unlockedToo: true)
        #expect(guide.shouldShowUnlocked(.premium) && !guide.hasSeenPlusUnlocked)
    }

    @Test func aLockScreenButtonKeepsTheGuideAwayUntilItIsAskedFor() {
        let guide = guide()
        guide.start(.home)
        guide.holdOff()
        guide.start(.home)
        #expect(guide.step == nil && !guide.hasSeen(.home) && !guide.shouldShowUnlocked(.plus))
        guide.replay()
        guide.start(.home)
        #expect(guide.step != nil && guide.shouldShowUnlocked(.plus))
    }

    @Test func premiumRepeatsPlusOnlyWhenPlusWasNeverAnnounced() {
        let both = UnlockedPlanSheet.features(unlockedBy: .premium, hadPlus: false)
        let premiumOnly = UnlockedPlanSheet.features(unlockedBy: .premium, hadPlus: true)
        let plus = UnlockedPlanSheet.features(unlockedBy: .plus, hadPlus: false)
        #expect(both.count == premiumOnly.count + plus.count)
        #expect(!both.contains { $0.icon == "checkmark.seal.fill" })
        #expect(plus.allSatisfy { $0.place != nil })
    }
}
