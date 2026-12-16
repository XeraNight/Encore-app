import SwiftUI

// MARK: - Nástroje (opened from Profile)
/// Practice tools for every dancer, plus the student roster for coaches. Home style (BRAND_GUIDELINES §1A).
struct StudioToolsView: View {
    @ObservedObject private var profileStore = UserProfileStore.shared
    @ObservedObject private var standing = AccountStanding.shared

    @State private var showCoachRoster = false
    @State private var showGuestRoutines = false
    @State private var showSeminarSplitter = false
    @State private var showDanceMirror = false
    @State private var showDanceMetronome = false
    @State private var showCompare = false
    /// The two videos picked for a comparison outside any routine.
    @State private var compareMine: String?
    @State private var compareReference: String?

    private var showsCoachTools: Bool { AppFeatures.coachTools && (profileStore.isCoach || standing.isAppOwner) }

    var body: some View {
        ZStack {
            EllegancePageBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header

                    // Tiles on a wide page (the open iPhone Duo held sideways), rows in a card everywhere else.
                    ViewThatFits(in: .horizontal) {
                        VStack(alignment: .leading, spacing: 22) {
                            ForEach(sections) { tileSection($0) }
                        }
                        .frame(idealWidth: WidePage.minimumWidth, maxWidth: .infinity, alignment: .leading)

                        VStack(spacing: 22) {
                            ForEach(sections) { rowSection($0) }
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
        .navigationDestination(isPresented: $showGuestRoutines) { GuestRoutinesListView() }
        .sheet(isPresented: $showSeminarSplitter) { SeminarSplitterView() }
        .sheet(isPresented: $showCoachRoster) {
            NavigationStack { StudioCoachRosterView() }
        }
        .sheet(isPresented: $showDanceMetronome) { DanceMetronomeView() }
        .sheet(isPresented: $showCompare) {
            NavigationStack {
                CompareHubView(pathA: $compareMine, pathB: $compareReference, isPresented: $showCompare)
            }
        }
        // The mirror fills the screen by itself and keeps its buttons inside the safe area.
        .fullScreenCover(isPresented: $showDanceMirror) { DanceMirrorView() }
    }

    /// Every tool of the page once, shown as rows or as tiles.
    private var sections: [StudioToolSection] {
        var sections: [StudioToolSection] = []
        if showsCoachTools {
            sections.append(StudioToolSection(title: "TRÉNER", tools: [
                StudioTool(icon: "person.3.sequence.fill", title: "Moji zverenci",
                           subtitle: "Zostavy žiakov, poznámky trénera a priradenie figúr") { showCoachRoster = true }
            ]))
        }
        sections.append(StudioToolSection(title: String(localized: "TRÉNING"), tools: [
            StudioTool(icon: "person.crop.rectangle.fill", title: String(localized: "Zrkadlo"),
                       subtitle: String(localized: "Predná kamera na celú obrazovku, aj s prisvietením")) { showDanceMirror = true },
            StudioTool(icon: "metronome.fill", title: String(localized: "Metronóm a tempo"),
                       subtitle: String(localized: "Klik pre všetkých 10 tancov, hrá aj popri hudbe")) { showDanceMetronome = true },
            StudioTool(icon: "person.line.dotted.person.fill", title: String(localized: "Porovnanie videí"),
                       subtitle: String(localized: "Svoje video vedľa vzoru, v tom istom momente")) { showCompare = true },
            StudioTool(icon: "scissors", title: String(localized: "Strih lekcie na figúry"),
                       subtitle: String(localized: "Dlhé video z lekcie rozdelíš na jednotlivé figúry")) { showSeminarSplitter = true }
        ]))
        if AppFeatures.coachTools {
            sections.append(StudioToolSection(title: "SEMINÁR", tools: [
                StudioTool(icon: "key.fill", title: "Požičané zostavy",
                           subtitle: "Zostavy, ktoré ti tanečníci požičali kľúčom") { showGuestRoutines = true }
            ]))
        }
        sections.append(StudioToolSection(title: String(localized: "SÁLA"), tools: [
            StudioTool(icon: "tv.fill", title: String(localized: "Obrazovka v sále"),
                       subtitle: String(localized: "AirPlay pošle videá, parket zrkadlíš z Ovládacieho centra."), open: nil)
        ]))
        return sections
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

    private func rowSection(_ section: StudioToolSection) -> some View {
        HomeRowGroup(title: section.title) {
            ForEach(Array(section.tools.enumerated()), id: \.element.id) { index, tool in
                if index > 0 { HomeRowDivider() }
                toolRow(tool)
            }
        }
    }

    private func toolRow(_ tool: StudioTool) -> some View {
        Group {
            if let open = tool.open {
                Button(action: open) {
                    HomeRow(icon: tool.icon, title: tool.title, subtitle: tool.subtitle)
                }
                .buttonStyle(.pressable(scale: 0.98))
            } else {
                HStack(spacing: 0) {
                    HomeRow(icon: tool.icon, title: tool.title, subtitle: tool.subtitle, showsChevron: false)
                    StudioAirPlayButton()
                        .padding(.trailing, 10)
                }
            }
        }
    }

    /// The open iPhone Duo often stands sideways by the floor: a big tile is easy to hit from a step away.
    private func tileSection(_ section: StudioToolSection) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HomeSectionHeader(title: section.title)
            WideGrid(minimumWidth: 180, spacing: 12) {
                ForEach(section.tools) { StudioToolTile(tool: $0) }
            }
        }
    }
}

// MARK: - One tool
/// A tool of the page: a row in a card, or a tile on the open iPhone Duo held sideways.
private struct StudioTool: Identifiable {
    let icon: String
    let title: String
    let subtitle: String
    /// Nil for the hall screen: its only button is the system AirPlay picker.
    let open: (() -> Void)?

    var id: String { title }
}

private struct StudioToolSection: Identifiable {
    let title: String
    let tools: [StudioTool]

    var id: String { title }
}

/// The system AirPlay picker in gold, on the hall screen's row and tile.
private struct StudioAirPlayButton: View {
    var body: some View {
        AirPlayRoutePickerRepresentable(tintColor: UIColor(Color.gold400))
            .frame(width: 44, height: 44)
            .accessibilityLabel("Vybrať obrazovku")
    }
}

/// A tool as a tile: its icon on top, the name and what it does under it. Tiles of a row are as tall as each other.
private struct StudioToolTile: View {
    let tool: StudioTool

    /// Room for a two-line name and a three-line description, growing with the text size.
    @ScaledMetric(relativeTo: .headline) private var height: CGFloat = 176

    var body: some View {
        if let open = tool.open {
            Button(action: open) { face }
                .buttonStyle(.pressable(scale: 0.97))
        } else {
            face
        }
    }

    private var face: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                Image(systemName: tool.icon)
                    .font(.title3.weight(.bold))
                    .foregroundColor(Color.gold400)
                    .frame(width: 48, height: 48)
                    .background(Color.gold400.opacity(0.14), in: Circle())
                    .accessibilityHidden(true)
                Spacer(minLength: 8)
                if tool.open == nil { StudioAirPlayButton() }
            }

            Spacer(minLength: 12)

            VStack(alignment: .leading, spacing: 3) {
                Text(tool.title)
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundColor(.white)
                    .lineLimit(2)
                Text(tool.subtitle)
                    .font(.caption)
                    .foregroundColor(Color.white.opacity(0.65))
                    .lineLimit(3)
            }
            .multilineTextAlignment(.leading)
            .accessibilityElement(children: .combine)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: height, idealHeight: height, alignment: .topLeading)
        .homeCard()
    }
}
