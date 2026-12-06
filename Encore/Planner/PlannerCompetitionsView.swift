import SwiftUI
import SwiftData

/// "Súťaže" part of the planner: the competitions the dancer tracks, entered by hand or sent from the KSIS list. One
/// view for the two places it appears in the Kalendár: the ones ahead under the day, the past ones at the very end.
struct PlannerCompetitionsView: View {
    enum Part { case upcoming, past }

    let competitions: [PlannedCompetition]
    let part: Part

    @Environment(\.modelContext) private var modelContext
    @ObservedObject private var ksis = CompetitionManager.shared
    @ObservedObject private var ksisCalendar = KSISCalendarStore.shared
    @ObservedObject private var subscriptionManager = SubscriptionManager.shared
    @State private var browser: KSISBrowserTarget?
    @State private var editing: PlannedCompetition?
    /// A competition already danced: its results, or the way to read them from KSIS.
    @State private var openedPast: PlannedCompetition?
    @State private var competitionDay: PlannedCompetition?
    @State private var showPaywall = false
    @State private var pendingDelete: PlannedCompetition?
    @State private var showsOlderSeasons = false
    /// The visible read of the KSIS calendar, asked for from the line under the title.
    @State private var job: KSISUpdateJob?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var today: Date { PlannerCalendar.startOfDay(Date()) }
    private var upcoming: [PlannedCompetition] {
        competitions.filter { PlannerCalendar.startOfDay($0.date) >= today }
    }
    private var past: [PlannedCompetition] {
        competitions.filter { PlannerCalendar.startOfDay($0.date) < today }.reversed()
    }
    /// Past competitions of this season; older seasons only on request, so the list does not grow forever.
    private var pastShown: [PlannedCompetition] {
        let seasonStart = PlannerCalendar.seasonStart()
        return showsOlderSeasons ? past : past.filter { $0.date >= seasonStart }
    }
    /// The next one the dancer has not declined: the day before and on the day it carries Súťažný deň.
    private var nearest: PlannedCompetition? { upcoming.first { $0.intent != .declined } }

    /// When the KSIS calendar was last read, if a competition ahead was planned from it: what the warnings go by.
    private var checkedAt: Date? {
        upcoming.contains { ksisCalendar.event(propId: $0.ksisPropId) != nil && $0.intent != .declined } ? ksisCalendar.readAt : nil
    }

    private var warningCount: Int {
        upcoming.reduce(0) { $0 + KSISChangeNotice.lines(for: $1, event: ksisCalendar.event(propId: $1.ksisPropId)).count }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            switch part {
            case .upcoming: upcomingList
            case .past: pastList
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .animation(.spring(response: 0.35, dampingFraction: 0.82), value: competitions.map(\.id))
        // A read that finds something to warn about makes room for it and taps once.
        .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.82), value: ksisCalendar.readAt)
        .sensoryFeedback(.warning, trigger: warningCount) { old, new in new > old }
        .sheet(item: $editing) { CompetitionEditorSheet(competition: $0) }
        .sheet(item: $openedPast) { PastCompetitionSheet(competition: $0) }
        .sheet(isPresented: $showPaywall) { SubscriptionPaywallView(initialTier: .plus) }
        .fullScreenCover(item: $browser) { KSISBrowserView(startURL: $0.url) }
        .fullScreenCover(item: $job) { KSISUpdateSheet(job: $0) }
        .fullScreenCover(item: $competitionDay) { CompetitionDayView(competition: $0) }
        .confirmationDialog("Zmazať súťaž?", isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
                            titleVisibility: .visible, presenting: pendingDelete) { competition in
            Button("Zmazať „\(competition.name)“", role: .destructive) {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { competition.delete(in: modelContext) }
            }
        } message: { _ in
            Text("Zmizne z Encore aj z Apple Kalendára.")
        }
    }

    @ViewBuilder
    private var upcomingList: some View {
        VStack(alignment: .leading, spacing: 2) {
            plannerSectionTitle(String(localized: "NADCHÁDZAJÚCE SÚŤAŽE"))
            if let readAt = checkedAt { checkLine(readAt) }
        }
        .railStop(.competitions)

        if upcoming.isEmpty {
            Text("Pridaj súťaž hore cez Pridať alebo vyber zo zoznamu z KSIS. Potom ťukni, či ideš. Ak ideš, appka ti pripomenie deň pred súťažou.")
                .font(.footnote)
                .foregroundColor(Color.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .plannerCard()
        }

        ForEach(upcoming) { competition in
            VStack(alignment: .leading, spacing: 8) {
                card(competition)
                if competition.id == nearest?.id { competitionDayButton(competition) }
                CompetitionIntentPicker(competition: competition)
                links(competition)
            }
        }
    }

    @ViewBuilder
    private var pastList: some View {
        if !past.isEmpty {
            plannerSectionTitle(String(localized: "MINULÉ"))
                .railStop(.past)
            ForEach(pastShown) { card($0) }
            if past.count > pastShown.count {
                Button("Staršie sezóny (\(past.count - pastShown.count))") {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { showsOlderSeasons = true }
                }
                .font(.footnote.weight(.semibold))
                .foregroundColor(Color.gold400)
                .frame(minHeight: 44)
                .buttonStyle(.pressable)
            }
        }
    }

    /// The day before and on the day: the dances with the coach's Top 3 (Plus).
    @ViewBuilder
    private func competitionDayButton(_ comp: PlannedCompetition) -> some View {
        let days = PlannerCalendar.calendar.dateComponents([.day], from: today, to: PlannerCalendar.startOfDay(comp.date)).day ?? -1
        if (0...1).contains(days) {
            let hasPlus = subscriptionManager.currentTier >= .plus
            Button {
                if hasPlus { competitionDay = comp } else { showPaywall = true }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: hasPlus ? "list.number" : "lock.fill")
                    Text("Súťažný deň: tance a tvoje Top 3")
                    Spacer(minLength: 0)
                    if !hasPlus {
                        Text("PLUS")
                            .font(.system(.caption2, design: .rounded).weight(.black))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Color.obsidian900.opacity(0.2), in: Capsule())
                    }
                }
                .font(.subheadline.weight(.bold))
                .foregroundColor(Color.obsidian900)
                .padding(.horizontal, 14)
                .frame(minHeight: 44)
                .background(Color.gold400, in: Capsule())
            }
            .buttonStyle(.pressable)
        }
    }

    /// Where the warnings come from and the way to ask KSIS again: KSIS is read only after a tap, never by itself.
    private func checkLine(_ readAt: Date) -> some View {
        HStack(spacing: 8) {
            Text("Podľa KSIS z \(EncoreTime.dayAndClock(readAt))")
                .font(.caption)
                .foregroundColor(Color.textSecondary)
            Spacer(minLength: 8)
            Button { job = .calendar } label: {
                Label("Skontrolovať", systemImage: "arrow.clockwise")
                    .font(.caption.weight(.bold))
                    .foregroundColor(Color.gold400)
                    .frame(minHeight: 34)
            }
            .buttonStyle(.pressable)
        }
    }

    /// The KSIS pages of a competition sent from the calendar; Harmonogram once the last calendar read has it.
    @ViewBuilder
    private func links(_ competition: PlannedCompetition) -> some View {
        if let propId = competition.ksisPropId {
            let event = ksisCalendar.event(propId: propId)
            KSISEventLinks(propId: propId, registered: event?.registered, hasTimetable: event?.hasTimetable ?? false,
                           venue: competition.city) { browser = KSISBrowserTarget(url: $0) }
        }
    }

    private func card(_ comp: PlannedCompetition) -> some View {
        Button {
            if PlannerCalendar.startOfDay(comp.date) < today { openedPast = comp } else { editing = comp }
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    Text(PlannerCalendar.daysText(until: comp.date))
                        .font(.system(.caption, design: .rounded).weight(.bold))
                        .foregroundColor(Color.gold400)
                    Spacer()
                    if let place = comp.dancedPlaceLine(in: ksis.results) {
                        DancedPlaceChip(place: place)
                    } else {
                        CompetitionIntentChip(intent: comp.intent)
                    }
                }
                Text(comp.name)
                    .font(.callout.weight(.bold))
                    .foregroundColor(.white)
                Text("\(comp.date.formatted(.dateTime.weekday(.wide).day().month(.wide)))\(comp.city.isEmpty ? "" : " · \(comp.city)")")
                    .font(.caption)
                    .foregroundColor(Color.textSecondary)
                if !comp.targetCategories.isEmpty {
                    Text(comp.shownCategories.joined(separator: " · "))
                        .font(.caption2.weight(.medium))
                        .foregroundColor(Color.gold300.opacity(0.85))
                }
                KSISChangeNotice(competition: comp)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .plannerCard()
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .contextMenu {
            ForEach(CompetitionIntent.allCases) { intent in
                Button(intent.title) { comp.setIntent(intent, context: modelContext) }
            }
            Button(role: .destructive) { pendingDelete = comp } label: { Label("Zmazať", systemImage: "trash") }
        }
    }

}

// MARK: - What the dancer decided
/// Idem, Zvažujem or Neidem, one tap: where a competition added from KSIS gets decided, under its card in Kalendár and
/// in the box that confirms Pridať. Reminders come with Idem.
struct CompetitionIntentPicker: View {
    let competition: PlannedCompetition

    @Environment(\.modelContext) private var modelContext
    @State private var decidedTick = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                ForEach([CompetitionIntent.going, .interested, .declined]) { intent in
                    Button { choose(intent) } label: {
                        FilterChip(title: intent.title, isOn: competition.intent == intent)
                    }
                    .buttonStyle(.pressable)
                }
            }
            if competition.intent == .interested {
                Text("Vyber, či ideš. Pripomienky dostaneš, keď dáš Idem.")
                    .font(.caption2)
                    .foregroundColor(Color.textSecondary)
                    .transition(.opacity)
            }
        }
        .sensoryFeedback(.selection, trigger: decidedTick)
    }

    private func choose(_ intent: CompetitionIntent) {
        guard competition.intent != intent else { return }
        withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) { competition.setIntent(intent, context: modelContext) }
        decidedTick += 1
    }
}

/// "Idem", "Zvažujem" or "Neidem" as a small capsule.
struct CompetitionIntentChip: View {
    let intent: CompetitionIntent

    var body: some View {
        Text(intent.title)
            .font(.caption2.weight(.bold))
            .foregroundColor(textColor)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(fill, in: Capsule())
    }

    private var fill: Color {
        switch intent {
        case .going: return Color.gold400
        case .interested: return Color.gold500.opacity(0.14)
        case .declined: return Color.white.opacity(0.08)
        }
    }

    private var textColor: Color {
        switch intent {
        case .going: return Color.obsidian900
        case .interested: return Color.gold300
        case .declined: return Color.white.opacity(0.5)
        }
    }
}

// MARK: - What KSIS changed
/// What KSIS has changed about a competition planned from its calendar, as of the last read: the competition cancelled,
/// the dancer's category gone from the list, and KSIS's own "Pozor zmena" line. Nothing when nothing changed.
struct KSISChangeNotice: View {
    let competition: PlannedCompetition

    @ObservedObject private var calendar = KSISCalendarStore.shared

    var body: some View {
        let lines = Self.lines(for: competition, event: calendar.event(propId: competition.ksisPropId))
        if !lines.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(lines, id: \.self) { line in
                    KSISEventNote(text: line)
                        .font(.caption.weight(.semibold))
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            // The words appear once the card has made room for them.
            .transition(.opacity.animation(.easeIn(duration: 0.25).delay(0.12)))
        }
    }

    /// What to say, the most important first. Nothing for a competition turned down or already danced, or one the last
    /// read does not have.
    static func lines(for competition: PlannedCompetition, event: KSISEvent?) -> [String] {
        guard let event, competition.intent != .declined,
              PlannerCalendar.startOfDay(competition.date) >= PlannerCalendar.startOfDay(Date()) else { return [] }
        var lines: [String] = []
        if event.isCancelled {
            lines.append(String(localized: "KSIS súťaž zrušil."))
        } else {
            let gone = event.missing(from: competition.targetCategories)
            if !gone.isEmpty { lines.append(String(localized: "V KSIS už nie je tvoja kategória: \(gone.joined(separator: ", ")).")) }
        }
        if let note = event.note { lines.append(note) }
        return lines
    }
}

// MARK: - Editor
struct CompetitionEditorSheet: View {
    let competition: PlannedCompetition?
    /// Day to start from when adding (a day tapped in the calendar).
    var initialDate: Date? = nil

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var calendar = KSISCalendarStore.shared
    @ObservedObject private var manager = CompetitionManager.shared
    @Query private var planned: [PlannedCompetition]

    @State private var name = ""
    @State private var city = ""
    @State private var date = Date()
    @State private var discipline = "Štandard"
    @State private var intent: CompetitionIntent = .interested
    @State private var inCalendar = false
    @State private var saveTick = 0
    @State private var loaded: String?
    /// Categories from KSIS ("Dospelí D ŠTT") stay as they are unless the discipline is changed here.
    @State private var loadedDiscipline: String?
    /// The competition picked from what KSIS offers.
    @State private var picked: KSISEvent?
    @State private var pickTick = 0

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var couple: UserCouple? { manager.coupleWithClass }

    /// What the last KSIS read has for the chosen day or the name typed so far, less what is already in Kalendár. Only a
    /// new competition is offered any: one already there is changed, not found again.
    private var suggestions: [KSISEvent] {
        guard competition == nil else { return [] }
        return KSISEvent.matches(typed: name, on: date, in: calendar.events.filter { !isPlanned($0) })
    }

    /// Kalendár has it already: the same KSIS number, or the same name on the same day.
    private func isPlanned(_ event: KSISEvent) -> Bool {
        planned.contains { plan in
            if let propId = event.propId, plan.ksisPropId == propId { return true }
            guard let day = event.dateValue else { return false }
            return plan.name == event.name && PlannerCalendar.calendar.isDate(plan.date, inSameDayAs: day)
        }
    }

    /// The KSIS competition this one is linked to: the one picked, for as long as the name and the day are still its own.
    private var linked: KSISEvent? {
        guard let picked, let day = picked.dateValue, trimmedName == picked.name,
              PlannerCalendar.calendar.isDate(day, inSameDayAs: date) else { return nil }
        return picked
    }

    private var signature: String {
        [name, city, "\(date.timeIntervalSince1970)", discipline, intent.rawValue, "\(inCalendar)"].joined(separator: "|")
    }

    var body: some View {
        let offered = suggestions
        PlannerEditorScaffold(
            title: competition == nil ? String(localized: "Nová súťaž") : String(localized: "Upraviť súťaž"),
            canSave: !trimmedName.isEmpty,
            disabledHint: String(localized: "Doplň názov súťaže."),
            hasChanges: loaded.map { $0 != signature } ?? false,
            onSave: save,
            delete: competition.map { competition in
                PlannerEditorDelete(
                    buttonTitle: String(localized: "Zmazať súťaž"),
                    question: String(localized: "Zmazať súťaž?"),
                    message: String(localized: "Zmizne z Encore aj z Apple Kalendára."),
                    actions: [.init(title: String(localized: "Zmazať")) { competition.delete(in: modelContext) }]
                )
            }
        ) {
            PlannerFormSection(title: String(localized: "SÚŤAŽ"), systemImage: "trophy.fill") {
                PlannerTextField(placeholder: String(localized: "Názov (napr. Grand Prix Žilina)"), text: $name, systemImage: "textformat")
                KSISSuggestions(events: offered, couple: couple, linked: linked, pick: pick)
                PlannerTextField(placeholder: String(localized: "Mesto"), text: $city, systemImage: "mappin.and.ellipse")
                PlannerDateRow(title: String(localized: "Dátum"), systemImage: "calendar", date: $date)
                PlannerChoice(options: PlannerDisciplineChoice.competition, selection: $discipline)
            }

            PlannerFormSection(title: String(localized: "MOJA ÚČASŤ"), systemImage: "flag.fill") {
                PlannerChoice(
                    options: CompetitionIntent.allCases.map { ($0, $0.title) },
                    selection: $intent
                )
                PlannerCalendarToggle(
                    subtitle: intent == .declined
                        ? String(localized: "Pri Neidem súťaž v Apple Kalendári nebude.")
                        : String(localized: "Celodenná udalosť s pripomienkou deň vopred."),
                    isOn: $inCalendar
                )
                .disabled(intent == .declined)
                .opacity(intent == .declined ? 0.5 : 1)
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: offered.map(\.id))
        .sensoryFeedback(.success, trigger: saveTick)
        .sensoryFeedback(.selection, trigger: pickTick)
        .onAppear(perform: load)
    }

    /// A competition from KSIS fills the form as typing would. Saved as it was picked, it is linked to KSIS: its Propozície,
    /// the entries and what KSIS changes then follow it. A second tap lets go; the fields stay as they are.
    private func pick(_ event: KSISEvent) {
        guard let day = event.dateValue else { return }
        if linked?.id == event.id {
            picked = nil
        } else {
            picked = event
            name = event.name
            city = event.venue.isEmpty ? (event.city ?? "") : event.venue
            date = day
            let mine = event.categories(for: couple)
            if !mine.isEmpty { discipline = PlannerDisciplineChoice.competitionValue(from: mine) }
        }
        pickTick += 1
    }

    private func load() {
        defer { loaded = signature }
        guard let competition else {
            if let initialDate { date = initialDate }
            return
        }
        name = competition.name
        city = competition.city
        date = competition.date
        discipline = PlannerDisciplineChoice.competitionValue(from: competition.targetCategories)
        intent = competition.intent
        inCalendar = competition.calendarEventId != nil
        loadedDiscipline = discipline
    }

    private func save() {
        let eventBefore = competition.map { [$0.name, $0.city, "\($0.date)", $0.targetCategories.joined()] }
        let target: PlannedCompetition
        if let competition {
            target = competition
        } else {
            target = PlannedCompetition(name: trimmedName, city: city, date: date)
            modelContext.insert(target)
        }
        target.name = trimmedName
        target.city = city.trimmingCharacters(in: .whitespacesAndNewlines)
        target.date = date
        if let propId = linked?.propId { target.ksisPropId = propId }
        // The categories KSIS lists for the couple stay as KSIS writes them while the discipline is the one they name.
        let kept = linked.map { $0.categories(for: couple) } ?? []
        if !kept.isEmpty, discipline == PlannerDisciplineChoice.competitionValue(from: kept) {
            target.targetCategories = kept
        } else if discipline != loadedDiscipline {
            target.targetCategories = PlannerDisciplineChoice.competitionCategories(for: discipline)
        }
        target.intent = intent
        modelContext.saveOrLog()
        saveTick += 1

        // Neidem takes the competition out of Apple Calendar, like Nejdem does with a training.
        let wantsCalendar = inCalendar && intent != .declined
        let oldEventId = target.calendarEventId
        let eventChanged = eventBefore != [target.name, target.city, "\(target.date)", target.targetCategories.joined()]
        // Each wait below can be long (a permission question, Apple Calendar), and the competition may be deleted meanwhile.
        Task {
            if !NotificationManager.shared.isAuthorized {
                _ = await NotificationManager.shared.requestAuthorization()
            }
            if let oldEventId {
                // Unchanged and still wanted: keep the event as it is.
                guard !wantsCalendar || eventChanged else { return }
                // Changed or no longer wanted: remove it (a changed one is created again below).
                guard await CalendarExporter.shared.removeEvent(id: oldEventId), !target.isGone else { return }
                target.calendarEventId = nil
            }
            guard wantsCalendar, !target.isGone, let id = await CalendarExporter.shared.export(competition: target) else {
                modelContext.saveOrLog()
                return
            }
            if !target.isGone { target.calendarEventId = id }
            modelContext.saveOrLog()
        }
        dismiss()
    }
}

// MARK: - Found in KSIS
/// What the last KSIS read has for the day or the name typed, to pick instead of typing the rest. It sits right under
/// the name, where the dancer is typing, and nothing is shown when KSIS has nothing for them.
private struct KSISSuggestions: View {
    let events: [KSISEvent]
    let couple: UserCouple?
    /// The one the form is linked to as it stands.
    let linked: KSISEvent?
    let pick: (KSISEvent) -> Void

    var body: some View {
        if !events.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("NÁJDENÉ V KSIS")
                    .font(.system(.caption2, design: .rounded).weight(.black))
                    .tracking(1)
                    .foregroundColor(Color.gold400)
                    .accessibilityAddTraits(.isHeader)
                VStack(spacing: 0) {
                    ForEach(events) { event in
                        Button { pick(event) } label: {
                            KSISEventRow(event: event, couple: couple, intent: nil)
                                .overlay(alignment: .trailing) {
                                    if linked?.id == event.id {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundColor(Color.gold400)
                                            .padding(.trailing, 14)
                                            .transition(.scale(scale: 0.3).combined(with: .opacity))
                                            .accessibilityHidden(true)
                                    }
                                }
                        }
                        .buttonStyle(.pressable(scale: 0.98))
                        .accessibilityAddTraits(linked?.id == event.id ? .isSelected : [])
                        if event.id != events.last?.id { HomeRowDivider() }
                    }
                }
                .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.white.opacity(0.08), lineWidth: 1))
                Group {
                    if linked == nil {
                        Text("Ťukni na súťaž a vyplní sa z KSIS.")
                    } else {
                        Text("Prepojené s KSIS. Propozície a zmeny uvidíš pri súťaži.")
                    }
                }
                .font(.caption)
                .foregroundColor(Color.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            }
            .transition(.opacity.combined(with: .move(edge: .top)))
        }
    }
}

/// "🏆 3. z 12" on a planned competition that was danced and saved from KSIS.
struct DancedPlaceChip: View {
    let place: String

    var body: some View {
        Label(place, systemImage: "trophy.fill")
            .font(.caption2.weight(.bold))
            .foregroundColor(Color.obsidian900)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Color.gold400, in: Capsule())
            .transition(.scale.combined(with: .opacity))
    }
}

extension PlannedCompetition {
    /// KSIS results danced on the day of this competition. The name is not compared: what the dancer typed
    /// rarely matches the KSIS title.
    func dancedResults(in results: [CompetitionResult]) -> [CompetitionResult] {
        results.filter { result in
            guard let date = result.dateValue else { return false }
            return PlannerCalendar.calendar.isDate(date, inSameDayAs: self.date)
        }
    }

    /// The best place of the day ("3. z 12"), shown instead of Idem once the competition is danced.
    func dancedPlaceLine(in results: [CompetitionResult]) -> String? {
        dancedResults(in: results).min { ($0.placement ?? Int.max) < ($1.placement ?? Int.max) }?.placeLine
    }

    /// Links past competitions to the KSIS competition saved for the same day (`ksisCompetitionId`).
    static func linkDanced(_ competitions: [PlannedCompetition], to results: [CompetitionResult], context: ModelContext) {
        let today = PlannerCalendar.startOfDay(Date())
        var changed = false
        for competition in competitions where competition.ksisCompetitionId == nil && competition.date < today {
            guard let result = competition.dancedResults(in: results).first(where: \.hasKSISPage) else { continue }
            competition.ksisCompetitionId = String(result.sutazId)
            changed = true
        }
        if changed { context.saveOrLog() }
    }

    /// A competition from KSIS in Kalendár: the one already planned with its KSIS id (KSIS may rename it), or for that day
    /// under that name, or a new one. A new one starts as `intent`, undecided unless the dancer is registered in KSIS;
    /// one already there keeps what the dancer decided, except that being registered means going.
    static func addFromKSIS(name: String, venue: String, date: Date, categories: [String], propId: Int? = nil,
                            intent: CompetitionIntent = .interested, context: ModelContext) {
        let samePropId = propId.flatMap { id in
            try? context.fetch(FetchDescriptor<PlannedCompetition>(predicate: #Predicate { $0.ksisPropId == id })).first
        }
        let sameName = (try? context.fetch(FetchDescriptor<PlannedCompetition>(predicate: #Predicate { $0.name == name }))) ?? []
        let competition: PlannedCompetition
        if let existing = samePropId ?? sameName.first(where: { PlannerCalendar.calendar.isDate($0.date, inSameDayAs: date) }) {
            competition = existing
            if intent == .going { competition.intent = .going }
        } else {
            competition = PlannedCompetition(name: name, city: venue, date: date)
            competition.intent = intent
            context.insert(competition)
        }
        if !categories.isEmpty { competition.targetCategories = categories }
        competition.ksisPropId = propId ?? competition.ksisPropId
        context.saveOrLog()
    }

    /// KSIS moved a competition planned from its calendar: the plan follows, and so does its event in Apple Calendar.
    /// The name stays as the dancer has it.
    static func follow(_ events: [KSISEvent], context: ModelContext) {
        let byPropId = Dictionary(events.compactMap { event in event.propId.map { ($0, event) } }, uniquingKeysWith: { first, _ in first })
        let planned = (try? context.fetch(FetchDescriptor<PlannedCompetition>(predicate: #Predicate { $0.ksisPropId != nil }))) ?? []
        var changed = false
        for competition in planned {
            guard let propId = competition.ksisPropId, let event = byPropId[propId], let date = event.dateValue else { continue }
            guard !PlannerCalendar.calendar.isDate(competition.date, inSameDayAs: date) else { continue }
            competition.date = date
            changed = true
            if let eventId = competition.calendarEventId {
                Task {
                    guard await CalendarExporter.shared.removeEvent(id: eventId), !competition.isGone else { return }
                    let newEventId = await CalendarExporter.shared.export(competition: competition)
                    guard !competition.isGone else { return }
                    competition.calendarEventId = newEventId
                    context.saveOrLog()
                }
            }
        }
        if changed { context.saveOrLog() }
    }

    /// Neidem also takes the competition out of Apple Calendar; switching back does not add it again on its own.
    func setIntent(_ newIntent: CompetitionIntent, context: ModelContext) {
        intent = newIntent
        context.saveOrLog()
        guard newIntent == .declined, let eventId = calendarEventId else { return }
        Task {
            guard await CalendarExporter.shared.removeEvent(id: eventId), !isGone else { return }
            calendarEventId = nil
            context.saveOrLog()
        }
    }

    /// Deletes the competition here and its event in Apple Calendar.
    func delete(in context: ModelContext) {
        if let eventId = calendarEventId {
            Task { _ = await CalendarExporter.shared.removeEvent(id: eventId) }
        }
        context.delete(self)
        context.saveOrLog()
    }
}
