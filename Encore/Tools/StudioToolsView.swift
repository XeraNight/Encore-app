import SwiftUI

// MARK: - Nástroje (opened from Profile)
/// Practice tools for every dancer, plus the student roster for coaches. Home style (BRAND_GUIDELINES §1A).
struct StudioToolsView: View {
    @ObservedObject private var profileStore = UserProfileStore.shared
    @ObservedObject private var subscriptionManager = SubscriptionManager.shared

    @State private var showCoachRoster = false
    @State private var showSeminarSplitter = false
    @State private var showDanceMirror = false
    @State private var showDanceMetronome = false
    @State private var showCompare = false
    /// The two videos picked for a comparison outside any routine.
    @State private var compareMine: String?
    @State private var compareReference: String?
    @State private var showPaywall = false

    /// Strih lekcie is part of Plus (docs/V1_PAYWALL_FEATURES_PLAN.md).
    private var hasPlus: Bool { subscriptionManager.currentTier >= .plus }

    private var showsCoachTools: Bool { AppFeatures.coachTools && (profileStore.isCoach || subscriptionManager.isAppOwner) }

    var body: some View {
        ZStack {
            EllegancePageBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header

                    if showsCoachTools {
                        HomeRowGroup(title: "TRÉNER") {
                            toolRow(icon: "person.3.sequence.fill", title: "Moji zverenci",
                                    subtitle: "Zostavy žiakov, poznámky trénera a priradenie figúr") { showCoachRoster = true }
                        }
                        .transition(.opacity)
                    }

                    HomeRowGroup(title: String(localized: "TRÉNING")) {
                        toolRow(icon: "person.crop.rectangle.fill", title: String(localized: "Zrkadlo"),
                                subtitle: String(localized: "Predná kamera na celú obrazovku, aj s prisvietením")) { showDanceMirror = true }
                        HomeRowDivider()
                        toolRow(icon: "metronome.fill", title: String(localized: "Metronóm a tempo"),
                                subtitle: String(localized: "Klik pre všetkých 10 tancov, hrá aj popri hudbe")) { showDanceMetronome = true }
                        HomeRowDivider()
                        toolRow(icon: "person.line.dotted.person.fill", title: String(localized: "Porovnanie videí"),
                                subtitle: String(localized: "Svoje video vedľa vzoru, v tom istom momente")) { showCompare = true }
                        HomeRowDivider()
                        toolRow(icon: "scissors", title: String(localized: "Strih lekcie na figúry"),
                                subtitle: String(localized: "Dlhé video z lekcie rozdelíš na jednotlivé figúry"),
                                badge: hasPlus ? nil : "PLUS") {
                            if hasPlus { showSeminarSplitter = true } else { showPaywall = true }
                        }
                    }

                    if AppFeatures.coachTools {
                        HomeRowGroup(title: "SEMINÁR") {
                            NavigationLink {
                                GuestRoutinesListView()
                            } label: {
                                HomeRow(icon: "key.fill", title: "Požičané zostavy",
                                        subtitle: "Zostavy, ktoré ti tanečníci požičali kľúčom")
                            }
                            .buttonStyle(.pressable(scale: 0.98))
                        }
                    }

                    HomeRowGroup(title: String(localized: "SÁLA")) {
                        HStack(spacing: 0) {
                            HomeRow(
                                icon: "tv.fill",
                                title: String(localized: "Obrazovka v sále"),
                                subtitle: String(localized: "AirPlay pošle videá, parket zrkadlíš z Ovládacieho centra."),
                                showsChevron: false
                            )
                            AirPlayRoutePickerRepresentable(tintColor: UIColor(Color.gold400))
                                .frame(width: 44, height: 44)
                                .padding(.trailing, 10)
                                .accessibilityLabel("Vybrať obrazovku")
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 120)
            }
            .softTopEdge()
        }
        .navigationTitle("Nástroje")
        .navigationBarTitleDisplayMode(.inline)
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: showsCoachTools)
        .sheet(isPresented: $showSeminarSplitter) { SeminarSplitterView() }
        .sheet(isPresented: $showPaywall) { SubscriptionPaywallView(initialTier: .plus) }
        .sheet(isPresented: $showCoachRoster) {
            NavigationStack { StudioCoachRosterView() }
        }
        .sheet(isPresented: $showDanceMetronome) { DanceMetronomeView() }
        .sheet(isPresented: $showCompare) {
            NavigationStack {
                CompareHubView(pathA: $compareMine, pathB: $compareReference, isPresented: $showCompare)
            }
        }
        .fullScreenCover(isPresented: $showDanceMirror) {
            DanceMirrorView()
                .ignoresSafeArea()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("NÁSTROJE")
                .font(.system(.caption, design: .rounded).weight(.black))
                .foregroundColor(Color.gold400)
                .tracking(1.4)
            Text("Na tréning a súťaž")
                .font(.system(.title, design: .rounded).weight(.bold))
                .foregroundColor(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .accessibilityAddTraits(.isHeader)
        }
    }

    private func toolRow(icon: String, title: String, subtitle: String, badge: String? = nil,
                         action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HomeRow(icon: icon, title: title, subtitle: subtitle, badge: badge)
        }
        .buttonStyle(.pressable(scale: 0.98))
    }
}
