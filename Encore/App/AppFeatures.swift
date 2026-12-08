import Foundation

// MARK: - Features held back for a later version
/// Switches in code, never from the server: Apple does not allow hidden features that turn on without review
/// (App Review 2.3.1). Turning one on means a new version that goes through review. The code, the database
/// tables and the server functions behind them stay as they are. See `docs/V1_REMAINING_WORK.md`.
nonisolated enum AppFeatures {
    /// Paying for Plus and Premium: the App Store purchase, the paywall and the locks of a plan. While it is off the app is
    /// free for everyone: every plan feature is open and nobody is asked, in the App Store or on the server, which plan they
    /// have. The owner flag and the ban still come from the server.
    static let paidPlans = false
    /// Coach role, students, lessons ("čo sme robili naposledy"), coach notes on figures and guest coach keys.
    static let coachTools = false
    /// Sharing figure videos with partner and coach (720p copy on Cloudflare R2). Videos stay in Fotky.
    static let sharedVideos = false
    /// Routines shared with the partner: both edit them, live on the canvas (Supabase Realtime). Held back until it
    /// works across iPhone and Android; until then every routine is the user's own and nothing connects live.
    static let partnerRoutines = false
}
