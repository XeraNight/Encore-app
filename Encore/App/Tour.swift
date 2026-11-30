import Foundation
import Observation

/// A control the guide can point at; the view reports where it is with `.tourTarget(_:)`.
enum TourTarget: Hashable {
    case homeCapture, homeModes, homeField, homeLogo
    case routinesNew, canvasAddFigure
    case calendarMode, calendarAdd
    case profileCompetitions, profileAppearance, profileTools
}

struct TourStep: Equatable {
    var target: TourTarget? = nil
    /// The one control that can still be tapped while the step is shown; everything else but the card waits.
    var tappable: TourTarget? = nil
    /// The step ends when the dancer taps the control itself, so the card has no "Ďalej".
    var waitsForTap = false
    /// The canvas shows its own cards: it can open inside a sheet, where the tabs' overlay would be underneath.
    var isOnCanvas = false
    let title: String
    let text: String
}

/// The guided tours, one per part of the app. Each shows once per account; Profil → Tipy starts them again.
enum Tour: String, CaseIterable {
    case home, routines, canvas, calendar, profile

    var steps: [TourStep] {
        switch self {
        case .home:
            return [
                TourStep(target: .homeField, title: String(localized: "Sem patrí tréning"),
                         text: String(localized: "Napíš sem, čo ti povedal tréner. Všetko ostane v Denníku.")),
                TourStep(target: .homeCapture, tappable: .homeModes, title: String(localized: "Tri spôsoby, ako to zachytiť"),
                         text: String(localized: "Ťukni na ktorýkoľvek a pozri sa, nič sa neuloží.")),
                TourStep(target: .homeLogo, title: String(localized: "Rýchle akcie"),
                         text: String(localized: "Logo otvorí novú zostavu, kalendár súťaží, metronóm a výsledky.")),
            ]
        case .routines:
            return [TourStep(target: .routinesNew, title: String(localized: "Zostava pre každý tanec"),
                             text: String(localized: "Tu založíš zostavu a poskladáš ju priamo na parkete."))]
        case .canvas:
            // The one live moment: the dancer taps the real button.
            return [TourStep(target: .canvasAddFigure, tappable: .canvasAddFigure, waitsForTap: true, isOnCanvas: true,
                             title: String(localized: "Teraz ty"), text: String(localized: "Ťukni na + Figúra."))]
        case .calendar:
            return [
                TourStep(target: .calendarAdd, title: String(localized: "Tréningy a súťaže"),
                         text: String(localized: "Pridáš tréning, lekciu alebo súťaž.")),
                TourStep(target: .calendarMode, title: String(localized: "Týždenný režim"),
                         text: String(localized: "V Režime raz zadáš, kedy trénuješ, a appka ti to pripomenie.")),
            ]
        case .profile:
            return [TourStep(target: .profileCompetitions, title: String(localized: "Tvoje súťaže z KSIS"),
                             text: String(localized: "Nájdi sa v KSIS a uvidíš triedu, body aj krížiky."))]
        }
    }
}

/// Where a Plus or Premium feature lives, for "Ukáž mi".
enum FeaturePlace {
    case unlimitedRoutines, topThree, season, trends, competitionDay, appearance, lessonSplit, videoCompare, figureTimeline

    /// 0 Domov, 1 Zostavy, 2 Kalendár, 3 Profil.
    var tab: Int {
        switch self {
        case .unlimitedRoutines, .figureTimeline: return 1
        case .topThree, .trends, .competitionDay: return 2
        case .season, .appearance, .lessonSplit, .videoCompare: return 3
        }
    }

    func step(title: String) -> TourStep {
        let (target, text): (TourTarget?, String) = switch self {
        case .unlimitedRoutines: (.routinesNew, String(localized: "Viac zostáv na každý tanec: ťukni na + Nová."))
        case .figureTimeline: (nil, String(localized: "Otvor figúru na plátne, časová os je v jej detaile."))
        case .topThree: (nil, String(localized: "Po tréningu ťukni v Kalendári na Zapísať reflexiu a zapíš 3 korekcie."))
        case .trends: (nil, String(localized: "Pod kalendárom ťukni na Vývoj za mesiac a sezónu."))
        case .competitionDay: (nil, String(localized: "V deň súťaže sa pod kalendárom ukáže Súťažný deň s tvojimi Top 3."))
        case .season: (.profileCompetitions, String(localized: "Otvor Súťaže a body a svoj pár, grafy sezóny sú tam."))
        case .appearance: (.profileAppearance, String(localized: "Ikony appky, motív lístka a rámik profilovky."))
        case .lessonSplit: (.profileTools, String(localized: "V Nástrojoch rozdelíš video z lekcie na figúry."))
        case .videoCompare: (.profileTools, String(localized: "V Nástrojoch otvor Porovnanie videí."))
        }
        return TourStep(target: target, title: title, text: text)
    }
}

/// Which card is on screen and what this account has already seen. Kept on the iPhone only: no server calls.
@MainActor @Observable
final class TourGuide {
    /// Where each control last reported itself, in screen coordinates.
    var frames: [TourTarget: CGRect] = [:]
    private(set) var steps: [TourStep] = []
    private(set) var index = 0
    /// Grows with each "Spustiť sprievodcu znova", so the tabs can go Home.
    private(set) var replays = 0
    /// The dancer came for something quick (a Lock Screen button): nothing shows by itself until the next launch.
    @ObservationIgnored private(set) var isOnHold = false

    @ObservationIgnored private var tour: Tour?
    @ObservationIgnored private var isWaitingForFigure = false
    @ObservationIgnored private var account: UUID?
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var step: TourStep? { steps.indices.contains(index) ? steps[index] : nil }

    /// Nothing shows until the account is known; another account has its own memory.
    func use(account: UUID?) {
        guard account != self.account else { return }
        cancel()
        self.account = account
    }

    func hasSeen(_ tour: Tour) -> Bool { seen.contains(tour.rawValue) }

    /// Shows the tour if this account has not seen it and nothing else is on screen.
    func start(_ tour: Tour) {
        guard step == nil, account != nil, !isOnHold, !hasSeen(tour) else { return }
        self.tour = tour
        index = 0
        steps = tour.steps
    }

    /// One card outside the tours (after "Ukáž mi"); nothing is remembered.
    func point(_ step: TourStep) {
        tour = nil
        index = 0
        steps = [step]
    }

    func next() {
        if index + 1 < steps.count { index += 1 } else { finish() }
    }

    /// "Preskočiť": this tour does not come back.
    func skip() { finish() }

    /// The tab or screen went away mid-way: the tour comes back next time.
    func cancel() {
        isWaitingForFigure = false
        close()
    }

    func didTap(_ target: TourTarget) {
        guard let step, step.waitsForTap, step.target == target else { return }
        let wasCanvas = tour == .canvas
        finish()
        isWaitingForFigure = wasCanvas
    }

    /// The first figure after the canvas tour: one card to mark the moment.
    func firstFigurePlaced() {
        guard isWaitingForFigure else { return }
        isWaitingForFigure = false
        point(TourStep(isOnCanvas: true, title: String(localized: "Prvá figúra je na parkete"),
                       text: String(localized: "Ďalšie pridáš rovnako. Potiahnutím ich presunieš.")))
    }

    func holdOff() {
        cancel()
        isOnHold = true
    }

    /// All tours again. What was already unlocked is not announced twice, unless asked for (the owner, who tests it).
    func replay(unlockedToo: Bool = false) {
        defaults.set(unlockedToo ? [] : seen.filter { $0.hasPrefix(Self.unlockedPrefix) }, forKey: key)
        cancel()
        isOnHold = false
        replays += 1
    }

    // MARK: Unlocked plan
    func shouldShowUnlocked(_ tier: SubscriptionTier) -> Bool {
        account != nil && !isOnHold && tier >= .plus && !seen.contains(Self.unlockedPrefix + tier.rawValue)
    }

    var hasSeenPlusUnlocked: Bool { seen.contains(Self.unlockedPrefix + SubscriptionTier.plus.rawValue) }

    func markUnlockedShown(_ tier: SubscriptionTier) {
        remember(Self.unlockedPrefix + tier.rawValue)
    }

    // MARK: Memory
    private static let unlockedPrefix = "unlocked."
    private var key: String { "encore.tours.seen.\(account?.uuidString ?? "none")" }
    private var seen: [String] { defaults.stringArray(forKey: key) ?? [] }

    private func remember(_ value: String) {
        if !seen.contains(value) { defaults.set(seen + [value], forKey: key) }
    }

    private func finish() {
        if let tour { remember(tour.rawValue) }
        close()
    }

    private func close() {
        tour = nil
        steps = []
        index = 0
    }
}
