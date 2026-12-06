import SwiftUI
import SwiftData
import Supabase

// MARK: - Main Tab View (native Liquid Glass TabView)
struct MainTabView: View {

    // Tab index: 0 = Domov, 1 = Canvas, 2 = Kalendár, 3 = Profil
    @State private var selectedTab: Int = 0
    @ObservedObject private var authManager = AuthManager.shared
    @ObservedObject private var plannerRouter = PlannerRouter.shared
    @ObservedObject private var quickActions = QuickActionRouter.shared
    @ObservedObject private var profileStore = UserProfileStore.shared
    @ObservedObject private var friendManager = FriendManager.shared
    @State private var ksisBrowser: KSISBrowserTarget?
    @State private var showResults = false
    @State private var offerBiometricLogin = false
    @State private var showBirthYear = false
    @State private var guide = TourGuide()
    @State private var unlocked: UnlockedPlan?
    /// "Ukáž mi" was tapped: shown once the sheet is gone.
    @State private var featureToShow: SubscriptionPaywallView.Feature?
    @ObservedObject private var subscriptions = SubscriptionManager.shared

    private static let tabTours: [Tour] = [.home, .routines, .calendar, .profile]

    private struct UnlockedPlan: Identifiable {
        let tier: SubscriptionTier
        let features: [SubscriptionPaywallView.Feature]
        var id: String { tier.rawValue }
    }

    var body: some View {
        ZStack {
            // Root velvet stage background covering the whole screen without black bars
            EllegancePageBackground()

            TabView(selection: $selectedTab) {
                Tab("Domov", systemImage: "house.fill", value: 0) {
                    ContentView()
                }

                Tab("Zostavy", systemImage: "square.grid.2x2.fill", value: 1) {
                    CanvasRoutinesHubView()
                }

                Tab("Kalendár", systemImage: "calendar", value: 2) {
                    DancePlannerView()
                }

                Tab("Profil", systemImage: "person.crop.circle.fill", value: 3) {
                    ProfileView()
                }
            }
            .tint(Color.gold400)
            .figureMiniPlayer()
        }
        .overlay { SpotlightOverlay() }
        .environment(guide)
        // Once a tab is on screen and its controls have their places, and again whenever the way may have cleared.
        .task(id: guidanceTrigger) {
            try? await Task.sleep(for: .milliseconds(700))
            if !Task.isCancelled { showGuidance() }
        }
        .onChange(of: selectedTab) { guide.cancel() }
        .onChange(of: authManager.currentUser?.id, initial: true) { _, account in guide.use(account: account) }
        .onChange(of: guide.replays) { selectedTab = 0 }
        // The plan can change at any moment: bought, granted, or just read from the server.
        .task(id: subscriptions.currentTier) {
            try? await Task.sleep(for: .seconds(1.2))
            if !Task.isCancelled { showGuidance() }
        }
        .sheet(item: $unlocked, onDismiss: afterUnlocked) { plan in
            UnlockedPlanSheet(tier: plan.tier, features: plan.features) { feature in
                featureToShow = feature
                unlocked = nil
            }
            .onAppear { guide.markUnlockedShown(plan.tier) }
        }
        // Signed out: a figure video with sound must not play on.
        .onDisappear { FigureVideoPlayback.shared.stop() }
        // A tapped "Tréning skončil" notification: the Kalendár tab opens the reflection.
        .onChange(of: plannerRouter.pending, initial: true) { _, request in
            if request != nil { selectedTab = 2 }
        }
        // A Lock Screen button: camera, voice and text open on Home (it handles them), KSIS opens here.
        .onChange(of: quickActions.pending, initial: true) { _, action in
            guard let action else { return }
            switch action {
            case .ksis:
                quickActions.pending = nil
                if let url = QuickAction.ksisCalendarURL { ksisBrowser = KSISBrowserTarget(url: url, isPlain: true) }
            case .results:
                quickActions.pending = nil
                showResults = true
            case .video, .voice, .text:
                selectedTab = 0
            }
        }
        .fullScreenCover(item: $ksisBrowser) { KSISBrowserView(startURL: $0.url, isPlain: $0.isPlain) }
        .sheet(isPresented: $showResults) { NavigationStack { CompetitionTrackerView() } }
        .sheet(isPresented: $showBirthYear) { BirthYearSheet() }
        .alert("Prihlasovať sa cez \(authManager.biometryName)?", isPresented: $offerBiometricLogin) {
            Button("Zapnúť") {
                authManager.markBiometricOfferShown()
                Task { await authManager.setBiometricLogin(true) }
            }
            Button("Teraz nie", role: .cancel) { authManager.markBiometricOfferShown() }
        } message: {
            Text("Ostaneš prihlásený a appku odomkneš cez \(authManager.biometryName). Zmeniť to môžeš v Profile → Nastavenia.")
        }
        .onAppear {
            // Transparent Navigation Bar
            let navAppearance = UINavigationBarAppearance()
            navAppearance.configureWithTransparentBackground()
            navAppearance.backgroundColor = .clear
            navAppearance.shadowColor = .clear
            // Titles in SF Rounded like the Home headers (§1A), not serif.
            func rounded(_ size: CGFloat, _ weight: UIFont.Weight) -> UIFont {
                let base = UIFont.systemFont(ofSize: size, weight: weight)
                return base.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: size) } ?? base
            }
            navAppearance.titleTextAttributes = [
                .foregroundColor: UIColor.white,
                .font: rounded(17, .bold)
            ]
            navAppearance.largeTitleTextAttributes = [
                .foregroundColor: UIColor.white,
                .font: rounded(32, .heavy)
            ]
            UINavigationBar.appearance().standardAppearance = navAppearance
            UINavigationBar.appearance().scrollEdgeAppearance = navAppearance
            UINavigationBar.appearance().compactAppearance = navAppearance
            UINavigationBar.appearance().tintColor = UIColor(Color.gold500)
            UITextView.appearance().backgroundColor = .clear
        }
    }
}

extension MainTabView {
    /// Everything whose change can clear the way for the next question, the plan news or a tour.
    private var guidanceTrigger: String {
        let isInviteOrPasswordSheetUp = friendManager.showInviteSheet || friendManager.showDeferredInvitePrompt
            || authManager.showPasswordRecoverySheet
        let isBirthYearDue = profileStore.asksBirthYear && guide.step == nil
        return "\(selectedTab) \(offerBiometricLogin) \(showBirthYear) \(isBirthYearDue) "
            + "\(isInviteOrPasswordSheetUp) \(authManager.isAppLocked)"
    }

    /// One thing at a time, and never over what the dancer came for (a Lock Screen button, a notification or an open
    /// window): first the questions of a new account (Face ID, then the birth year), then the news of a new plan,
    /// otherwise the tab's tour.
    private func showGuidance() {
        guard quickActions.pending == nil, plannerRouter.pending == nil, ksisBrowser == nil, !showResults, unlocked == nil,
              !offerBiometricLogin, !showBirthYear, !authManager.isAppLocked,
              // A sheet opened anywhere: ours would close it, with what was typed in it.
              UIViewController.topMost()?.presentingViewController == nil else { return }
        if authManager.shouldOfferBiometricLogin {
            offerBiometricLogin = true
            return
        }
        // The profile may arrive in the middle of a tour: the question follows it.
        if profileStore.asksBirthYear, guide.step == nil {
            profileStore.birthYearQuestionShown()
            showBirthYear = true
            return
        }
        let tier = subscriptions.currentTier
        if guide.shouldShowUnlocked(tier) {
            guide.cancel()
            unlocked = UnlockedPlan(tier: tier, features: UnlockedPlanSheet.features(unlockedBy: tier, hadPlus: guide.hasSeenPlusUnlocked))
        } else {
            // Only over the tab's first screen: further in there is nothing to point at, and the tour waits.
            let tour = Self.tabTours[selectedTab]
            if let target = tour.steps.first?.target, guide.frames[target] != nil { guide.start(tour) }
        }
    }

    private func afterUnlocked() {
        if let feature = featureToShow {
            featureToShow = nil
            show(feature)
        } else {
            showGuidance()
        }
    }

    /// "Ukáž mi": the tab where the feature lives, then one card about it.
    private func show(_ feature: SubscriptionPaywallView.Feature) {
        guard let place = feature.place else { return }
        selectedTab = place.tab
        Task {
            // After the tab is on screen.
            try? await Task.sleep(for: .milliseconds(550))
            guide.point(place.step(title: feature.title))
        }
    }
}

// MARK: - Xcode Canvas Preview (Safe Static Container for Instant Live Preview)
#Preview("MainTabView - App Workspace & Dock") {
    let schema = Schema([
        Dance.self,
        FigureLibraryItem.self,
        Routine.self,
        CanvasNode.self,
        InstantNote.self,
        VideoMediaEntry.self,
        TrainingCadence.self,
        TrainingLogEntry.self,
        PlannedCompetition.self,
        PlannedSession.self,
        LessonPriority.self
    ])
    let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: schema, configurations: [config])
    
    return MainTabView()
        .modelContainer(container)
        .preferredColorScheme(.dark)
}



