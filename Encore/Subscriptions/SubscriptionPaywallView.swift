import SwiftUI
import StoreKit

/// What the action area shows for the plan the dancer picked: decided by the product, not by the plan level, so a monthly
/// subscriber can switch to annual.
enum PaywallAction: Equatable {
    case owner       // the owner has everything
    case alreadyHave // this very product is the dancer's subscription
    case buy
}

// MARK: - Plans (Plus, Premium)
/// The paywall promises only what works today (App Review 2.3.1 and 3.1.2, docs/V1_PAYWALL_FEATURES_PLAN.md).
/// A feature gets a row here when it is finished, never before. Prices come from the App Store.
public struct SubscriptionPaywallView: View {
    @ObservedObject private var subscriptionManager = SubscriptionManager.shared
    @Environment(\.dismiss) private var dismiss

    @State private var isAnnual = true
    @State private var selectedTier: SubscriptionTier
    @State private var errorMessage: String?
    /// A neutral answer (waiting for approval, nothing to restore), shown under the button.
    @State private var notice: String?
    @State private var isRestoring = false
    /// Each link opens its own part of the legal sheet: the terms, or the privacy policy (App Review 3.1.2).
    @State private var legalTab: LegalComplianceView.LegalTab?
    @State private var choiceTaps = 0

    public init(initialTier: SubscriptionTier = .plus) {
        _selectedTier = State(initialValue: initialTier == .free ? .plus : initialTier)
    }

    static func action(isOwner: Bool, activeProductID: String?, selectedProductID: String?) -> PaywallAction {
        if isOwner { return .owner }
        if let selectedProductID, selectedProductID == activeProductID { return .alreadyHave }
        return .buy
    }

    struct Feature: Identifiable {
        let icon: String
        let title: String
        let detail: String
        /// Where it lives, for "Ukáž mi" after unlocking.
        var place: FeaturePlace? = nil
        var id: String { title }
    }

    /// What each plan adds. Keep in step with the code that gates it.
    static func features(for tier: SubscriptionTier) -> [Feature] {
        // Features held back in `AppFeatures` are not offered.
        let coach = AppFeatures.coachTools
        let videos = AppFeatures.sharedVideos
        switch tier {
        case .plus:
            return [
                Feature(icon: "square.stack.3d.up.fill", title: String(localized: "Neobmedzené zostavy"),
                        detail: String(localized: "Viac zostáv na každý tanec. Free má jednu."), place: .unlimitedRoutines),
                Feature(icon: "target", title: String(localized: "Top 3 priority po lekcii"),
                        detail: String(localized: "Tri hlavné korekcie trénera pre každý tanec. Máš ich na Domove, kým ich nezvládneš."), place: .topThree),
                Feature(icon: "chart.bar.xaxis", title: String(localized: "Moja sezóna"),
                        detail: String(localized: "Z tvojich výsledkov v KSIS: v ktorom tanci dostávaš najmenej krížikov, finále a vývoj počas sezóny."), place: .season),
                Feature(icon: "chart.bar.fill", title: String(localized: "Vývoj tréningov"),
                        detail: String(localized: "Hodiny po týždňoch, mesiace sezóny, tance, ktoré riešiš najviac, a zvládnuté priority."), place: .trends),
                Feature(icon: "list.number", title: String(localized: "Súťažný deň"),
                        detail: String(localized: "Tance v poradí a pri každom tvoje Top 3 od trénera. Pred kolom si ich prečítaš za 10 sekúnd."), place: .competitionDay),
                Feature(icon: "paintpalette.fill", title: String(localized: "Vzhľad"),
                        detail: String(localized: "Ikony appky, motívy lístka v Encore aj v Apple Peňaženke a rámiky profilovky."), place: .appearance),
                Feature(icon: "scissors", title: String(localized: "Strih lekcie na figúry"),
                        detail: String(localized: "Hodinové video z lekcie rozdelíš na figúry a uložíš ich k zostave."), place: .lessonSplit),
                coach ? Feature(icon: "key.fill", title: String(localized: "Kľúče pre hosťujúcich trénerov"),
                                detail: String(localized: "Požičaj zostavu viacerým trénerom naraz a až na 30 dní. Free má jeden kľúč na 7 dní.")) : nil,
                videos ? Feature(icon: "icloud.and.arrow.up.fill", title: String(localized: "10 GB na zdieľané videá"),
                                 detail: String(localized: "Pre partnera a trénera. Free má 1 GB.")) : nil,
            ].compactMap { $0 }
        case .premium:
            return [
                Feature(icon: "checkmark.seal.fill", title: String(localized: "Všetko z Plus"),
                        detail: coach ? String(localized: "Zostavy, Top 3 priority, kľúče pre trénerov a ďalšie.") : String(localized: "Neobmedzené zostavy, Top 3 priority a strih lekcie.")),
                Feature(icon: "square.on.square", title: String(localized: "Porovnanie so vzorom"),
                        detail: String(localized: "Vzor priesvitne cez tvoje video, olovnica, sklon ramien a korekcie uložené k figúre."), place: .videoCompare),
                Feature(icon: "clock.arrow.circlepath", title: String(localized: "Časová os figúry"),
                        detail: String(localized: "Všetky zábery figúry podľa dátumu. Prvý a posledný vedľa seba jedným ťuknutím."), place: .figureTimeline),
                coach ? Feature(icon: "clock.arrow.circlepath", title: String(localized: "Pre trénerov: čo sme robili naposledy"),
                                detail: String(localized: "Pri každom zverencovi zápis z poslednej lekcie. Vidíš ho len ty.")) : nil,
                videos ? Feature(icon: "icloud.and.arrow.up.fill", title: String(localized: "50 GB na zdieľané videá"),
                                 detail: String(localized: "Pre partnera a trénera.")) : nil,
            ].compactMap { $0 }
        case .free:
            return []
        }
    }

    public var body: some View {
        NavigationStack {
            ZStack {
                EllegancePageBackground()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 22) {
                        header
                        billingPicker
                        HStack(spacing: 12) {
                            tierCard(.plus)
                            tierCard(.premium)
                        }
                        featuresCard
                        purchaseSection
                        footer
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 40)
                }
                .softTopEdge()
            }
            .navigationTitle("Členstvo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(Color.textSecondary)
                    }
                    .accessibilityLabel("Zavrieť")
                }
            }
            .sheet(item: $legalTab) { LegalComplianceView(initialTab: $0) }
            .sensoryFeedback(.selection, trigger: choiceTaps)
            .task {
                AnalyticsManager.shared.paywallViewed(source: "paywall_modal", initialTier: selectedTier.rawValue)
                await subscriptionManager.loadProducts()
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: Header
    private var header: some View {
        VStack(spacing: 10) {
            Image(systemName: selectedTier.iconName)
                .font(.system(size: 40, weight: .semibold))
                .foregroundStyle(LinearGradient(colors: [Color.gold300, Color.gold500], startPoint: .topLeading, endPoint: .bottomTrailing))
                .contentTransition(.symbolEffect(.replace))
                .shadow(color: Color.gold500.opacity(0.45), radius: 12, y: 4)
            Text("Viac času na tanec")
                .font(.system(.title2, design: .rounded).weight(.heavy))
                .foregroundColor(.white)
            Text(AppFeatures.coachTools
                 ? "Free ti ostane navždy: poznámky, plátno, výsledky z KSIS a kľúč pre hosťujúceho trénera. Plus a Premium pridávajú pohodlie a analýzu."
                 : "Free ti ostane navždy: poznámky, plátno a výsledky z KSIS. Plus a Premium pridávajú pohodlie a analýzu.")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.7))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Billing
    private var billingPicker: some View {
        HStack(spacing: 4) {
            billingOption(String(localized: "Mesačne"), annual: false)
            billingOption(savingsText.map { String(localized: "Ročne · \($0)") } ?? String(localized: "Ročne"), annual: true)
        }
        .padding(4)
        .homeCard(cornerRadius: 16)
    }

    private func billingOption(_ title: String, annual: Bool) -> some View {
        let isOn = isAnnual == annual
        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { isAnnual = annual }
            choiceTaps += 1
        } label: {
            Text(title)
                .font(.subheadline.weight(.bold))
                .foregroundColor(isOn ? Color.obsidian900 : .white.opacity(0.75))
                .frame(maxWidth: .infinity, minHeight: 40)
                .background(isOn ? AnyShapeStyle(Color.gold400) : AnyShapeStyle(Color.clear), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    // MARK: Tiers
    private func tierCard(_ tier: SubscriptionTier) -> some View {
        let isSelected = selectedTier == tier
        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { selectedTier = tier }
            choiceTaps += 1
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: tier.iconName)
                        .font(.headline)
                        .frame(width: 26, height: 22, alignment: .leading)
                        .foregroundColor(isSelected ? Color.gold400 : .white.opacity(0.6))
                    Spacer()
                    if subscriptionManager.currentTier == tier {
                        Text("TVOJ PLÁN")
                            .font(.system(.caption2, design: .rounded).weight(.black))
                            .foregroundColor(Color.obsidian900)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.gold400, in: Capsule())
                    }
                }
                Text(tier.rawValue)
                    .font(.system(.title3, design: .rounded).weight(.heavy))
                    .foregroundColor(.white)
                Text(price(for: tier, annual: isAnnual))
                    .font(.system(.headline, design: .rounded).weight(.black))
                    .foregroundColor(Color.gold300)
                    .contentTransition(.numericText())
                Text(isAnnual ? (monthlyEquivalent(for: tier).map { "ročne · \($0) mesačne" } ?? "ročne") : "mesačne")
                    .font(.caption2)
                    .foregroundColor(Color.textSecondary)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .homeCard(cornerRadius: 18)
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(isSelected ? Color.gold400 : Color.clear, lineWidth: 1.8)
            )
            .shadow(color: isSelected ? Color.gold500.opacity(0.2) : .clear, radius: 10, y: 4)
        }
        .buttonStyle(.pressable(scale: 0.97))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var featuresCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HomeSectionHeader(title: String(localized: "ČO DOSTANEŠ S \(selectedTier.rawValue.uppercased())"), systemImage: "sparkles")
            ForEach(Self.features(for: selectedTier)) { feature in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: feature.icon)
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(Color.gold400)
                        .frame(width: 34, height: 34)
                        .background(Color.gold500.opacity(0.16), in: Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        Text(feature.title)
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(.white)
                        Text(feature.detail)
                            .font(.footnote)
                            .foregroundColor(.white.opacity(0.65))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .transition(.opacity)
            }
        }
        .padding(16)
        .homeCard(cornerRadius: 20)
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: selectedTier)
    }

    // MARK: Purchase
    @ViewBuilder
    private var purchaseSection: some View {
        VStack(spacing: 10) {
            switch Self.action(isOwner: subscriptionManager.isAppOwner,
                               activeProductID: subscriptionManager.activeProductID,
                               selectedProductID: product(for: selectedTier, annual: isAnnual)?.id) {
            case .owner:
                Label("Si majiteľ appky, máš všetko.", systemImage: "crown.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(Color.gold300)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .homeCard(cornerRadius: 16)
            case .alreadyHave:
                Label("Tento plán už máš", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(Color.syncEmerald)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .homeCard(cornerRadius: 16)
            case .buy:
                PrimarySheetButton(
                    title: String(localized: "Pokračovať s \(selectedTier.rawValue)"),
                    isLoading: subscriptionManager.isPurchasing,
                    isEnabled: true,
                    action: purchase
                )
            }

            if let notice {
                Text(notice)
                    .font(.footnote.weight(.medium))
                    .foregroundColor(Color.gold300)
                    .multilineTextAlignment(.center)
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(.footnote.weight(.medium))
                    .foregroundColor(Color.latinRed)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var footer: some View {
        VStack(spacing: 12) {
            Button(action: restore) {
                Group {
                    if isRestoring {
                        ProgressView().tint(Color.gold300)
                    } else {
                        Text("Obnoviť nákupy")
                    }
                }
                .font(.footnote.weight(.semibold))
                .foregroundColor(Color.gold300)
                .frame(minHeight: 44)
            }
            .disabled(isRestoring)

            Text("Predplatné sa obnovuje automaticky, kým ho nezrušíš aspoň 24 hodín pred koncom obdobia. Spravuješ ho v Nastaveniach iPhonu pod svojím Apple ID.")
                .font(.caption2)
                .foregroundColor(Color.textSecondary)
                .multilineTextAlignment(.center)

            HStack(spacing: 16) {
                Button("Podmienky používania") { legalTab = .terms }
                Text("·").foregroundColor(.white.opacity(0.3))
                Button("Ochrana súkromia") { legalTab = .privacy }
            }
            .font(.caption.weight(.medium))
            .foregroundColor(.white.opacity(0.65))
        }
    }

    // MARK: Prices from the App Store
    private func product(for tier: SubscriptionTier, annual: Bool) -> Product? {
        let id: String
        switch (tier, annual) {
        case (.plus, true): id = SubscriptionManager.ProductID.plusAnnual
        case (.plus, false): id = SubscriptionManager.ProductID.plusMonthly
        case (.premium, true): id = SubscriptionManager.ProductID.premiumAnnual
        case (.premium, false): id = SubscriptionManager.ProductID.premiumMonthly
        case (.free, _): return nil
        }
        return subscriptionManager.availableProducts.first { $0.id == id }
    }

    /// Always the App Store's price in the viewer's own currency; until it answers, "…" (a price typed into the app
    /// would show euros to someone who pays in dollars).
    private func price(for tier: SubscriptionTier, annual: Bool) -> String {
        product(for: tier, annual: annual)?.displayPrice ?? "…"
    }

    /// "4,17 €" for the annual price spread over twelve months; nil until the App Store answers.
    private func monthlyEquivalent(for tier: SubscriptionTier) -> String? {
        guard let annual = product(for: tier, annual: true) else { return nil }
        return (annual.price / 12).formatted(annual.priceFormatStyle)
    }

    /// "−30 %" for the selected plan; nil until the App Store answers.
    private var savingsText: String? {
        guard let monthly = product(for: selectedTier, annual: false), let annual = product(for: selectedTier, annual: true),
              monthly.price > 0 else { return nil }
        let full = NSDecimalNumber(decimal: monthly.price * 12).doubleValue
        let saving = 1 - NSDecimalNumber(decimal: annual.price).doubleValue / full
        guard saving > 0.01 else { return nil }
        return "−\(Int((saving * 100).rounded())) %"
    }

    private func purchase() {
        errorMessage = nil
        notice = nil
        guard let product = product(for: selectedTier, annual: isAnnual) else {
            errorMessage = String(localized: "Predplatné sa práve nedá načítať z App Store. Skús to o chvíľu.")
            return
        }
        AnalyticsManager.shared.subscriptionUpgradeInitiated(tier: selectedTier.rawValue, isAnnual: isAnnual)
        Task {
            do {
                switch try await subscriptionManager.purchase(product: product) {
                case .purchased:
                    AnalyticsManager.shared.subscriptionPurchased(tier: selectedTier.rawValue, isAnnual: isAnnual)
                    dismiss()
                case .pending:
                    notice = String(localized: "Nákup čaká na schválenie. Plán sa zapne hneď, ako ho schvália.")
                case .cancelled:
                    break
                }
            } catch {
                errorMessage = String(localized: "Nákup sa nepodaril: \(error.localizedDescription)")
            }
        }
    }

    private func restore() {
        errorMessage = nil
        notice = nil
        isRestoring = true
        Task {
            defer { isRestoring = false }
            switch await subscriptionManager.restorePurchases() {
            case .restored(let tier):
                notice = String(localized: "Nákupy sa obnovili. Máš plán \(tier.title).")
            case .nothingToRestore:
                notice = String(localized: "V tomto Apple ID sme nenašli žiadne predplatné.")
            case .failed:
                errorMessage = String(localized: "Obnovenie sa nepodarilo. Skús to znova.")
            case .cancelled:
                break
            }
        }
    }
}

#Preview("Členstvo") {
    SubscriptionPaywallView(initialTier: .premium)
        .previewWithSampleData()
}
