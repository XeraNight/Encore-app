import Foundation
import Supabase

// MARK: - Admin Actions (exclusively for the app owner)
/// What the owner console can do to other accounts. Every action is checked on the server again (the RPC functions test
/// `is_app_owner()`); the `isAppOwner` guard here only keeps anybody else from sending the request at all.
extension SubscriptionManager {
    /// Zablokovať alebo odblokovať používateľský účet (cez RPC funkciu majiteľa)
    public func setAccountBanStatusAsOwner(
        targetUserId: UUID,
        isBanned: Bool,
        reason: String
    ) async throws {
        guard isAppOwner else {
            throw NSError(domain: "EncoreAdmin", code: 403, userInfo: [NSLocalizedDescriptionKey: "Nemáš oprávnenie majiteľa aplikácie."])
        }
        let client = SupabaseConfig.client

        struct BanParams: Encodable {
            let p_user: UUID
            let p_banned: Bool
            let p_reason: String?
        }
        struct BanResponse: Decodable {
            let success: Bool
            let error_code: String?
            let message: String?
        }

        let res: BanResponse = try await client
            .rpc("admin_set_account_status", params: BanParams(
                p_user: targetUserId,
                p_banned: isBanned,
                p_reason: isBanned ? reason : nil
            ))
            .execute()
            .value

        if !res.success {
            throw NSError(domain: "EncoreAdmin", code: 400, userInfo: [NSLocalizedDescriptionKey: res.message ?? "Zmena stavu účtu zlyhala."])
        }
    }
}
