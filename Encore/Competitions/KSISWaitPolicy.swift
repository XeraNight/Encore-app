import Foundation

/// How long the KSIS update waits for one page, and how often it tries a page again.
enum KSISWaitPolicy {
    enum Wait: Equatable {
        case normal
        /// Taking long: the panel says so and keeps waiting.
        case slow
        /// Too long: the page is given up on.
        case timedOut
    }

    /// After this many seconds a page counts as slow.
    static let slowAfter: TimeInterval = 20
    /// After this many seconds the page is given up on.
    static let giveUpAfter: TimeInterval = 75
    /// A page lost to the network is tried again this many times before the update stops.
    static let retries = 2
    /// How long a lost connection is waited for before the update stops.
    static let offlineWait: TimeInterval = 120

    /// What the wait for one page has become after `seconds`.
    static func wait(after seconds: TimeInterval, slowAfter: TimeInterval = KSISWaitPolicy.slowAfter,
                     giveUpAfter: TimeInterval = KSISWaitPolicy.giveUpAfter) -> Wait {
        if seconds >= giveUpAfter { return .timedOut }
        return seconds >= slowAfter ? .slow : .normal
    }

    /// The page, got again (after `breathe`) when it did not come or when it stops short (or is an error page of KSIS's
    /// server), at most `retries` times. A failure after the last try is thrown; a page that stays cut short is returned
    /// as it is, and the server's answer says it was, so the last line of the update tells the dancer.
    static func page(retries: Int = KSISWaitPolicy.retries, fetch: () async throws -> KSISPage,
                     breathe: () async throws -> Void) async throws -> KSISPage {
        var retriesLeft = retries
        while true {
            do {
                let page = try await fetch()
                if KSISPageShape.isWhole(url: page.url, html: page.html) || retriesLeft == 0 { return page }
            } catch let failure as KSISPageWaiter.Failure {
                guard retriesLeft > 0 else { throw failure }
            }
            retriesLeft -= 1
            try await breathe()
        }
    }
}
