import Testing
import Foundation
@testable import Encore

/// What a plan allows, and what the paywall may promise (App Review 2.3.1 and 3.1.2: only what works today).
@MainActor
struct PlanLimitTests {
    private func manager(storeKit: SubscriptionTier = .free, owner: Bool = false) async -> SubscriptionManager {
        let world = SubscriptionRefreshTests.World()
        world.storeKit = storeKit
        world.owner = owner
        let manager = SubscriptionManager(sources: world.sources)
        await manager.refreshEntitlements()
        return manager
    }

    // MARK: Free limit: one routine per dance

    @Test func aFreeDancerStartsTheFirstRoutineOfADanceButNotASecond() async {
        let free = await manager()
        #expect(free.canCreateRoutine(existingCountForDance: 0))
        #expect(!free.canCreateRoutine(existingCountForDance: 1))
        // Plus ended: the routines made meanwhile stay (nothing here deletes them), only a new one is refused.
        #expect(!free.canCreateRoutine(existingCountForDance: 7))
    }

    @Test func plusPremiumAndTheOwnerHaveNoLimit() async {
        for (tier, owner) in [(SubscriptionTier.plus, false), (.premium, false), (.free, true)] {
            let plan = await manager(storeKit: tier, owner: owner)
            #expect(plan.canCreateRoutine(existingCountForDance: 0), "\(tier) owner \(owner)")
            #expect(plan.canCreateRoutine(existingCountForDance: 25), "\(tier) owner \(owner)")
        }
    }

    @Test func theLimitComesBackWhenThePlanEnds() async {
        let world = SubscriptionRefreshTests.World()
        world.storeKit = .plus
        let manager = SubscriptionManager(sources: world.sources)
        await manager.refreshEntitlements()
        #expect(manager.canCreateRoutine(existingCountForDance: 3))

        world.storeKit = .free   // the subscription ended
        await manager.refreshEntitlements()
        #expect(!manager.canCreateRoutine(existingCountForDance: 3))
    }

    // MARK: The studio roster is Premium only

    @Test func theStudioRosterIsOnlyForPremiumAndTheOwner() async {
        #expect(await !manager().canAccessStudioRoster)
        #expect(await !manager(storeKit: .plus).canAccessStudioRoster)
        #expect(await manager(storeKit: .premium).canAccessStudioRoster)
        #expect(await manager(owner: true).canAccessStudioRoster)
    }

    // MARK: The paywall promises nothing that is held back

    /// A feature held back in `AppFeatures` must not show on the paywall or on the Profile card: a hidden or dormant
    /// feature that is sold is a rejection (2.3.1) and a refund. Flipping a switch on later puts its row back by itself.
    @Test func thePaywallAndTheProfileCardPromiseNothingThatIsHeldBack() {
        for tier in [SubscriptionTier.plus, .premium] {
            let paywall = SubscriptionPaywallView.features(for: tier).map { "\($0.title) \($0.detail)" }.joined(separator: " ").lowercased()
            let card = tier.shortDescription.lowercased()
            for text in [paywall, card] {
                if !AppFeatures.coachTools {
                    #expect(!text.contains("hosťujúc"), "guest coach keys are held back: \(tier)")
                    #expect(!text.contains("pre trénerov"), "coach features are held back: \(tier)")
                    #expect(!text.contains("zápis lekcií"), "lesson notes for coaches are held back: \(tier)")
                }
                if !AppFeatures.sharedVideos {
                    #expect(!text.contains("zdieľané videá"), "shared videos are held back: \(tier)")
                }
            }
        }
    }

    @Test func everyPlanThatIsSoldHasFeaturesToShow() {
        #expect(!SubscriptionPaywallView.features(for: .plus).isEmpty)
        #expect(!SubscriptionPaywallView.features(for: .premium).isEmpty)
        #expect(SubscriptionPaywallView.features(for: .free).isEmpty)
    }

    // MARK: Products

    @Test func everyProductThatIsSoldMapsToItsPlanAndAnythingElseToFree() {
        let ids = SubscriptionManager.ProductID.self
        #expect(Set(ids.all).count == 4, "four different products")
        #expect(SubscriptionManager.tier(forProductID: ids.plusMonthly) == .plus)
        #expect(SubscriptionManager.tier(forProductID: ids.plusAnnual) == .plus)
        #expect(SubscriptionManager.tier(forProductID: ids.premiumMonthly) == .premium)
        #expect(SubscriptionManager.tier(forProductID: ids.premiumAnnual) == .premium)
        #expect(SubscriptionManager.tier(forProductID: "com.jakub.encore.sub.studio.monthly") == .free, "an old or unknown product gives nothing")
        #expect(SubscriptionManager.tier(forProductID: "") == .free)
        for id in ids.all { #expect(id.hasPrefix("com.jakub.encore.sub."), "the App Store ids start like this: \(id)") }
    }
}
