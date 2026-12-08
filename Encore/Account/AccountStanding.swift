import Combine
import Foundation
import OSLog
import Supabase

// MARK: - Owner and block
/// What the server said about a block of the account.
struct BanAnswer: Equatable {
    let isBanned: Bool
    let reason: String
}

/// The questions a check asks, as plain closures: the app passes the real ones, a test passes its own, so a slow check
/// overtaken by a newer one, or an account switch in the middle of a check, can be played back exactly.
/// A nil answer means "could not be asked" (offline, an error), which is not the same as "no".
struct AccountStandingSources {
    var userId: @MainActor () -> UUID?
    var isOwner: () async -> Bool?
    var ban: () async -> BanAnswer?

    /// The real questions, asked of the Supabase server.
    static let live = AccountStandingSources(
        userId: { AuthManager.shared.currentUser?.id },
        isOwner: { await AccountStanding.fetchIsAppOwner() },
        ban: { await AccountStanding.fetchBanAnswer() }
    )
}

/// Whether the signed-in account is the app owner or is blocked. Only the server knows: this shows and hides things on
/// this iPhone, and every owner action and every shared thing is checked on the server again.
@MainActor
final class AccountStanding: ObservableObject {
    static let shared = AccountStanding(sources: .live, followsSignIn: true)

    /// Comes only from the server (`is_app_owner()`), so nobody can become the owner by changing the app
    /// and the owner's e-mail is not stored in the app.
    @Published private(set) var isAppOwner = false
    @Published var isAccountBanned = false
    @Published private(set) var banReason = ""

    private let sources: AccountStandingSources
    private var signIn: AnyCancellable?
    /// The dancer the answers above belong to.
    private var checkedUserId: UUID?
    private var lastCheck: Date?
    /// Counts the checks: only the newest one may publish what it found.
    private var latestCheck = 0

    /// `followsSignIn` is off in tests: no sign-in observer and no first check.
    init(sources: AccountStandingSources, followsSignIn: Bool = false) {
        self.sources = sources
        guard followsSignIn else { return }
        // Fires at once with the current dancer (the first check) and again only on a real user change,
        // not on every token refresh.
        signIn = AuthManager.shared.$currentUser
            .map { $0?.id }
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                Task { [weak self] in await self?.refresh() }
            }
    }

    /// Asked again when the app comes back, so a block, or its end, shows without quitting the app.
    /// Not more often than every 10 minutes: it rarely changes.
    func refreshAfterBackground() async {
        if let lastCheck, Date().timeIntervalSince(lastCheck) < 600 { return }
        await refresh()
    }

    func refresh() async {
        lastCheck = Date()
        latestCheck += 1
        let ticket = latestCheck
        let user = sources.userId()

        async let ownerAnswer = sources.isOwner()
        async let banAnswer = sources.ban()
        let owner = await ownerAnswer
        let ban = await banAnswer
        // A check that a newer one overtook, or that began for another dancer, says nothing about the one on screen.
        guard ticket == latestCheck, user == sources.userId() else { return }

        // An answer the server could not give leaves the last one in place, but only for the same dancer.
        let sameDancer = checkedUserId == user
        checkedUserId = user
        if let owner {
            isAppOwner = owner
        } else if !sameDancer {
            isAppOwner = false
        }
        if let ban {
            isAccountBanned = ban.isBanned
            banReason = ban.reason
        } else if !sameDancer {
            isAccountBanned = false
            banReason = ""
        }
        // The owner is never blocked.
        if isAppOwner { isAccountBanned = false }
    }

    // MARK: - The real answers
    fileprivate static func fetchIsAppOwner() async -> Bool? {
        guard AuthManager.shared.currentUser != nil else { return false }
        do {
            let isOwner: Bool = try await SupabaseConfig.client.rpc("is_app_owner").execute().value
            return isOwner
        } catch {
            Logger.general.notice("is_app_owner check failed: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    fileprivate static func fetchBanAnswer() async -> BanAnswer? {
        guard let userUUID = AuthManager.shared.currentUser?.id else { return nil }
        do {
            struct ProfileStatusDTO: Decodable {
                let account_status: String?
                let ban_reason: String?
            }

            let res: ProfileStatusDTO = try await SupabaseConfig.client
                .from("profiles")
                .select("account_status, ban_reason")
                .eq("id", value: userUUID)
                .single()
                .execute()
                .value

            if let status = res.account_status, status == "banned" || status == "suspended" {
                return BanAnswer(isBanned: true, reason: res.ban_reason ?? String(localized: "Porušenie pravidiel komunity a Podmienok používania aplikácie."))
            }
            return BanAnswer(isBanned: false, reason: "")
        } catch {
            // Offline, or the column is not there yet: no answer
            return nil
        }
    }
}
