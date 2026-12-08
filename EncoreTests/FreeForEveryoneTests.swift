import Testing
import Foundation
@testable import Encore

/// While plans are held back (`AppFeatures.paidPlans`) everyone has every plan feature and nobody is asked about a plan.
@MainActor
struct FreeForEveryoneTests {
    /// Counts the plan questions, so a test can say that none was asked.
    final class PlanQuestions: @unchecked Sendable {
        private let lock = NSLock()
        private var asked = 0
        var count: Int { lock.withLock { asked } }
        func ask() { lock.withLock { asked += 1 } }
    }

    /// The fake answers of `world`, with the plan taken out and every plan question counted.
    private func open(_ world: SubscriptionRefreshTests.World, counting questions: PlanQuestions = PlanQuestions()) -> EntitlementSources {
        var sources = world.sources
        let storeKit = sources.storeKit
        let grant = sources.grant
        sources.storeKit = { questions.ask(); return await storeKit() }
        sources.grant = { questions.ask(); return await grant() }
        return sources.withEveryPlanOpen
    }

    @Test func aDancerWithNoPlanHasEveryPlanFeature() async {
        let world = SubscriptionRefreshTests.World()
        let manager = SubscriptionManager(sources: open(world))
        await manager.refreshEntitlements()
        #expect(manager.currentTier == .premium)
        #expect(manager.canCreateRoutine(existingCountForDance: 9))
    }

    @Test func nobodyIsAskedAboutAPurchaseOrAGift() async {
        let world = SubscriptionRefreshTests.World()
        let questions = PlanQuestions()
        let manager = SubscriptionManager(sources: open(world, counting: questions))
        await manager.refreshEntitlements()
        await manager.refreshEntitlements()
        #expect(questions.count == 0)
    }

    @Test func aGiftTheServerCouldNotBeAskedAboutChangesNothing() async {
        let world = SubscriptionRefreshTests.World()
        world.grant = .unavailable
        let manager = SubscriptionManager(sources: open(world))
        await manager.refreshEntitlements()
        #expect(manager.currentTier == .premium)
    }

    @Test func theOwnerFlagStillComesFromTheServer() async {
        let world = SubscriptionRefreshTests.World()
        world.owner = true
        let owner = SubscriptionManager(sources: open(world))
        await owner.refreshEntitlements()
        #expect(owner.isAppOwner)

        world.owner = false
        let dancer = SubscriptionManager(sources: open(world))
        await dancer.refreshEntitlements()
        #expect(!dancer.isAppOwner)
    }

    @Test func aBannedAccountIsStillBanned() async {
        let world = SubscriptionRefreshTests.World()
        world.ban = BanAnswer(isBanned: true, reason: "Spam")
        let manager = SubscriptionManager(sources: open(world))
        await manager.refreshEntitlements()
        #expect(manager.isAccountBanned && manager.banReason == "Spam")
    }

    @Test func theFirstFrameAlreadyShowsEverything() {
        let world = SubscriptionRefreshTests.World()
        #expect(SubscriptionManager(sources: open(world), startsAs: .premium).currentTier == .premium)
        #expect(SubscriptionManager(sources: world.sources).currentTier == .free)
    }
}
