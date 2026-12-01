import Foundation

/// The language the app is showing: "sk", or "en" on every other iPhone. The server is told, so its messages and
/// e-mails come in the same one.
nonisolated enum AppLanguage {
    static var current: String { Bundle.main.preferredLocalizations.first == "sk" ? "sk" : "en" }
    static var isSlovak: Bool { current == "sk" }
}
