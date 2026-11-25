import Testing
import Foundation
@testable import Encore

/// Apple sends the name once. A sign-in that fails right after must not lose it.
struct PendingAppleNameTests {
    private func defaults() -> UserDefaults {
        let suite = "PendingAppleNameTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    @Test func theNameAppleSendsSurvivesAFailedSignInAndTheRetryWithoutOne() {
        let store = defaults()
        // First try: Apple sends the name, the sign-in then fails (nothing calls `forget`).
        #expect(PendingAppleName.resolve(sent: "Anna Nováková", appleUser: "001.abc", defaults: store) == "Anna Nováková")
        // Second try: Apple no longer sends a name, the kept one is used.
        #expect(PendingAppleName.resolve(sent: nil, appleUser: "001.abc", defaults: store) == "Anna Nováková")
        #expect(PendingAppleName.resolve(sent: "", appleUser: "001.abc", defaults: store) == "Anna Nováková")
    }

    @Test func theNameIsForgottenOnceTheSignInWorked() {
        let store = defaults()
        _ = PendingAppleName.resolve(sent: "Anna Nováková", appleUser: "001.abc", defaults: store)
        PendingAppleName.forget(appleUser: "001.abc", defaults: store)
        #expect(PendingAppleName.resolve(sent: nil, appleUser: "001.abc", defaults: store) == nil)
    }

    @Test func aKeptNameBelongsToOneApplePersonOnly() {
        let store = defaults()
        _ = PendingAppleName.resolve(sent: "Anna Nováková", appleUser: "001.abc", defaults: store)
        #expect(PendingAppleName.resolve(sent: nil, appleUser: "002.xyz", defaults: store) == nil)
    }

    @Test func aNewNameFromAppleReplacesAnOldOne() {
        let store = defaults()
        _ = PendingAppleName.resolve(sent: "Anna", appleUser: "001.abc", defaults: store)
        #expect(PendingAppleName.resolve(sent: "Anna Nováková", appleUser: "001.abc", defaults: store) == "Anna Nováková")
        #expect(PendingAppleName.resolve(sent: nil, appleUser: "001.abc", defaults: store) == "Anna Nováková")
    }

    @Test func noNameAtAllStaysNoName() {
        #expect(PendingAppleName.resolve(sent: nil, appleUser: "001.abc", defaults: defaults()) == nil)
        #expect(PendingAppleName.resolve(sent: "", appleUser: "001.abc", defaults: defaults()) == nil)
    }
}
