import Combine
import SwiftUI
import SwiftData

// MARK: - Shared card look for the planner
/// The §1A glass card with the planner's inner padding.
extension View {
    func plannerCard(cornerRadius: CGFloat = 18) -> some View {
        padding(14).homeCard(cornerRadius: cornerRadius)
    }
}

func plannerSectionTitle(_ text: String) -> some View {
    Text(text)
        .font(.system(.caption, design: .rounded).weight(.black))
        .foregroundColor(Color.gold400)
        .tracking(1.4)
        .accessibilityAddTraits(.isHeader)
}

// MARK: - Kalendár tab
/// Third dock tab: the month with the chosen day (today first) and what matters now, and the weekly rhythm.
struct DancePlannerView: View {
    enum Section: String, CaseIterable, Identifiable {
        case calendar, routine
        var id: String { rawValue }
        var title: String { self == .calendar ? String(localized: "Kalendár") : String(localized: "Režim") }
    }

    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: \TrainingCadence.startMinutes) private var cadences: [TrainingCadence]
    @Query(sort: \TrainingLogEntry.day, order: .reverse) private var logs: [TrainingLogEntry]
    @Query(sort: \PlannedCompetition.date) private var competitions: [PlannedCompetition]
    @Query(sort: \PlannedSession.start) private var sessions: [PlannedSession]
    @Query private var priorities: [LessonPriority]
    @ObservedObject private var subscriptionManager = SubscriptionManager.shared

    @State private var section: Section = .calendar
    /// The day the calendar shows, and what Pridať in the header adds to.
    @State private var selectedDay: Date? = PlannerCalendar.startOfDay(Date())
    @State private var adding: NewPlanItem?
    @Namespace private var sectionNamespace
    @Environment(\.modelContext) private var modelContext
    @ObservedObject private var router = PlannerRouter.shared
    @State private var debriefEntry: TrainingLogEntry?
    /// Rebuilds the sections when the day changes while the app is open (midnight) or comes back the next day.
    @State private var today = PlannerCalendar.startOfDay(Date())

    /// Changes whenever something that affects notifications changes.
    /// The reminder before a training with the open Top 3 is part of Plus.
    private var remindsFocus: Bool { subscriptionManager.currentTier >= .plus }

    private func reschedule() async {
        await PlannerNotifications.reschedule(cadences: cadences, logs: logs, competitions: competitions, sessions: sessions,
                                              priorities: priorities, remindsFocus: remindsFocus)
    }

    private var planSignature: String {
        let c = cadences.map { "\($0.id)\($0.weekday)\($0.startMinutes)\($0.durationMinutes)\($0.isEnabled)" }
        let l = logs.filter { $0.status == .skipped }.map { "\($0.id)" }
        let k = competitions.map { "\($0.id)\($0.date.timeIntervalSince1970)\($0.intentRaw)" }
        let s = sessions.map { "\($0.id)\($0.start.timeIntervalSince1970)\($0.durationMinutes)\($0.goal)" }
        // Open Top 3 and Plus change what the reminder before a training says.
        let p = priorities.filter(\.isOpen).map { "\($0.id)\($0.text)" } + ["\(remindsFocus)"]
        return (c + l + k + s + p).joined(separator: "|")
    }

    var body: some View {
        NavigationStack {
            ZStack {
                EllegancePageBackground()

                VStack(spacing: 14) {
                    header
                    sectionSwitcher

                    ScrollView(.vertical, showsIndicators: false) {
                        Group {
                            switch section {
                            case .calendar:
                                VStack(alignment: .leading, spacing: 24) {
                                    PlannerCalendarView(
                                        cadences: cadences,
                                        logs: logs,
                                        competitions: competitions,
                                        sessions: sessions,
                                        selectedDay: $selectedDay,
                                        adding: $adding,
                                        onOpenRoutine: { section = .routine }
                                    )
                                    PlannerTodayView(hasPlan: !(cadences.isEmpty && sessions.isEmpty && competitions.isEmpty))
                                    PlannerCompetitionsView(competitions: competitions, part: .upcoming)
                                    PlannerWeekSummary(cadences: cadences, sessions: sessions, logs: logs)
                                    PlannerCompetitionsView(competitions: competitions, part: .past)
                                }
                            case .routine:
                                PlannerRoutineView(cadences: cadences)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 120)
                        .railEnd()
                        .transition(.opacity)
                        .id(today)
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .plannerSectionRail(dayIsToday: dayIsToday)
                }
                .padding(.top, 8)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .task(id: planSignature) { await reschedule() }
        .onChange(of: scenePhase) { _, phase in
            // Reminders are planned again by the app itself whenever it opens (EncoreApp).
            guard phase == .active else { return }
            refreshDay()
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
            refreshDay()
        }
        .sensoryFeedback(.selection, trigger: section)
        .onChange(of: router.pending, initial: true) { _, request in
            guard let request else { return }
            router.pending = nil
            open(request)
        }
        .sheet(item: $debriefEntry) { DebriefSheet(entry: $0).presentationDetents([.large]) }
    }

    private func refreshDay() {
        let now = PlannerCalendar.startOfDay(Date())
        if now != today { today = now }
    }

    /// Opens the reflection of the training a notification was about (if it still exists).
    private func open(_ request: PlannerOpenRequest) {
        switch request.target {
        case .weekly(let cadenceId, let day):
            guard let cadence = cadences.first(where: { $0.id == cadenceId }) else { return }
            debriefEntry = PlannerAttendance.entryCreatingIfNeeded(cadence: cadence, on: day, in: logs, context: modelContext)
        case .session(let id):
            guard let session = sessions.first(where: { $0.id == id }) else { return }
            debriefEntry = PlannerAttendance.entryCreatingIfNeeded(session: session, in: logs, context: modelContext)
        }
    }

    /// What a dancer comes here to do is up here: Pridať (to the chosen day) and the list of competitions from KSIS.
    private var header: some View {
        HStack(spacing: 8) {
            Text("KALENDÁR")
                .font(.system(.footnote, design: .rounded).weight(.black))
                .foregroundColor(.white)
                .tracking(2.6)
            Spacer(minLength: 8)
            if section == .calendar {
                ksisListButton
                addMenu
            }
        }
        .padding(.leading, 24)
        .padding(.trailing, 20)
        .padding(.top, 6)
    }

    /// What KSIS announces, with Pridať sending a competition to the Kalendár.
    private var ksisListButton: some View {
        NavigationLink { KSISCalendarView() } label: {
            Label("Súťaže z KSIS", systemImage: "calendar")
                .font(.caption.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .foregroundColor(Color.gold400)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.white.opacity(0.08), in: Capsule())
                .overlay(Capsule().stroke(Color.gold400.opacity(0.4), lineWidth: 0.5))
                .frame(minHeight: 44)
        }
        .buttonStyle(.pressable)
        .layoutPriority(1)
        .accessibilityIdentifier("plan.calendar.ksis")
    }

    private var addMenu: some View {
        Menu {
            Button { add(.solo) } label: { Label("Samotréning", systemImage: "figure.dance") }
            Button { add(.lesson) } label: { Label("Lekcia", systemImage: "person.2.fill") }
            Button { add(.competition) } label: { Label(String(localized: "Súťaž"), systemImage: "trophy.fill") }
            Button { add(.weekly) } label: { Label("Týždenný tréning", systemImage: "repeat") }
        } label: {
            Label("Pridať", systemImage: "plus")
                .font(.caption.weight(.bold))
                .foregroundColor(Color.obsidian900)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.gold400, in: Capsule())
                .frame(minHeight: 44)
        }
        .layoutPriority(1)
        .accessibilityIdentifier("plan.calendar.add")
        .tourTarget(.calendarAdd)
    }

    private func add(_ kind: NewPlanItem.Kind) {
        adding = NewPlanItem(kind: kind, day: selectedDay ?? today)
    }

    /// What the rail calls the part with the chosen day.
    private var dayIsToday: Bool { selectedDay.map(PlannerCalendar.calendar.isDateInToday) ?? false }

    private var sectionSwitcher: some View {
        HStack(spacing: 8) {
            ForEach(Section.allCases) { item in
                let isSelected = section == item
                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.8)) { section = item }
                } label: {
                    Text(item.title)
                        .font(.footnote.weight(isSelected ? .bold : .medium))
                        .foregroundColor(isSelected ? .white : Color.white.opacity(0.6))
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity)
                        .background {
                            ZStack {
                                Capsule().fill(Color.white.opacity(0.04))
                                if isSelected {
                                    Capsule()
                                        .fill(Color.white.opacity(0.12))
                                        .matchedGeometryEffect(id: "plannerSection", in: sectionNamespace)
                                }
                            }
                        }
                        .overlay(
                            Capsule().stroke(
                                isSelected ? Color.gold400.opacity(0.4) : Color.white.opacity(0.08),
                                lineWidth: 1
                            )
                        )
                }
                .buttonStyle(.pressable)
            }
        }
        .tourTarget(.calendarMode)
        .padding(.horizontal, 20)
    }
}
