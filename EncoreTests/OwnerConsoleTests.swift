import Testing
import Foundation
@testable import Encore

/// What the owner console says about an account: the owner's own row says what the owner is, the others their plan.
struct OwnerConsoleTests {
    private func item(tier: SubscriptionTier = .free, expiresAt: Date? = nil, isOwner: Bool = false) -> AdminUserSearchItem {
        AdminUserSearchItem(id: UUID(), name: "Anna Nováková", club: nil, dancerCode: "DNC-123456", email: nil, isBanned: false,
                            tier: tier, expiresAt: expiresAt, createdAt: nil, isOwner: isOwner)
    }

    @Test func theOwnersOwnRowIsNotShownAsFree() {
        #expect(item(isOwner: true).planText == "Majiteľ: všetko odomknuté")
        // Whatever a plan row says, the owner has everything.
        #expect(item(tier: .plus, isOwner: true).planText == "Majiteľ: všetko odomknuté")
    }

    @Test func otherAccountsShowTheirPlan() {
        #expect(item().planText == "Plán: Free")
        #expect(item(tier: .plus).planText == "Plán: Plus, navždy")
        #expect(item(tier: .premium, expiresAt: Date().addingTimeInterval(86_400 * 30)).planText.hasPrefix("Plán: Premium do "))
    }

    @Test func aRowIsNotTheOwnersUnlessItSaysSo() {
        #expect(!item().isOwner)
    }
}
