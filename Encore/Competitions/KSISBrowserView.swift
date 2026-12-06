import SwiftUI
import SwiftData
import WebKit
import Combine
import OSLog

// MARK: - KSIS in the app
/// KSIS inside Encore. The dancer browses KSIS as in Safari (and passes its check as a person). After each
/// page loads, the panel below says what that page means for the dancer and offers one action: "Som to ja" in the
/// members list, save the couples, a result with its crosses or the history, put a registration into Plán. Every
/// panel ends with the pages worth going to next.
/// A plain window (the Home logo's Kalendár KSIS, the Wallet card's schedule) is only KSIS: no panel, and no page is
/// read or sent to the server, for a dancer who just wants to look something up or show a competition to someone.
/// KSIS pages open only after the dancer's tap, here or in the visible Aktualizovať window (KSISUpdateSheet), and
/// nothing refreshes in the background: pulling the page down is the live view on competition day
/// (docs/KSIS_SAMPLES_NEEDED.md §1).
struct KSISBrowserView: View {
    static let host = "szts.ksis.eu"

    let startURL: URL
    var isPlain = false

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @StateObject private var web = KSISWebController()
    @ObservedObject private var manager = CompetitionManager.shared

    @State private var state: ReadState = .idle
    @State private var consent = false
    /// A dancer was picked before: picking another one asks first (that one's couples and results go).
    @State private var dancerToReplace: KSISPageReply.ListedMember?
    /// "Uložiť do histórie" saved the result and opened its marks: they save themselves when they load.
    @State private var savesMarksNext = false
    /// "Uložiť všetky súťaže páru" opened the couple's page: it saves itself when it loads.
    @State private var savesHistoryNext = false
    @State private var tab: KSISTab?
    @State private var isSaving = false
    @State private var notice: String?
    @State private var isPanelExpanded = true
    @State private var panelContentHeight: CGFloat = 0
    @State private var readGeneration = 0
    /// The page did not load (no internet, KSIS down); without this the screen stays white.
    @State private var pageFailed = false
    @State private var lastAdvancedRound: String?
    @State private var successTick = 0
    @State private var advanceTick = 0
    @Namespace private var tabNamespace
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private enum ReadState {
        case idle
        case reading
        case reply(KSISPageReply, URL, String)
        case failed(String)
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            tabBar
            ZStack(alignment: .bottom) {
                KSISWebView(startURL: startURL, controller: web,
                            onPageLoaded: isPlain ? nil : { url, html in pageLoaded(url: url, html: html) },
                            onPageFailed: { pageFailed = true })
                    .ignoresSafeArea(edges: .bottom)

                if pageFailed {
                    KSISUnreachableView { web.load(web.currentURL ?? startURL) }
                } else if !isPlain {
                    panel
                        .padding(.horizontal, 10)
                        .padding(.bottom, 8)
                        // The page can scroll its last rows up above the panel.
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { web.setBottomInset($0) }
                }
            }
        }
        // Any new load (a tab, "Skúsiť znova", reload) takes the message away.
        .onChange(of: web.isLoading) { _, loading in
            if loading { pageFailed = false }
        }
        .onChange(of: NetworkMonitor.shared.isOnline) { _, online in
            if online, pageFailed { web.load(web.currentURL ?? startURL) }
        }
        .background(EllegancePageBackground())
        .sensoryFeedback(.success, trigger: successTick)
        .sensoryFeedback(.impact(weight: .heavy), trigger: advanceTick)
        .sensoryFeedback(.selection, trigger: tab)
        .onAppear { tab = KSISTab(url: startURL) }
        .onChange(of: web.currentURL) { _, url in
            if let opened = KSISTab(url: url) { select(opened) }
        }
        .confirmationDialog(
            "Zmeniť tanečníka?",
            isPresented: Binding(get: { dancerToReplace != nil }, set: { if !$0 { dancerToReplace = nil } }),
            titleVisibility: .visible,
            presenting: dancerToReplace
        ) { member in
            Button("Som \(member.name)", role: .destructive) { save(personNumber: member.personNumber) }
            Button("Zrušiť", role: .cancel) {}
        } message: { _ in
            Text("Páry a súťaže predošlého tanečníka sa z Encore zmažú.")
        }
        .preferredColorScheme(.dark)
    }

    // MARK: Top bar
    private var topBar: some View {
        HStack(spacing: 10) {
            LiquidGlassCircleButton(icon: "xmark", label: String(localized: "Zavrieť"), size: 40) { dismiss() }
            LiquidGlassCircleButton(icon: "chevron.left", label: String(localized: "Späť"), size: 40) { web.goBack() }
                .disabled(!web.canGoBack)
                .opacity(web.canGoBack ? 1 : 0.4)
            Spacer(minLength: 4)
            VStack(spacing: 1) {
                Text("KSIS")
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundColor(.white)
                Text("Zdroj výsledkov: SZTŠ")
                    .font(.caption2)
                    .foregroundColor(Color.textSecondary)
            }
            Spacer(minLength: 4)
            if web.isLoading {
                InfinityLoopView(width: 34)
                    .frame(width: 40, height: 40)
            } else {
                LiquidGlassCircleButton(icon: "arrow.clockwise", label: String(localized: "Obnoviť stránku"), size: 40) { web.reload() }
            }
            LiquidGlassCircleButton(icon: "safari", label: String(localized: "Otvoriť v Safari"), size: 40) {
                if let url = web.currentURL { UIApplication.shared.open(url) }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    // MARK: Tabs
    /// Výsledky, Kalendár, Pohár and the couples are always one tap away, whatever page is open.
    private var tabBar: some View {
        HStack(spacing: 2) {
            ForEach(KSISTab.allCases) { item in
                let isOn = tab == item
                Button {
                    select(item)
                    if let url = url(of: item) { web.load(url) }
                } label: {
                    Text(item.title)
                        .font(.system(.footnote, design: .rounded).weight(.bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .foregroundColor(isOn ? Color.obsidian900 : .white.opacity(0.8))
                        .padding(.horizontal, 6)
                        .frame(maxWidth: .infinity, minHeight: 38)
                        .background {
                            if isOn {
                                Capsule()
                                    .fill(Color.gold400)
                                    .matchedGeometryEffect(id: "tab", in: tabNamespace)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.pressable(scale: 0.94))
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .padding(3)
        .background(Color.white.opacity(0.08), in: Capsule())
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }

    private func select(_ item: KSISTab) {
        guard tab != item else { return }
        withAnimation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.8)) { tab = item }
    }

    private func url(of item: KSISTab) -> URL? {
        switch item {
        case .results: return Self.page("menu.php?akcia=S")
        case .calendar: return KSISEvent.calendarURL()
        case .cup: return cupLinks.first?.url ?? SlovakCup.resultsURL
        case .couples:
            guard let dancer = manager.dancer else { return Self.membersSearchURL(for: "") }
            return Self.couplesURL(surname: Self.surname(of: dancer.name))
        }
    }

    // MARK: Panel
    private var panel: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) { isPanelExpanded.toggle() }
            } label: {
                HStack {
                    Image(systemName: "sparkle.magnifyingglass")
                        .foregroundColor(Color.gold400)
                    Text(panelTitle)
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    Spacer()
                    Image(systemName: isPanelExpanded ? "chevron.down" : "chevron.up")
                        .font(.caption.weight(.bold))
                        .foregroundColor(Color.textSecondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(isPanelExpanded ? "Zbaliť panel" : "Rozbaliť panel")

            if isPanelExpanded {
                // As tall as its content (a hint is two lines), scrolling only past ~40 % of the screen.
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        panelContent
                        if let notice {
                            Text(notice)
                                .font(.footnote.weight(.semibold))
                                .foregroundColor(Color.gold300)
                                .transition(.opacity)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { panelContentHeight = $0 }
                }
                .frame(height: min(panelContentHeight, 320))
                .scrollBounceBehavior(.basedOnSize)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .ksisPanel()
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: notice)
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: panelContentHeight)
    }

    private var panelTitle: String {
        switch state {
        case .idle: return String(localized: "Encore číta stránky KSIS")
        case .reading: return String(localized: "Čítam stránku…")
        case .failed: return String(localized: "Stránku sa nepodarilo prečítať")
        case .reply(let reply, _, _):
            switch reply.kind {
            case .membersList: return String(localized: "Zoznam členov")
            case .couplesList: return String(localized: "Páry v KSIS")
            case .search: return String(localized: "Vyhľadávanie v KSIS")
            case .coupleDetail: return String(localized: "Detail páru")
            case .couplePage: return String(localized: "Stránka páru")
            case .results: return String(localized: "Výsledková listina")
            case .marks: return String(localized: "Hodnotenie porotcov")
            case .registrations: return String(localized: "Prihlášky")
            case .slpStandings: return String(localized: "Slovenský pohár")
            case .blocked: return String(localized: "KSIS overuje, že si človek")
            case .unsupported: return String(localized: "Encore číta stránky KSIS")
            }
        }
    }

    @ViewBuilder
    private var panelContent: some View {
        switch state {
        case .idle:
            guide(nil)
        case .reading:
            InfinityLoopView(width: 52)
                .frame(maxWidth: .infinity)
        case .failed(let message):
            hint(message)
        case .reply(let reply, let url, _):
            switch reply.kind {
            case .membersList: membersList(reply)
            case .couplesList: couplesList(reply)
            case .search: foundCouples(reply)
            case .coupleDetail: coupleDetail(reply)
            case .couplePage: couplePage(reply)
            case .results: resultsPage(reply)
            case .marks: marksPage(reply)
            case .registrations: registrations(reply, url: url)
            case .slpStandings: slovakCup(reply)
            case .blocked: hint(String(localized: "Dokonči overenie na stránke vyššie. Potom sa panel sám obnoví."))
            case .unsupported: guide(url)
            }
        }
    }

    // MARK: Kinds
    @ViewBuilder
    private func membersList(_ reply: KSISPageReply) -> some View {
        let members = reply.members ?? []
        if members.isEmpty {
            hint(String(localized: "Nikoho som nenašiel. Skús priezvisko bez diakritiky alebo číslo z preukazu."))
        } else {
            if manager.dancer == nil {
                hint(String(localized: "Kto z nich si? Ťukni Som to ja pri svojom mene a appka spozná tvoje páry."))
            }
            ForEach(members) { member in
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(member.name)
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(.white)
                        Text(memberLine(member))
                            .font(.caption)
                            .foregroundColor(Color.textSecondary)
                    }
                    Spacer(minLength: 8)
                    if member.isMe {
                        Label("To si ty", systemImage: "checkmark.seal.fill")
                            .font(.caption.weight(.bold))
                            .foregroundColor(Color.syncEmerald)
                    } else {
                        smallButton(String(localized: "Som to ja")) {
                            if manager.dancer == nil { save(personNumber: member.personNumber) } else { dancerToReplace = member }
                        }
                    }
                }
                .padding(12)
                .homeCard(cornerRadius: 14)
            }
            if let me = members.first(where: \.isMe), let url = Self.couplesURL(surname: Self.surname(of: me.name)) {
                primaryButton(String(localized: "Nájsť moje páry")) { web.load(url) }
            }
        }
    }

    private func memberLine(_ member: KSISPageReply.ListedMember) -> String {
        let classes = [(String(localized: "ŠTT"), member.sttClass), (String(localized: "LAT"), member.latClass)].filter { !$0.1.isEmpty }.map { "\($0.0) \($0.1)" }
        return ([member.club] + classes + (member.active ? [] : [String(localized: "neaktívny")])).filter { !$0.isEmpty }.joined(separator: " · ")
    }

    /// The dancer's couples on the search, read only: Aktualizovať z KSIS saves them, asking about new ones there.
    @ViewBuilder
    private func foundCouples(_ reply: KSISPageReply) -> some View {
        let notMine = manager.dancer.map { KSISNotMine.ids(for: $0.personNumber) } ?? []
        let found = (reply.found ?? []).filter { !notMine.contains($0.parId) }
        if manager.dancer == nil {
            hint(String(localized: "Najprv sa nájdi v zozname členov. Potom appka spozná, ktoré páry sú tvoje."))
        } else if found.isEmpty {
            hint(String(localized: "Tvoj pár tu nie je. Hľadaj svoje priezvisko."))
        } else {
            ForEach(found) { couple in
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(couple.partner) & \(couple.partnerka)")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(.white)
                    Text([couple.club, String(localized: "\(couple.competitions) súťaží"),
                          couple.isNew ? String(localized: "neuložený") : String(localized: "v Encore")].filter { !$0.isEmpty }.joined(separator: " · "))
                        .font(.caption)
                        .foregroundColor(Color.textSecondary)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .homeCard(cornerRadius: 14)
            }
            if found.contains(where: \.isNew) {
                hint(String(localized: "Neuložené páry pridáš cez Aktualizovať z KSIS v Súťažiach."))
            }
        }
    }

    @ViewBuilder
    private func couplesList(_ reply: KSISPageReply) -> some View {
        let mine = (reply.couples ?? []).filter(\.isMine)
        if manager.dancer == nil {
            hint(String(localized: "Najprv sa nájdi v zozname členov. Potom appka spozná, ktoré páry sú tvoje."))
        } else if mine.isEmpty {
            hint(String(localized: "Tvoj pár tu nie je. Vyhľadaj svoje priezvisko a odškrtni Aktívne, nech sa ukážu aj skončené páry."))
        } else {
            ForEach(mine) { couple in
                listedCoupleRow(couple)
            }
            if mine.contains(where: { !$0.isLinked }) {
                consentToggle
                primaryButton(mine.count == 1 ? String(localized: "Uložiť môj pár") : String(localized: "Uložiť moje páry (\(mine.count))"), isEnabled: consent, action: { save() })
            } else if let current = mine.first(where: \.isActive), let url = Self.coupleDetail(current.pairNumber) {
                hint(String(localized: "Páry sú uložené. Trieda a body aktuálneho páru sú v jeho detaile."))
                primaryButton(String(localized: "Trieda a body aktuálneho páru")) { web.load(url) }
            } else {
                hint(String(localized: "Páry sú uložené. Ulož si súťaže: otvor výsledky súťaže, kde ste tancovali."))
            }
        }
    }

    private func listedCoupleRow(_ couple: KSISPageReply.ListedCouple) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("\(couple.partner) & \(couple.partnerka)")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.white)
                Spacer(minLength: 6)
                Text(couple.isActive ? "aktuálny" : "skončený")
                    .font(.caption2.weight(.bold))
                    .foregroundColor(couple.isActive ? Color.obsidian900 : .white.opacity(0.7))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(couple.isActive ? Color.gold400 : Color.white.opacity(0.1), in: Capsule())
            }
            Text([couple.club, couple.ageCategory, couple.isActive ? String(localized: "ŠTT \(couple.sttClass) · LAT \(couple.latClass)") : ""]
                .filter { !$0.isEmpty }.joined(separator: " · "))
                .font(.caption)
                .foregroundColor(Color.textSecondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .homeCard(cornerRadius: 14)
    }

    private var consentToggle: some View { KSISConsentToggle(isOn: $consent) }

    @ViewBuilder
    private func coupleDetail(_ reply: KSISPageReply) -> some View {
        if let couple = reply.couple {
            coupleCard(couple)
            if reply.isLinked == true {
                primaryButton(String(localized: "Aktualizovať triedu a body"), action: { save() })
                hint(String(localized: "Ďalej: otvor výsledky súťaže, kde ste tancovali, a ulož ju do histórie."))
            } else if reply.isMine == true {
                consentToggle
                primaryButton(String(localized: "Uložiť pár"), isEnabled: consent, action: { save() })
            } else if manager.dancer == nil {
                hint(String(localized: "Najprv sa nájdi v zozname členov, potom appka spozná svoje páry."))
            } else {
                hint(String(localized: "Toto nie je tvoj pár."))
            }
        }
    }

    @ViewBuilder
    private func couplePage(_ reply: KSISPageReply) -> some View {
        if let couple = reply.couple {
            coupleCard(couple)
        }
        if reply.isOwn == true {
            primaryButton(String(localized: "Uložiť históriu (\(reply.competitions ?? 0) súťaží)"), action: { save() })
        } else if reply.isLinked == true {
            hint(String(localized: "Toto nie je stránka tvojho páru."))
        } else {
            hint(String(localized: "Najprv ulož svoje páry: nájdi sa v zozname členov a potom v zozname párov."))
        }
    }

    @ViewBuilder
    private func resultsPage(_ reply: KSISPageReply) -> some View {
        if let competition = reply.competition {
            competitionHeader(competition)
            if let own = reply.own {
                HStack(spacing: 8) {
                    statPill(own.place.map { String(localized: "\($0.display) z \(competition.couples ?? 0)") } ?? "–", caption: String(localized: "miesto"))
                    if let slp = own.slp {
                        statPill(slp.place?.display ?? "–", caption: String(localized: "v pohári"))
                        statPill(slp.points.map { "+\($0)" } ?? "–", caption: String(localized: "body do pohára"))
                    } else if reply.scoring != "none" {
                        statPill(own.points.map { "+\($0)" } ?? "–", caption: String(localized: "body"))
                        if let total = own.total { statPill("\(total.points)/\(total.finals)F", caption: String(localized: "spolu")) }
                    }
                }
                primaryButton(String(localized: "Uložiť do histórie"), action: saveResultAndMarks)
                secondaryButton(String(localized: "Uložiť všetky súťaže páru")) { saveHistory(parId: own.parId) }
                if own.slp != nil, let url = cupURL(for: competition.category) {
                    secondaryButton(String(localized: "Poradie Slovenského pohára")) { web.load(url) }
                }
            } else {
                hint(manager.couples.isEmpty
                     ? String(localized: "Najprv ulož svoje páry, potom appka nájde váš výsledok.")
                     : String(localized: "Tvoj pár v tejto súťaži nie je. Ťukni Späť a vyber inú kategóriu."))
            }
        }
    }

    @ViewBuilder
    private func marksPage(_ reply: KSISPageReply) -> some View {
        if reply.needsDefaultView == true, let raw = reply.defaultUrl, let url = URL(string: raw) {
            hint(String(localized: "Toto zobrazenie appka nečíta. Prepni na základné hodnotenie."))
            primaryButton(String(localized: "Základné hodnotenie")) { web.load(url) }
        } else if let competition = reply.competition {
            competitionHeader(competition)
            if let rounds = reply.rounds, !rounds.isEmpty {
                if let latest = rounds.last, latest.advanced == true {
                    Label("Postupujete ďalej po kole \(latest.title)", systemImage: "checkmark.circle.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(Color.syncEmerald)
                }
                ForEach(rounds) { round in
                    KSISRoundSummaryRow(round: round)
                }
                primaryButton(String(localized: "Uložiť krížiky do denníka"), action: { save() })
                hint(String(localized: "Počas súťaže potiahni stránku nadol. Keď KSIS zverejní ďalšie kolo, uvidíš ho tu."))
            } else {
                hint(manager.couples.isEmpty
                     ? String(localized: "Najprv ulož svoje páry, potom appka nájde vaše krížiky.")
                     : String(localized: "Tvoj pár v tomto hodnotení zatiaľ nie je. Počas súťaže potiahni stránku nadol a skús znova."))
            }
        }
    }

    @ViewBuilder
    private func slovakCup(_ reply: KSISPageReply) -> some View {
        if let standings = reply.standings {
            Text([standings.year.map(String.init), standings.category].compactMap { $0 }.joined(separator: " · "))
                .font(.subheadline.weight(.bold))
                .foregroundColor(.white)
            if let group = SlovakCup.Group(ageCategory: standings.category),
               let couple = manager.couples.first(where: { SlovakCup.entry(in: standings, for: $0) != nil }),
               let entry = SlovakCup.entry(in: standings, for: couple) {
                SlovakCupStatusView(status: SlovakCup.status(of: entry, in: standings, group: group),
                                    showsChampionship: group == .adults || (couple.ageCategory ?? "").contains("II"))
            } else {
                hint(manager.couples.isEmpty
                     ? String(localized: "Ulož svoje páry a appka tu ukáže vaše miesto a čo vám chýba.")
                     : String(localized: "Tvoj pár v tomto poradí zatiaľ nie je."))
            }
            if cupLinks.count > 1 {
                HStack(spacing: 8) {
                    ForEach(cupLinks, id: \.title) { link in
                        Button {
                            if let url = link.url { web.load(url) }
                        } label: {
                            KSISLinkChip(title: link.title, icon: "rosette", fills: true)
                        }
                        .buttonStyle(.pressable)
                    }
                }
            }
            hint(String(localized: "Potiahni stránku nadol a poradie sa obnoví."))
            if let url = SlovakCup.resultsURL {
                secondaryButton(String(localized: "Výsledky pohára a MSR")) { web.load(url) }
            }
        }
    }

    @ViewBuilder
    private func registrations(_ reply: KSISPageReply, url: URL) -> some View {
        if let event = reply.event {
            Text(event.name)
                .font(.subheadline.weight(.bold))
                .foregroundColor(.white)
            if let categories = reply.categories, !categories.isEmpty {
                Text("Ste prihlásení: \(categories.joined(separator: ", "))")
                    .font(.footnote)
                    .foregroundColor(.white.opacity(0.85))
                if event.date.flatMap({ Self.isoDay.date(from: $0) }) != nil {
                    primaryButton(String(localized: "Pridať do kalendára")) {
                        addToPlan(event: event, categories: categories, propId: KSISEvent.propId(in: url))
                    }
                } else {
                    // Without a date it would land on today; better to add it by hand with the right day.
                    hint(String(localized: "KSIS tu neuvádza dátum súťaže. Pridaj ju v Kalendári s dátumom ručne."))
                }
            } else {
                hint(reply.isLinked == true
                     ? String(localized: "Tu prihlásení nie ste.")
                     : String(localized: "Ulož svoje páry a appka tu nájde vaše kategórie."))
            }
        }
    }

    // MARK: Guide
    /// What to do on a page the app does not read.
    @ViewBuilder
    private func guide(_ url: URL?) -> some View {
        let akcia = url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false)?.queryItems }?
            .first(where: { $0.name == "akcia" })?.value
        if manager.dancer == nil {
            hint(String(localized: "Najprv sa nájdi: v zozname členov vyhľadaj svoje priezvisko alebo číslo z preukazu a ťukni Som to ja."))
        } else if akcia == "KS" {
            hint(String(localized: "Ťukni na podujatie a potom na Prihlášky. Ukážem, či ste prihlásení, a pridáš si súťaž do kalendára."))
        } else if akcia == "S" {
            hint(String(localized: "Ťukni na súťaž, kde ste tancovali. Ukážem vaše miesto a uložíš ho do histórie jedným ťuknutím."))
        } else if url?.lastPathComponent == "slp_msr.php" {
            hint(String(localized: "Výsledky Slovenského pohára a MSR. Živé poradie otvoríš zeleným tlačidlom Priebežné poradie SLP."))
        } else {
            hint(String(localized: "Otvor výsledky súťaže, prihlášky alebo poradie pohára. Appka ich rozpozná sama."))
        }
    }

    /// The cup standings of the current couple, in the disciplines it dances the cup in.
    private var cupLinks: [(title: String, url: URL?)] {
        guard let couple = manager.activeCouple, let group = SlovakCup.Group(ageCategory: couple.ageCategory) else { return [] }
        return SlovakCup.disciplines(for: couple).map {
            (String(localized: "Pohár \($0.title)"), SlovakCup.standingsURL(group: group, discipline: $0))
        }
    }

    /// The standings for a cup round's category ("Dospelí A LAT").
    private func cupURL(for category: String) -> URL? {
        guard let group = SlovakCup.Group(ageCategory: category) else { return nil }
        let discipline: SlovakCup.Discipline = category.hasSuffix("LAT") ? .latin : .standard
        return SlovakCup.standingsURL(group: group, discipline: discipline)
    }

    // MARK: Pieces
    private func coupleCard(_ couple: KSISPageReply.PageCouple) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("\(couple.partner) & \(couple.partnerka)")
                .font(.headline)
                .foregroundColor(.white)
            Text([couple.club, couple.ageCategory].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · "))
                .font(.caption)
                .foregroundColor(Color.textSecondary)
            HStack(spacing: 8) {
                standingPill(String(localized: "ŠTT"), couple.stt)
                standingPill(String(localized: "LAT"), couple.lat)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .homeCard(cornerRadius: 14)
    }

    private func standingPill(_ label: String, _ standing: KSISPageReply.PageStanding?) -> some View {
        var parts = ["\(label) \(standing?.className ?? "–")"]
        if let points = standing?.resolvedPoints { parts.append(String(localized: "\(points) b")) }
        if let finals = standing?.resolvedFinals { parts.append("\(finals) F") }
        return Text(parts.joined(separator: " · "))
            .font(.caption.weight(.bold))
            .foregroundColor(Color.gold300)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Color.gold500.opacity(0.14), in: Capsule())
    }

    private func competitionHeader(_ competition: KSISPageReply.Competition) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(competition.category)
                .font(.subheadline.weight(.bold))
                .foregroundColor(.white)
            Text([competition.eventName, competition.date.flatMap { Self.displayDate($0) }].compactMap { $0 }.joined(separator: " · "))
                .font(.caption)
                .foregroundColor(Color.textSecondary)
        }
    }

    private func statPill(_ value: String, caption: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(.subheadline, design: .rounded).weight(.heavy))
                .foregroundColor(.white)
            Text(caption)
                .font(.caption2)
                .foregroundColor(Color.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .homeCard(cornerRadius: 12)
    }

    private func hint(_ text: String) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundColor(.white.opacity(0.7))
            .fixedSize(horizontal: false, vertical: true)
    }

    private func primaryButton(_ title: String, isEnabled: Bool = true, action: @escaping () -> Void) -> some View {
        PrimarySheetButton(title: title, isLoading: isSaving, isEnabled: isEnabled, action: action)
    }

    private func secondaryButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(Color.gold400)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.pressable)
    }

    private func smallButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundColor(Color.obsidian900)
                .padding(.horizontal, 12)
                .frame(minHeight: 34)
                .background(Color.gold400, in: Capsule())
        }
        .buttonStyle(.pressable)
    }

    // MARK: Actions
    private func pageLoaded(url: URL, html: String) {
        readGeneration += 1
        let generation = readGeneration
        notice = nil
        state = .reading
        Task {
            do {
                let reply = try await manager.read(url: url, html: html)
                guard generation == readGeneration else { return }
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { state = .reply(reply, url, html) }
                noteAdvancement(reply)
                if let standings = reply.standings { SlovakCupStore.shared.remember(standings) }
                saveMarksIfAsked(reply)
                saveHistoryIfAsked(reply)
            } catch {
                guard generation == readGeneration else { return }
                state = .failed(error.localizedDescription)
            }
        }
    }

    /// A new "Postup Y" for the couple gets a strong tap, once per round.
    private func noteAdvancement(_ reply: KSISPageReply) {
        guard reply.kind == .marks, let latest = reply.rounds?.last, latest.advanced == true,
              lastAdvancedRound != latest.round else { return }
        lastAdvancedRound = latest.round
        advanceTick += 1
    }

    private func save(personNumber: Int? = nil, then next: (() -> Void)? = nil) {
        guard case .reply(_, let url, let html) = state, !isSaving else { return }
        isSaving = true
        Task {
            defer { isSaving = false }
            do {
                let reply = try await manager.save(url: url, html: html, consent: consent, personNumber: personNumber)
                state = .reply(reply, url, html)
                successTick += 1
                notice = savedMessage(reply)
                next?()
            } catch {
                notice = error.localizedDescription
            }
        }
    }

    /// One tap: the result, then the crosses of the same competition (its marks page opens and saves itself).
    private func saveResultAndMarks() {
        guard case .reply(let reply, _, _) = state, let sutazId = reply.competition?.sutazId else { return save() }
        save {
            savesMarksNext = true
            openMarks(sutazId)
        }
    }

    private func saveMarksIfAsked(_ reply: KSISPageReply) {
        guard savesMarksNext else { return }
        savesMarksNext = false
        guard reply.kind == .marks else { return }
        if reply.rounds?.isEmpty == false {
            save()
        } else {
            notice = String(localized: "Výsledok je v histórii. Krížiky KSIS zatiaľ nezverejnil.")
        }
    }

    /// One tap from any result of the couple: its page opens and every competition on it is saved.
    private func saveHistory(parId: Int) {
        guard let url = Self.page("par.php?id=\(parId)") else { return }
        savesHistoryNext = true
        web.load(url)
    }

    private func saveHistoryIfAsked(_ reply: KSISPageReply) {
        guard savesHistoryNext else { return }
        savesHistoryNext = false
        if reply.kind == .couplePage, reply.isOwn == true { save() }
    }

    private func savedMessage(_ reply: KSISPageReply) -> String {
        switch reply.kind {
        case .membersList:
            guard let name = manager.dancer?.name else { return String(localized: "Si uložený. Teraz nájdi svoje páry.") }
            return String(localized: "Si \(name). Teraz nájdi svoje páry.")
        case .couplesList: return String(localized: "Páry sú uložené: \(reply.saved ?? 0).")
        case .coupleDetail: return String(localized: "Trieda a body sú aktuálne.")
        case .couplePage: return String(localized: "História je uložená: \(reply.saved ?? 0) súťaží.")
        case .results: return String(localized: "Výsledok je v histórii, načítavam krížiky…")
        case .marks: return String(localized: "Výsledok aj krížiky sú v histórii.")
        default: return String(localized: "Uložené.")
        }
    }

    private func openMarks(_ sutazId: Int?) {
        guard let sutazId, let url = URL(string: "https://\(Self.host)/hodnot_sut.php?sutaz_id=\(sutazId)") else { return }
        web.load(url)
    }

    /// Registered in KSIS means going. The number of the competition comes from the page's address, so the plan gets its
    /// Propozície, entries and Mapa, and is told when KSIS changes the competition.
    private func addToPlan(event: KSISPageReply.Event, categories: [String], propId: Int?) {
        guard let date = event.date.flatMap({ Self.isoDay.date(from: $0) }) else { return }
        PlannedCompetition.addFromKSIS(name: event.name, venue: event.venue ?? "", date: date, categories: categories,
                                       propId: propId, intent: .going, context: modelContext)
        successTick += 1
        notice = String(localized: "Súťaž je v kalendári aj s vašimi kategóriami.")
    }

    // MARK: Dates
    private static let isoDay: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    /// "12. septembra 2026", or "12. 9. 2026" where space is short.
    static func displayDate(_ iso: String, numeric: Bool = false) -> String? {
        let style = Date.FormatStyle.dateTime.day().month(numeric ? .defaultDigits : .wide).year()
        return isoDay.date(from: iso)?.formatted(style)
    }

    static func page(_ path: String) -> URL? {
        URL(string: "https://\(host)/\(path)")
    }

    /// KSIS keys couples by a five-digit pair number ("05595"); without the leading zero the detail comes back empty.
    static func coupleDetail(_ pairNumber: Int) -> URL? {
        page("detail_paru.php?cp=\(String(format: "%05d", pairNumber))")
    }

    /// Members list search, members who stopped too: a number goes to "Č.pr", anything else to the name search.
    static func membersSearchURL(for query: String) -> URL? {
        search(akcia: "CZ", query: query, filters: ["sekcia"])
    }

    /// The dancer's couples, the ones that ended too.
    /// KSIS's search by name (Výsledky → search): every couple with the name, the ended ones too, with their ids.
    static func nameSearchURL(_ text: String) -> URL? {
        var components = URLComponents(string: "https://\(host)/search.php")
        components?.queryItems = [URLQueryItem(name: "hladany_text", value: text)]
        return components?.url
    }

    static func couplesURL(surname: String) -> URL? {
        search(akcia: "CZP", query: surname, filters: ["vekktg", "vtstt", "vtlat"])
    }

    /// As KSIS's own search form sends it; without "aktivne" it lists inactive rows too.
    private static func search(akcia: String, query: String, filters: [String]) -> URL? {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return page("menu.php?akcia=\(akcia)") }
        let isNumber = trimmed.allSatisfy(\.isNumber)
        var components = URLComponents(string: "https://\(host)/menu.php")
        components?.queryItems = [
            URLQueryItem(name: "akcia", value: akcia),
            URLQueryItem(name: "cis_pr", value: isNumber ? trimmed : ""),
            URLQueryItem(name: "klub", value: ""),
            URLQueryItem(name: "hladany_text", value: isNumber ? "" : trimmed),
        ] + filters.map { URLQueryItem(name: $0, value: "") }
        return components?.url
    }

    /// KSIS writes "Priezvisko Meno".
    static func surname(of name: String) -> String {
        name.split(separator: " ").first.map(String.init) ?? name
    }
}

/// Saving a new couple shows both dancers' results in Encore, so the partner's yes comes first.
struct KSISConsentToggle: View {
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            Text("Partner(ka) súhlasí, aby sme v Encore videli naše spoločné výsledky.")
                .font(.footnote)
                .foregroundColor(.white.opacity(0.85))
        }
        .tint(Color.gold500)
    }
}

// MARK: - No page
/// Covers the web view when KSIS could not be opened, and says what still works.
struct KSISUnreachableView: View {
    let retry: () -> Void

    var body: some View {
        ZStack {
            EllegancePageBackground()
            VStack(spacing: 12) {
                Image(systemName: NetworkMonitor.shared.isOnline ? "exclamationmark.triangle" : "icloud.slash")
                    .font(.largeTitle)
                    .foregroundColor(Color.gold400)
                Text(NetworkMonitor.shared.isOnline ? "KSIS sa nedá otvoriť" : "Bez internetu")
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .foregroundColor(.white)
                Text("Stránky KSIS potrebujú pripojenie. Tvoje uložené páry a výsledky sú v Súťažiach aj bez neho.")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.75))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Button(action: retry) {
                    Label("Skúsiť znova", systemImage: "arrow.clockwise")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(Color.obsidian900)
                        .padding(.horizontal, 20)
                        .frame(minHeight: 44)
                        .background(Color.gold400, in: Capsule())
                }
                .buttonStyle(.pressable)
                .padding(.top, 4)
            }
            .padding(32)
        }
    }
}

// MARK: - Parts of KSIS
/// The parts of KSIS a dancer moves between. A page opened from a link lights up the part it belongs to.
enum KSISTab: String, CaseIterable, Identifiable {
    case results, calendar, cup, couples

    var id: String { rawValue }

    var title: String {
        switch self {
        case .results: return String(localized: "Výsledky")
        case .calendar: return String(localized: "Kalendár")
        case .cup: return String(localized: "Pohár")
        case .couples: return String(localized: "Moje páry")
        }
    }

    init?(url: URL?) {
        guard let url else { return nil }
        switch url.lastPathComponent {
        case "sutaz.php", "hodnot_sut.php", "skating.php": self = .results
        case "prop.php", "zoznam_prihl.php", "propharmonogram.php": self = .calendar
        case "slp_poradie.php", "slp_msr.php": self = .cup
        case "par.php", "detail_paru.php": self = .couples
        case "menu.php":
            let akcia = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "akcia" }?.value
            switch akcia {
            case "S": self = .results
            case "KS": self = .calendar
            case "CZ", "CZP": self = .couples
            default: return nil
            }
        default: return nil
        }
    }
}

extension View {
    /// The glass panel floating over a KSIS page.
    func ksisPanel() -> some View {
        padding(16)
            .glassEffect(.regular.tint(Color.encoreBurgundy.opacity(0.82)), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(Color.gold400.opacity(0.28), lineWidth: 1))
            .shadow(color: .black.opacity(0.35), radius: 16, y: 6)
    }
}

// MARK: - One round in a line
/// "1. kolo · 28 · 1.–2. · postup ✓" with the crosses per dance below.
struct KSISRoundSummaryRow: View {
    let round: KSISRound

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(round.title)
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.white)
                Spacer(minLength: 4)
                Text(round.isFinal || round.isScores ? "Suma \(round.sumText)" : "\(round.sumText) krížikov")
                    .font(.caption.weight(.bold))
                    .monospacedDigit()
                    .foregroundColor(Color.gold300)
                if let place = round.place {
                    Text(place.display)
                        .font(.caption.weight(.bold))
                        .foregroundColor(.white.opacity(0.8))
                }
                if let advanced = round.advanced {
                    Image(systemName: advanced ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundColor(advanced ? Color.syncEmerald : Color.latinRed)
                        .accessibilityLabel(advanced ? "Postup" : "Bez postupu")
                }
            }
            if round.isScores {
                Text(round.dances.map { "\($0.dance.capitalized) \(KSISRound.scoreText($0.score ?? 0))" }.joined(separator: " · "))
                    .font(.caption2)
                    .foregroundColor(Color.textSecondary)
            } else if !round.isFinal {
                Text(round.dances.map { "\($0.dance.capitalized) \($0.crosses ?? 0)" }.joined(separator: " · "))
                    .font(.caption2)
                    .foregroundColor(Color.textSecondary)
            }
        }
        .padding(10)
        .homeCard(cornerRadius: 12)
    }
}

// MARK: - Web view
@MainActor
final class KSISWebController: ObservableObject {
    @Published var canGoBack = false
    @Published var isLoading = false
    @Published var currentURL: URL?
    weak var webView: WKWebView?

    func load(_ url: URL) { webView?.load(URLRequest(url: url)) }
    func reload() { webView?.reload() }
    func stopLoading() { webView?.stopLoading() }
    func goBack() { webView?.goBack() }

    /// Room under the page for the panel that floats over it.
    func setBottomInset(_ height: CGFloat) {
        guard let scrollView = webView?.scrollView, abs(scrollView.contentInset.bottom - height) > 1 else { return }
        scrollView.contentInset.bottom = height
        scrollView.verticalScrollIndicatorInsets.bottom = height
    }

    /// KSIS's couple detail is a desktop pop-up with 8-point text; only that page is shown larger.
    static func pageZoom(for url: URL) -> CGFloat {
        url.path.hasSuffix("detail_paru.php") ? 1.5 : 1
    }
}

struct KSISWebView: UIViewRepresentable {
    let startURL: URL
    let controller: KSISWebController
    /// Gets each page that loaded, to be read; without it the pages are not read at all.
    let onPageLoaded: ((URL, String) -> Void)?
    /// A page that did not load (no internet). A navigation replaced by another one is not a failure.
    var onPageFailed: (() -> Void)? = nil

    func makeCoordinator() -> Coordinator { Coordinator(controller: controller, onPageLoaded: onPageLoaded) }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.applicationNameForUserAgent = "EncoreApp/1.0"
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        let refresh = UIRefreshControl()
        refresh.addTarget(context.coordinator, action: #selector(Coordinator.pullToRefresh), for: .valueChanged)
        webView.scrollView.refreshControl = refresh
        controller.webView = webView
        webView.load(URLRequest(url: startURL))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.onPageLoaded = onPageLoaded
        context.coordinator.onPageFailed = onPageFailed
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        let controller: KSISWebController
        var onPageLoaded: ((URL, String) -> Void)?
        var onPageFailed: (() -> Void)?

        init(controller: KSISWebController, onPageLoaded: ((URL, String) -> Void)?) {
            self.controller = controller
            self.onPageLoaded = onPageLoaded
        }

        @objc func pullToRefresh() {
            controller.reload()
        }

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
            guard let url = navigationAction.request.url, let scheme = url.scheme?.lowercased(),
                  scheme == "http" || scheme == "https" else { return .allow }
            // Pages for other frames (e.g. the Cloudflare check) load as they want.
            guard navigationAction.targetFrame?.isMainFrame ?? true else { return .allow }
            guard url.host?.lowercased() == KSISBrowserView.host else {
                // Another site opens in Safari only after a tap on a link; a page that sends the dancer away by itself stays put.
                if navigationAction.navigationType == .linkActivated { await UIApplication.shared.open(url) }
                return .cancel
            }
            if navigationAction.targetFrame == nil {   // "open in new window" stays in this view
                webView.load(navigationAction.request)
                return .cancel
            }
            webView.pageZoom = KSISWebController.pageZoom(for: url)
            return .allow
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            controller.isLoading = true
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            finished(webView)
            guard let onPageLoaded, let url = webView.url, url.host?.lowercased() == KSISBrowserView.host else { return }
            Task { @MainActor in
                do {
                    if let html = try await webView.evaluateJavaScript("document.documentElement.outerHTML") as? String {
                        onPageLoaded(url, html)
                    }
                } catch {
                    Logger.sync.error("Reading KSIS page failed: \(error.localizedDescription, privacy: .public)")
                }
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            failed(webView, error)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            failed(webView, error)
        }

        private func failed(_ webView: WKWebView, _ error: Error) {
            finished(webView)
            let failure = error as NSError
            // A load that was replaced or refused by the app itself (WebKit's 102) is not a failure.
            let refused = failure.domain == "WebKitErrorDomain" && failure.code == 102
            if failure.code != NSURLErrorCancelled, !refused { onPageFailed?() }
        }

        private func finished(_ webView: WKWebView) {
            controller.isLoading = false
            controller.canGoBack = webView.canGoBack
            controller.currentURL = webView.url
            webView.scrollView.refreshControl?.endRefreshing()
        }
    }
}
