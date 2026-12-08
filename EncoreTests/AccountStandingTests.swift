import Testing
import Foundation
@testable import Encore

/// The owner flag and the block against fake answers: what a slow or overtaken check may publish and what a missing
/// answer leaves in place. The real server is replaced by `World`.
@MainActor
struct AccountStandingTests {
    /// Stands in for the server. A held server answers only after `release()`, like a slow network; every answer is
    /// the one that was current when the question was asked.
    final class World: @unchecked Sendable {
        var user: UUID? = UUID()
        var owner: Bool? = false
        var ban: BanAnswer? = BanAnswer(isBanned: false, reason: "")

        private let lock = NSLock()
        private var holds = false
        private var waiting: [CheckedContinuation<Void, Never>] = []

        var holdsServer: Bool {
            get { lock.withLock { holds } }
            set { lock.withLock { holds = newValue } }
        }
        var waitingCount: Int { lock.withLock { waiting.count } }

        func pause() async {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                lock.lock()
                if holds {
                    waiting.append(continuation)
                    lock.unlock()
                } else {
                    lock.unlock()
                    continuation.resume()
                }
            }
        }

        func release() {
            let all: [CheckedContinuation<Void, Never>] = lock.withLock {
                holds = false
                defer { waiting = [] }
                return waiting
            }
            for continuation in all { continuation.resume() }
        }

        var sources: AccountStandingSources {
            AccountStandingSources(
                userId: { self.user },
                isOwner: { let answer = self.owner; await self.pause(); return answer },
                ban: { let answer = self.ban; await self.pause(); return answer }
            )
        }
    }

    private let blocked = BanAnswer(isBanned: true, reason: "Spam")

    private func waitUntil(_ condition: @MainActor () -> Bool) async {
        for _ in 0..<400 where !condition() { try? await Task.sleep(nanoseconds: 5_000_000) }
    }

    @Test func theOwnerFlagComesFromTheServer() async {
        let world = World()
        world.owner = true
        let standing = AccountStanding(sources: world.sources)
        await standing.refresh()
        #expect(standing.isAppOwner)

        world.owner = false
        await standing.refresh()
        #expect(!standing.isAppOwner)
    }

    @Test func aBlockShowsWithItsReasonAndEndsWhenTheServerSaysSo() async {
        let world = World()
        world.ban = blocked
        let standing = AccountStanding(sources: world.sources)
        await standing.refresh()
        #expect(standing.isAccountBanned && standing.banReason == "Spam")

        world.ban = BanAnswer(isBanned: false, reason: "")
        await standing.refresh()
        #expect(!standing.isAccountBanned)
    }

    @Test func theOwnerIsNeverBlocked() async {
        let world = World()
        world.owner = true
        world.ban = blocked
        let standing = AccountStanding(sources: world.sources)
        await standing.refresh()
        #expect(standing.isAppOwner && !standing.isAccountBanned)
    }

    @Test func aMissingAnswerKeepsTheLastOneForTheSameDancerOnly() async {
        let world = World()
        world.owner = true
        let owner = AccountStanding(sources: world.sources)
        await owner.refresh()

        world.owner = nil // offline
        world.ban = nil
        await owner.refresh()
        #expect(owner.isAppOwner, "offline, the owner is still the owner")

        world.user = UUID() // someone else signs in on this iPhone, still offline
        await owner.refresh()
        #expect(!owner.isAppOwner, "another dancer inherits nothing")

        world.ban = blocked
        let banned = AccountStanding(sources: world.sources)
        await banned.refresh()
        world.ban = nil
        await banned.refresh()
        #expect(banned.isAccountBanned, "going offline does not lift a block")

        world.user = UUID()
        await banned.refresh()
        #expect(!banned.isAccountBanned && banned.banReason.isEmpty)
    }

    @Test func signingOutForgetsBoth() async {
        let world = World()
        world.owner = true
        let standing = AccountStanding(sources: world.sources)
        await standing.refresh()

        // Signed out: the live sources answer "not the owner" and cannot ask about a block.
        world.user = nil
        world.owner = false
        world.ban = nil
        await standing.refresh()
        #expect(!standing.isAppOwner && !standing.isAccountBanned)
    }

    @Test func aSlowCheckThatANewerOneOvertookChangesNothing() async {
        let world = World()
        world.ban = blocked
        world.holdsServer = true
        let standing = AccountStanding(sources: world.sources)
        let slow = Task { await standing.refresh() }
        await waitUntil { world.waitingCount == 2 }

        // The block was lifted and a newer check runs, its answers come at once.
        world.ban = BanAnswer(isBanned: false, reason: "")
        world.holdsServer = false
        await standing.refresh()
        #expect(!standing.isAccountBanned)

        world.release() // the slow check finally gets its old answers
        await slow.value
        #expect(!standing.isAccountBanned, "an old answer never overwrites a newer one")
    }

    @Test func anAccountSwitchInTheMiddleOfACheckPublishesNothingForTheOldAccount() async {
        let world = World()
        world.owner = true
        world.holdsServer = true
        let standing = AccountStanding(sources: world.sources)
        let check = Task { await standing.refresh() }
        await waitUntil { world.waitingCount == 2 }

        world.user = UUID() // another dancer signs in while the first check waits
        world.release()
        await check.value
        #expect(!standing.isAppOwner)
    }

    @Test func comingBackAsksAgainOnlyAfterTenMinutes() async {
        let world = World()
        let standing = AccountStanding(sources: world.sources)
        await standing.refresh()

        world.ban = blocked
        await standing.refreshAfterBackground()
        #expect(!standing.isAccountBanned, "asked a moment ago, not asked again")
    }
}
