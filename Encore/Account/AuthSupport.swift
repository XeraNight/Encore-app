import AuthenticationServices
import Foundation
import Supabase
import UIKit

// MARK: - Feature flags
enum AuthFeatureFlags {
    /// Sign in with Apple: capability in Encore.entitlements, Apple provider in Supabase (Client ID
    /// com.jakub.encore), token revocation in supabase/functions/delete-account.
    static let appleSignInEnabled = true
}

// MARK: - The name Sign in with Apple sends once
/// Apple sends the person's name only the first time they allow the app. If the sign-in that follows fails (no signal, a
/// server hiccup), the retry brings no name and it would be lost for good, so the name waits here, per Apple user, until a
/// sign-in has worked.
enum PendingAppleName {
    private static func key(_ appleUser: String) -> String { "encore_pending_apple_name_\(appleUser)" }

    /// The name to sign in with: the one Apple just sent (kept until the sign-in works), or else the one kept from an
    /// attempt that failed.
    static func resolve(sent: String?, appleUser: String, defaults: UserDefaults = .standard) -> String? {
        if let sent, !sent.isEmpty {
            defaults.set(sent, forKey: key(appleUser))
            return sent
        }
        return defaults.string(forKey: key(appleUser))
    }

    /// The sign-in worked and the name is saved with the profile.
    static func forget(appleUser: String, defaults: UserDefaults = .standard) {
        defaults.removeObject(forKey: key(appleUser))
    }
}

// MARK: - Password rules
/// Mirrors the server rule (Dashboard: minimum 8 characters) so users get an instant, clear message.
/// Length matters more than special characters, so there is no "must contain a symbol" rule.
enum PasswordPolicy {
    static let minLength = 8
    static let maxLength = 128

    private static let commonPasswords: Set<String> = [
        "12345678", "123456789", "1234567890", "11111111", "00000000", "password", "password1",
        "password123", "qwertyui", "qwerty123", "iloveyou", "abcd1234", "abc12345", "letmein1",
        "encore123", "dance1234", "admin123", "welcome1"
    ]

    /// Returns a Slovak message describing the problem, or nil when the password is acceptable.
    static func issue(for password: String, email: String = "") -> String? {
        if password.count < minLength { return String(localized: "Heslo musí mať aspoň \(minLength) znakov.") }
        if password.count > maxLength { return String(localized: "Heslo môže mať najviac \(maxLength) znakov.") }
        if Set(password).count == 1 { return String(localized: "Heslo nemôže byť len opakovaný znak.") }
        if commonPasswords.contains(password.lowercased()) { return String(localized: "Toto heslo je príliš časté. Zvoľ iné.") }
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !cleanEmail.isEmpty, password.lowercased() == cleanEmail {
            return String(localized: "Heslo nesmie byť rovnaké ako e-mail.")
        }
        return nil
    }

    /// 0 (empty) … 4 (strong), for a small strength bar. Guidance only, not a gate.
    static func strength(of password: String) -> Int {
        guard !password.isEmpty else { return 0 }
        var score = 0
        if password.count >= minLength { score += 1 }
        if password.count >= 12 { score += 1 }
        let hasLetters = password.rangeOfCharacter(from: .letters) != nil
        let hasDigits = password.rangeOfCharacter(from: .decimalDigits) != nil
        let hasMixedCase = password.rangeOfCharacter(from: .lowercaseLetters) != nil
            && password.rangeOfCharacter(from: .uppercaseLetters) != nil
        let hasSymbols = password.rangeOfCharacter(from: CharacterSet.alphanumerics.inverted) != nil
        if hasLetters && hasDigits { score += 1 }
        if hasMixedCase || hasSymbols { score += 1 }
        if issue(for: password) != nil { return min(score, 1) }
        return min(score, 4)
    }
}

// MARK: - E-mail codes
/// Codes in the sign-up and password e-mails have exactly 8 digits. Must match Supabase
/// Authentication → Sign In / Providers → Email → Email OTP Length (8). The real protection is on the
/// server: 100 million combinations, 10 minutes of validity, limited attempts.
enum EmailCodePolicy {
    static let length = 8

    static func isComplete(_ code: String) -> Bool { code.count == length }
}

// MARK: - E-mail and name checks
enum EmailValidator {
    private static let pattern = #"^[^\s@]+@[^\s@]+\.[^\s@]{2,}$"#

    static func isValid(_ email: String) -> Bool {
        let clean = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean.count <= 254 else { return false }
        return clean.range(of: pattern, options: .regularExpression) != nil
    }
}

enum NameRules {
    static let maxLength = 60
}

// MARK: - Apple re-authorization (account deletion, adding Apple to an account)
/// Asks Apple again. Deleting an Apple-linked account needs a fresh authorization code, so the server can revoke the
/// user's Apple tokens (App Review 5.1.1(v)); adding Apple to an account needs a fresh identity token with a nonce.
/// Returns nil when the user cancels.
final class AppleReauthorization: NSObject, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
    private let anchor: ASPresentationAnchor
    private var continuation: CheckedContinuation<ASAuthorizationAppleIDCredential?, Never>?

    private init(anchor: ASPresentationAnchor) {
        self.anchor = anchor
    }

    static func authorizationCode() async -> String? {
        await credential(nonce: nil)?.authorizationCode.flatMap { String(data: $0, encoding: .utf8) }
    }

    /// `hashedNonce` is the SHA-256 of the nonce the server gets with the token.
    static func identityToken(hashedNonce: String) async -> String? {
        await credential(nonce: hashedNonce)?.identityToken.flatMap { String(data: $0, encoding: .utf8) }
    }

    /// Nil also when no window is on screen: Apple's sheet would have nothing to appear over.
    private static func credential(nonce: String?) async -> ASAuthorizationAppleIDCredential? {
        guard let window = UIViewController.topMost()?.view.window else { return nil }
        return await AppleReauthorization(anchor: window).run(nonce: nonce)
    }

    private func run(nonce: String?) async -> ASAuthorizationAppleIDCredential? {
        await withCheckedContinuation { continuation in
            self.continuation = continuation
            let request = ASAuthorizationAppleIDProvider().createRequest()
            request.requestedScopes = []
            request.nonce = nonce
            let controller = ASAuthorizationController(authorizationRequests: [request])
            controller.delegate = self
            controller.presentationContextProvider = self
            controller.performRequests()
        }
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        finish(authorization.credential as? ASAuthorizationAppleIDCredential)
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        finish(nil)
    }

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        anchor
    }

    private func finish(_ credential: ASAuthorizationAppleIDCredential?) {
        continuation?.resume(returning: credential)
        continuation = nil
    }
}

// MARK: - Presenting from the right view controller
extension UIViewController {
    /// The view controller currently on top, so Google Sign-In still appears when the login
    /// screen itself is presented as a sheet.
    @MainActor
    static func topMost() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
            ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        var top = scene?.windows.first(where: { $0.isKeyWindow })?.rootViewController
        while let presented = top?.presentedViewController, !presented.isBeingDismissed {
            top = presented
        }
        return top
    }
}

// MARK: - Error translation
/// Turns SDK and network errors into Slovak messages. It looks at error codes and `URLError`
/// codes, never at the English text, so it works the same on a Slovak or English iPhone.
enum AuthErrorMapper {
    /// Also used when sign-up returns a user without identities (Supabase's way of saying "already registered").
    static let accountExists = String(localized: "Účet s týmto e-mailom už existuje. Prihlás sa alebo si obnov heslo. Ak účet vznikol cez Google, použi Pokračovať cez Google.")

    static func message(for error: Error, fallback: String) -> String {
        if let network = networkMessage(for: error) { return network }

        if let authError = error as? AuthError {
            switch authError {
            case .weakPassword:
                return String(localized: "Heslo je príliš slabé alebo sa objavilo v uniknutých databázach. Zvoľ iné.")
            case .sessionMissing:
                return String(localized: "Prihlásenie vypršalo. Prihlás sa prosím znova.")
            case .pkceGrantCodeExchange, .implicitGrantRedirect:
                return String(localized: "Odkaz sa nepodarilo spracovať. Otvor ho na tom istom iPhone, z ktorého bol vyžiadaný, alebo použi kód z e-mailu.")
            case .api(let apiMessage, let code, _, let response):
                if let mapped = message(forCode: code) { return mapped }
                // The server could not send the confirmation / recovery e-mail (SMTP problem).
                let lower = apiMessage.lowercased()
                if response.statusCode >= 500, lower.contains("email") || lower.contains("smtp") {
                    return String(localized: "Nepodarilo sa odoslať e-mail s kódom. Skús to o chvíľu alebo napíš na podporu.")
                }
                if response.statusCode == 429 {
                    return String(localized: "Príliš veľa pokusov za krátky čas. Počkaj chvíľu a skús to znova.")
                }
                if response.statusCode >= 500 {
                    return String(localized: "Server má momentálne problém. Skús to o chvíľu.")
                }
            default:
                if let mapped = message(forCode: authError.errorCode) { return mapped }
            }
        }

        return String(localized: "\(fallback). Skús to prosím znova.")
    }

    static func message(forCode code: ErrorCode) -> String? {
        switch code {
        case .invalidCredentials:
            return String(localized: "E-mail alebo heslo nie je správne. Ak máš účet cez Google, použi Pokračovať cez Google.")
        case .emailNotConfirmed:
            return String(localized: "E-mail ešte nie je potvrdený. Zadaj kód z e-mailu alebo si vyžiadaj nový.")
        case .userAlreadyExists, .emailExists:
            return AuthErrorMapper.accountExists
        case .weakPassword:
            return String(localized: "Heslo je príliš slabé alebo sa objavilo v uniknutých databázach. Zvoľ iné.")
        case .samePassword:
            return String(localized: "Nové heslo musí byť iné ako súčasné.")
        case .otpExpired:
            return String(localized: "Kód je nesprávny alebo už vypršal. Skontroluj ho alebo si vyžiadaj nový.")
        case .overEmailSendRateLimit:
            return String(localized: "E-mail sme ti už nedávno poslali. Počkaj chvíľu a skús to znova.")
        case .overRequestRateLimit:
            return String(localized: "Príliš veľa pokusov za krátky čas. Počkaj chvíľu a skús to znova.")
        case .userBanned:
            return String(localized: "Tento účet bol zablokovaný. Napíš na podporu.")
        case .signupDisabled, .emailProviderDisabled:
            return String(localized: "Registrácia e-mailom momentálne nie je dostupná.")
        case .validationFailed:
            return String(localized: "Skontroluj zadané údaje.")
        case .flowStateExpired, .flowStateNotFound:
            return String(localized: "Odkaz už nie je platný. Vyžiadaj si nový alebo použi kód z e-mailu.")
        case .reauthenticationNeeded, .reauthenticationNotValid:
            return String(localized: "Pre túto zmenu sa najprv znova prihlás.")
        case .captchaFailed:
            return String(localized: "Overenie, že nie si robot, zlyhalo. Skús to znova.")
        case .userNotFound:
            return String(localized: "Účet sa nenašiel.")
        default:
            return nil
        }
    }

    private static func networkMessage(for error: Error) -> String? {
        let ns = error as NSError
        guard ns.domain == NSURLErrorDomain else { return nil }
        switch ns.code {
        case NSURLErrorNotConnectedToInternet, NSURLErrorDataNotAllowed, NSURLErrorInternationalRoamingOff:
            return String(localized: "Zariadenie nie je pripojené na internet. Skontroluj pripojenie a skús to znova.")
        case NSURLErrorTimedOut:
            return String(localized: "Server neodpovedá. Skús to o chvíľu.")
        case NSURLErrorNetworkConnectionLost, NSURLErrorCannotConnectToHost, NSURLErrorCannotFindHost,
             NSURLErrorDNSLookupFailed:
            return String(localized: "Nepodarilo sa spojiť so serverom. Skontroluj pripojenie.")
        case NSURLErrorSecureConnectionFailed, NSURLErrorServerCertificateUntrusted,
             NSURLErrorServerCertificateHasBadDate, NSURLErrorServerCertificateNotYetValid,
             NSURLErrorServerCertificateHasUnknownRoot:
            return String(localized: "Zabezpečené spojenie zlyhalo. Skontroluj dátum a čas v iPhone alebo skús inú sieť (Wi-Fi s prihlásením v hoteli či hale to často blokuje).")
        default:
            return String(localized: "Problém so sieťou. Skús to o chvíľu.")
        }
    }
}
