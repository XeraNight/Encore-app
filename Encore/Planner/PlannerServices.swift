import Combine
import Foundation
import SwiftData
import EventKit
import OSLog
import UserNotifications

// MARK: - Opening a training from its notification
/// The training a "Tréning skončil" notification belongs to. Tapping it opens that training's reflection.
nonisolated struct PlannerOpenRequest: Equatable, Sendable {
    enum Target: Equatable, Sendable {
        case weekly(cadenceId: UUID, day: Date)
        case session(UUID)
    }

    let target: Target

    fileprivate static let cadenceKey = "plan.cadence"
    fileprivate static let dayKey = "plan.day"
    fileprivate static let sessionKey = "plan.session"

    init(target: Target) {
        self.target = target
    }

    init?(userInfo: [AnyHashable: Any]) {
        if let id = (userInfo[Self.sessionKey] as? String).flatMap(UUID.init(uuidString:)) {
            target = .session(id)
        } else if let id = (userInfo[Self.cadenceKey] as? String).flatMap(UUID.init(uuidString:)),
                  let day = userInfo[Self.dayKey] as? Double {
            target = .weekly(cadenceId: id, day: Date(timeIntervalSince1970: day))
        } else {
            return nil
        }
    }

    var userInfo: [String: Any] {
        switch target {
        case .weekly(let cadenceId, let day):
            return [Self.cadenceKey: cadenceId.uuidString, Self.dayKey: day.timeIntervalSince1970]
        case .session(let id):
            return [Self.sessionKey: id.uuidString]
        }
    }

    /// The same as a link, for the training card on the Lock Screen: encore://plan?cadence=…&day=… or ?session=….
    init?(url: URL) {
        guard url.scheme == "encore", url.host == "plan",
              let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems else { return nil }
        let value = { (name: String) in items.first(where: { $0.name == name })?.value }
        if let id = value("session").flatMap(UUID.init(uuidString:)) {
            target = .session(id)
        } else if let id = value("cadence").flatMap(UUID.init(uuidString:)), let day = value("day").flatMap(Double.init) {
            target = .weekly(cadenceId: id, day: Date(timeIntervalSince1970: day))
        } else {
            return nil
        }
    }

    var url: URL? {
        var components = URLComponents()
        components.scheme = "encore"
        components.host = "plan"
        switch target {
        case .weekly(let cadenceId, let day):
            components.queryItems = [URLQueryItem(name: "cadence", value: cadenceId.uuidString),
                                     URLQueryItem(name: "day", value: String(Int(day.timeIntervalSince1970)))]
        case .session(let id):
            components.queryItems = [URLQueryItem(name: "session", value: id.uuidString)]
        }
        return components.url
    }
}

/// Hands a tapped notification over to the Kalendár tab, which may not exist yet (cold start, locked app).
@MainActor
final class PlannerRouter: ObservableObject {
    static let shared = PlannerRouter()
    @Published var pending: PlannerOpenRequest?
    private init() {}
}

// MARK: - What is to be reminded
/// Reminders collected first and then added: iOS keeps only the 64 soonest local notifications and drops the rest
/// without a word, so a busy training plan must not push a competition's reminders out.
struct PlannerReminderQueue {
    struct Item: Equatable {
        let id: String
        let title: String
        let body: String
        let date: Date
        let open: PlannerOpenRequest?
        let isCompetition: Bool

        static func == (lhs: Item, rhs: Item) -> Bool { lhs.id == rhs.id }
    }

    /// Below the system's 64, so the planner's other reminders have room too.
    static let limit = 60
    private(set) var items: [Item] = []

    mutating func add(id: String, title: String, body: String, at date: Date, open: PlannerOpenRequest? = nil,
                      isCompetition: Bool = false) {
        items.append(Item(id: id, title: title, body: body, date: date, open: open, isCompetition: isCompetition))
    }

    /// Every competition reminder first, then the soonest of the rest, at most `limit` in all.
    var kept: [Item] {
        items.sorted { ($0.isCompetition ? 0 : 1, $0.date) < ($1.isCompetition ? 0 : 1, $1.date) }.prefix(Self.limit).map { $0 }
    }
}

// MARK: - Local notifications for the planner
/// Plans notifications for the next two weeks (not a repeating weekly trigger) so that a day the
/// user skipped can be left out. Everything is local, so it works without a connection and on the Lock Screen.
/// Entry deadlines are not reminded: the coach enters the pair.
@MainActor
enum PlannerNotifications {
    private static let prefix = "plan."
    private static let horizonDays = 14

    /// Every reminder and the training card on the Lock Screen (another account, reminders turned off).
    static func cancelAll() async {
        await removePendingNotifications()
        await TrainingActivity.show(nil)
    }

    private static func removePendingNotifications() async {
        let center = UNUserNotificationCenter.current()
        let ids = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }

    /// Plans from what is stored on the iPhone. Runs whenever the app opens, so reminders keep coming even when
    /// Kalendár stays closed for weeks (each plan covers only 14 days ahead).
    static func rescheduleFromStore() async {
        await NotificationManager.shared.checkAuthorizationStatus()
        guard let context = AppContainer.shared?.mainContext else { return }
        do {
            let cadences = try context.fetch(FetchDescriptor<TrainingCadence>())
            let logs = try context.fetch(FetchDescriptor<TrainingLogEntry>())
            let competitions = try context.fetch(FetchDescriptor<PlannedCompetition>())
            let sessions = try context.fetch(FetchDescriptor<PlannedSession>())
            let priorities = try context.fetch(FetchDescriptor<LessonPriority>())
            await reschedule(cadences: cadences, logs: logs, competitions: competitions, sessions: sessions,
                             priorities: priorities, remindsFocus: SubscriptionManager.shared.currentTier >= .plus)
        } catch {
            Logger.general.error("Planning reminders failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    static func reschedule(
        cadences: [TrainingCadence],
        logs: [TrainingLogEntry],
        competitions: [PlannedCompetition],
        sessions: [PlannedSession],
        priorities: [LessonPriority] = [],
        remindsFocus: Bool = false
    ) async {
        let center = UNUserNotificationCenter.current()
        var queue = PlannerReminderQueue()
        guard NotificationManager.shared.isAuthorized, NotificationManager.shared.notificationsEnabled else {
            await cancelAll()
            return
        }
        // The card is not taken down here: TrainingActivity.show keeps it when the next training is the same.
        await removePendingNotifications()

        let cal = PlannerCalendar.calendar
        let now = Date()
        let today = PlannerCalendar.startOfDay(now)
        // A cancelled day needs no reminder, a day with its reflection already written neither.
        let settled = logs.filter { $0.status == .skipped || $0.status == .attended }
        let skipped = Set(settled.map { key(cadence: $0.cadenceId, day: $0.day) })
        var trainings: [UpcomingTraining] = []

        for offset in 0..<horizonDays {
            guard let day = cal.date(byAdding: .day, value: offset, to: today) else { continue }
            let weekday = PlannerCalendar.isoWeekday(of: day)

            for cadence in cadences where cadence.isEnabled && cadence.weekday == weekday {
                if skipped.contains(key(cadence: cadence.id, day: day)) { continue }
                trainings.append(UpcomingTraining(
                    reminderId: "\(prefix)before.\(cadence.id.uuidString).\(offset)",
                    title: cadence.title.isEmpty ? String(localized: "Tréning") : cadence.title,
                    start: PlannerCalendar.date(on: day, minutes: cadence.startMinutes),
                    end: PlannerCalendar.date(on: day, minutes: cadence.endMinutes),
                    focus: focus(category: cadence.danceCategory, priorities: remindsFocus ? priorities : []),
                    open: PlannerOpenRequest(target: .weekly(cadenceId: cadence.id, day: day))
                ))
                // Ask for the reflection 5 minutes after the session ends.
                let fire = PlannerCalendar.date(on: day, minutes: cadence.endMinutes + 5)
                guard fire > now else { continue }
                queue.add(
                    id: "\(prefix)debrief.\(cadence.id.uuidString).\(offset)",
                    title: String(localized: "Tréning skončil"),
                    body: String(localized: "Čo kľúčové ste dnes vylepšili? Zapíš to za 20 sekúnd."),
                    at: fire,
                    open: PlannerOpenRequest(target: .weekly(cadenceId: cadence.id, day: day))
                )
            }
        }

        let skippedSessions = Set(settled.compactMap(\.sessionId))
        let horizon = cal.date(byAdding: .day, value: horizonDays, to: today) ?? today
        for session in sessions where !skippedSessions.contains(session.id) && session.start < horizon {
            trainings.append(UpcomingTraining(
                reminderId: "\(prefix)before.\(session.id.uuidString)",
                title: session.displayTitle,
                start: session.start,
                end: session.end,
                focus: focus(category: session.danceCategory, priorities: remindsFocus ? priorities : []),
                open: PlannerOpenRequest(target: .session(session.id))
            ))
            let fire = session.end.addingTimeInterval(5 * 60)
            guard fire > now else { continue }
            // "Lekcia" and an own name have their own gender, so the title stays neutral.
            queue.add(
                id: "\(prefix)session.\(session.id.uuidString)",
                title: String(localized: "Tréning skončil"),
                body: session.goal.isEmpty
                    ? String(localized: "\(session.displayTitle): čo ste riešili? Zapíš to za 20 sekúnd.")
                    : String(localized: "\(session.displayTitle) · cieľ: \(session.goal). Ako to dopadlo?"),
                at: fire,
                open: PlannerOpenRequest(target: .session(session.id))
            )
        }

        // The next training appears as the Lock Screen card an hour before; the others get the notification.
        let next = trainings.filter { $0.end > now }.min { $0.start < $1.start }
        let shownAsCard = await TrainingActivity.show(next)
        for training in trainings where !(shownAsCard && training.reminderId == next?.reminderId) {
            addReminder(training, now: now, to: &queue)
        }

        for comp in competitions where comp.intent == .going {
            let day = PlannerCalendar.startOfDay(comp.date)
            let place = comp.city.isEmpty ? comp.name : "\(comp.name), \(comp.city)"
            let reminders: [(id: String, offset: Int, minutes: Int, title: String, body: String)] = [
                ("eve", -1, 18 * 60, String(localized: "Zajtra súťaž"), String(localized: "\(place). Zbaľ si tašku a priprav oblečenie.")),
                ("day", 0, 7 * 60, String(localized: "Dnes súťaž"), String(localized: "\(place). Držíme palce!")),
                ("after", 1, 10 * 60, String(localized: "Ulož si výsledok"), String(localized: "\(comp.name): výsledok a krížiky porotcov si uložíš v Súťažiach."))
            ]
            for reminder in reminders {
                guard let base = cal.date(byAdding: .day, value: reminder.offset, to: day) else { continue }
                let fire = PlannerCalendar.date(on: base, minutes: reminder.minutes)
                guard fire > now else { continue }
                queue.add(id: "\(prefix)\(reminder.id).\(comp.id.uuidString)", title: reminder.title, body: reminder.body,
                          at: fire, isCompetition: true)
            }
        }

        for item in queue.kept { add(item, center: center) }
    }

    /// An hour before a training.
    private static func addReminder(_ training: UpcomingTraining, now: Date, to queue: inout PlannerReminderQueue) {
        let fire = training.start.addingTimeInterval(-60 * 60)
        guard fire > now else { return }
        queue.add(id: training.reminderId, title: training.headline,
                  body: training.reminderText, at: fire)
    }

    /// On Plus a reminder says what to focus on: the open Top 3 of the dances trained that day.
    private static func focus(category: String, priorities: [LessonPriority]) -> String {
        let texts = priorities
            .filter { $0.isOpen && matches(dance: $0.danceName, category: category) }
            .sorted { ($0.createdAt, -$0.rank) > ($1.createdAt, -$1.rank) }
            .prefix(3)
            .map(\.text)
        return texts.isEmpty ? "" : String(localized: "Zameraj sa na: \(texts.joined(separator: " · "))")
    }

    /// "Standard" and "Latin" trainings remind only their dances; a mixed one all of them.
    private static func matches(dance: String, category: String) -> Bool {
        let isStandard = DanceNames.rank(dance) < 5
        switch category {
        case "Standard": return isStandard
        case "Latin": return !isStandard
        default: return true
        }
    }

    private static func key(cadence: UUID?, day: Date) -> String {
        "\(cadence?.uuidString ?? "-")|\(Int(PlannerCalendar.startOfDay(day).timeIntervalSince1970))"
    }

    private static func add(_ item: PlannerReminderQueue.Item, center: UNUserNotificationCenter) {
        let content = UNMutableNotificationContent()
        content.title = item.title
        content.body = item.body
        content.sound = .default
        if let open = item.open { content.userInfo = open.userInfo }

        let comps = PlannerCalendar.calendar.dateComponents([.year, .month, .day, .hour, .minute], from: item.date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        center.add(UNNotificationRequest(identifier: item.id, content: content, trigger: trigger))
    }
}

// MARK: - Going / cancelled for one day
/// Status of one training day, kept in `TrainingLogEntry`. Cancelling ("Nejdem") also takes that day out of
/// Apple Calendar, so it does not remind it; undoing puts it back.
@MainActor
enum PlannerAttendance {
    static func entry(cadence: TrainingCadence, on day: Date, in logs: [TrainingLogEntry]) -> TrainingLogEntry? {
        logs.first { $0.cadenceId == cadence.id && PlannerCalendar.calendar.isDate($0.day, inSameDayAs: day) }
    }

    static func entry(session: PlannedSession, in logs: [TrainingLogEntry]) -> TrainingLogEntry? {
        logs.first { $0.sessionId == session.id }
    }

    static func entryCreatingIfNeeded(cadence: TrainingCadence, on day: Date, in logs: [TrainingLogEntry],
                                      context: ModelContext) -> TrainingLogEntry {
        if let existing = entry(cadence: cadence, on: day, in: logs) { return existing }
        let created = TrainingLogEntry(day: PlannerCalendar.startOfDay(day), cadenceId: cadence.id, title: cadence.title)
        context.insert(created)
        return created
    }

    static func entryCreatingIfNeeded(session: PlannedSession, in logs: [TrainingLogEntry],
                                      context: ModelContext) -> TrainingLogEntry {
        if let existing = entry(session: session, in: logs) { return existing }
        let created = TrainingLogEntry(day: PlannerCalendar.startOfDay(session.start), cadenceId: nil, title: session.displayTitle)
        created.sessionId = session.id
        context.insert(created)
        return created
    }

    static func setStatus(_ status: TrainingStatus, cadence: TrainingCadence, on day: Date,
                          logs: [TrainingLogEntry], context: ModelContext) {
        let entry = entryCreatingIfNeeded(cadence: cadence, on: day, in: logs, context: context)
        let wasSkipped = entry.status == .skipped
        entry.status = status
        context.saveOrLog()

        if status == .skipped, !wasSkipped {
            Task {
                if let single = entry.calendarEventId {
                    if await CalendarExporter.shared.removeEvent(id: single), !entry.isGone { entry.calendarEventId = nil }
                } else if let series = cadence.calendarEventId {
                    _ = await CalendarExporter.shared.removeOccurrence(seriesId: series, on: day)
                }
                context.saveOrLog()
            }
        } else if wasSkipped, status != .skipped, cadence.calendarEventId != nil, entry.calendarEventId == nil,
                  PlannerCalendar.date(on: day, minutes: cadence.startMinutes) > Date() {
            Task {
                let eventId = await CalendarExporter.shared.export(cadence: cadence, on: day)
                guard !entry.isGone else { return }
                entry.calendarEventId = eventId
                context.saveOrLog()
            }
        }
    }

    static func setStatus(_ status: TrainingStatus, session: PlannedSession,
                          logs: [TrainingLogEntry], context: ModelContext) {
        let entry = entryCreatingIfNeeded(session: session, in: logs, context: context)
        let wasSkipped = entry.status == .skipped
        entry.status = status
        context.saveOrLog()

        if status == .skipped, !wasSkipped, let eventId = session.calendarEventId {
            Task {
                guard await CalendarExporter.shared.removeEvent(id: eventId), !session.isGone, !entry.isGone else { return }
                session.calendarEventId = nil
                entry.calendarEventId = eventId
                context.saveOrLog()
            }
        } else if wasSkipped, status != .skipped, entry.calendarEventId != nil, session.start > Date() {
            Task {
                let eventId = await CalendarExporter.shared.export(session: session)
                guard !session.isGone, !entry.isGone else { return }
                session.calendarEventId = eventId
                entry.calendarEventId = nil
                context.saveOrLog()
            }
        }
    }
}

// MARK: - Apple Calendar export (EventKit)
/// Creates events in the app's own crimson calendar "Encore", so trainings and competitions stand out and can be
/// hidden at once. Making that calendar needs full access; with write-only access the events go to the default
/// calendar. The app only ever touches events it created itself.
@MainActor
final class CalendarExporter {
    static let shared = CalendarExporter()
    private let store = EKEventStore()
    private init() {}

    /// Every event the app creates carries one of these lines, so it can find and remove only its own events later.
    /// The line is written in the app's language and looked for in both: an event made before a change of language, or
    /// on an iPhone in the other language, stays the app's own.
    private struct Marker {
        let slovak: String
        let english: String
        var line: String { AppLanguage.isSlovak ? slovak : english }
        func marks(_ notes: String?) -> Bool { notes.map { $0.contains(slovak) || $0.contains(english) } ?? false }
    }
    private static let trainingMarker = Marker(slovak: "Encore · týždenný tréning", english: "Encore · weekly training")
    private static let competitionMarker = Marker(slovak: "Encore · súťaž", english: "Encore · competition")
    private static let sessionMarker = Marker(slovak: "Encore · tréning", english: "Encore · training")

    private static let calendarName = "Encore"
    private static let calendarIdKey = "encore.calendar.id"
    /// Set once the events made before the Encore calendar were moved into it on this iPhone.
    private static let movedKey = "encore.calendar.movedOwnEvents"
    /// Encore Crimson, the bright one, readable among Apple Calendar's colours.
    private static let crimson = CGColor(red: 154 / 255, green: 13 / 255, blue: 31 / 255, alpha: 1)

    private func requestAccess() async -> Bool {
        (try? await store.requestWriteOnlyAccessToEvents()) ?? false
    }

    /// Asks for access when the dancer switches "V Apple Kalendári" on, so a refusal can be shown right there.
    func canAddEvents() async -> Bool {
        await targetCalendar() != nil
    }

    /// Where a new event goes: the Encore calendar, or the default one with write-only access; nil without access.
    /// Adding events is asked first and the Encore calendar (full access) on top of it: a no to the second keeps the
    /// first, while a no to full access asked alone would leave no calendar at all.
    private func targetCalendar() async -> EKCalendar? {
        if EKEventStore.authorizationStatus(for: .event) == .notDetermined {
            guard await requestAccess() else { return nil }
        }
        if await requestFullAccess() { return encoreCalendar() ?? store.defaultCalendarForNewEvents }
        return await requestAccess() ? store.defaultCalendarForNewEvents : nil
    }

    /// The crimson Encore calendar: the one saved, the one made before (a reinstall, another iPhone on the same
    /// iCloud), or a new one next to the default calendar, on the iPhone itself when that account cannot add one.
    private func encoreCalendar() -> EKCalendar? {
        // Right after full access is given, this store may not see the accounts and calendars yet.
        store.refreshSourcesIfNecessary()
        let defaults = UserDefaults.standard
        var calendar = defaults.string(forKey: Self.calendarIdKey).flatMap(store.calendar(withIdentifier:))
            ?? store.calendars(for: .event).first { $0.title == Self.calendarName && $0.allowsContentModifications }
        if calendar == nil {
            let sources = [store.defaultCalendarForNewEvents?.source, store.sources.first { $0.sourceType == .local }]
            for source in sources.compactMap({ $0 }) {
                let made = EKCalendar(for: .event, eventStore: store)
                made.title = Self.calendarName
                made.cgColor = Self.crimson
                made.source = source
                do {
                    try store.saveCalendar(made, commit: true)
                    calendar = made
                    break
                } catch {
                    Logger.general.warning("Encore calendar not created: \(error.localizedDescription, privacy: .public)")
                }
            }
        }
        guard let calendar else { return nil }
        defaults.set(calendar.calendarIdentifier, forKey: Self.calendarIdKey)
        if !defaults.bool(forKey: Self.movedKey) {
            moveOwnEvents(into: calendar)
            defaults.set(true, forKey: Self.movedKey)
        }
        return calendar
    }

    /// Once per iPhone: the events made before move into the Encore calendar, competitions without the trophy they
    /// had. A weekly series moves whole from its first date. Stored event ids follow, so removing still finds them.
    private func moveOwnEvents(into calendar: EKCalendar) {
        let cal = PlannerCalendar.calendar
        let start = cal.date(byAdding: .year, value: -1, to: Date()) ?? Date()
        let end = cal.date(byAdding: .year, value: 2, to: Date()) ?? Date()
        let markers = [Self.trainingMarker, Self.competitionMarker, Self.sessionMarker]
        let own = store.events(matching: store.predicateForEvents(withStart: start, end: end, calendars: nil)).filter { event in
            event.calendar.calendarIdentifier != calendar.calendarIdentifier && markers.contains { $0.marks(event.notes) }
        }
        var seen = Set<String>()
        var renamed: [String: String] = [:]
        for occurrence in own where seen.insert(occurrence.calendarItemIdentifier).inserted {
            guard let oldId = occurrence.eventIdentifier, let event = store.event(withIdentifier: oldId) else { continue }
            event.calendar = calendar
            if event.title.hasPrefix("🏆 ") { event.title = String(event.title.dropFirst(2)) }
            if let newId = save(event), newId != oldId { renamed[oldId] = newId }
        }
        if !renamed.isEmpty { Self.updateStoredIds(renamed) }
    }

    private static func updateStoredIds(_ renamed: [String: String]) {
        guard let context = AppContainer.shared?.mainContext else { return }
        func update<M: PersistentModel>(_ type: M.Type, _ id: ReferenceWritableKeyPath<M, String?>) {
            for model in (try? context.fetch(FetchDescriptor<M>())) ?? [] {
                if let old = model[keyPath: id], let new = renamed[old] { model[keyPath: id] = new }
            }
        }
        update(TrainingCadence.self, \.calendarEventId)
        update(TrainingLogEntry.self, \.calendarEventId)
        update(PlannedCompetition.self, \.calendarEventId)
        update(PlannedSession.self, \.calendarEventId)
        context.saveOrLog()
    }

    /// Removing needs full access. The app only touches events it created itself (by stored id or by the
    /// marker line above) and never reads or changes any other event.
    private func requestFullAccess() async -> Bool {
        (try? await store.requestFullAccessToEvents()) ?? false
    }

    /// Returns the event identifier, or nil when access was denied or saving failed.
    func export(competition: PlannedCompetition) async -> String? {
        // The wait for access can be long (a permission question): the competition may be deleted meanwhile.
        guard let calendar = await targetCalendar(), !competition.isGone else { return nil }
        let event = EKEvent(eventStore: store)
        event.calendar = calendar
        event.title = competition.name
        event.location = competition.city.isEmpty ? nil : competition.city
        event.isAllDay = true
        event.startDate = PlannerCalendar.startOfDay(competition.date)
        event.endDate = event.startDate
        var notes = [Self.competitionMarker.line]
        if !competition.targetCategories.isEmpty {
            notes.append(String(localized: "Kategórie: \(competition.shownCategories.joined(separator: ", "))"))
        }
        event.notes = notes.joined(separator: "\n")
        event.addAlarm(EKAlarm(relativeOffset: -24 * 60 * 60))
        return save(event)
    }

    /// Creates a weekly recurring event starting with the next occurrence.
    func export(cadence: TrainingCadence) async -> String? {
        guard let calendar = await targetCalendar(), !cadence.isGone else { return nil }
        let cal = PlannerCalendar.calendar
        let today = PlannerCalendar.startOfDay(Date())
        var first = today
        for offset in 0..<8 {
            guard let day = cal.date(byAdding: .day, value: offset, to: today) else { continue }
            if PlannerCalendar.isoWeekday(of: day) == cadence.weekday,
               PlannerCalendar.date(on: day, minutes: cadence.startMinutes) > Date() {
                first = day
                break
            }
        }

        let event = EKEvent(eventStore: store)
        event.calendar = calendar
        event.title = cadence.title.isEmpty ? String(localized: "Tréning") : cadence.title
        event.location = cadence.location.isEmpty ? nil : cadence.location
        event.notes = Self.trainingMarker.line
        event.startDate = PlannerCalendar.date(on: first, minutes: cadence.startMinutes)
        event.endDate = PlannerCalendar.date(on: first, minutes: cadence.endMinutes)
        // EKWeekday: 1 = nedeľa … 7 = sobota.
        let ekDay = EKWeekday(rawValue: cadence.weekday == 7 ? 1 : cadence.weekday + 1) ?? .monday
        event.addRecurrenceRule(EKRecurrenceRule(
            recurrenceWith: .weekly,
            interval: 1,
            daysOfTheWeek: [EKRecurrenceDayOfWeek(ekDay)],
            daysOfTheMonth: nil,
            monthsOfTheYear: nil,
            weeksOfTheYear: nil,
            daysOfTheYear: nil,
            setPositions: nil,
            end: nil
        ))
        event.addAlarm(EKAlarm(relativeOffset: -30 * 60))
        return save(event)
    }

    /// One-off training: a single timed event with a reminder 30 minutes before.
    func export(session: PlannedSession) async -> String? {
        guard let calendar = await targetCalendar(), !session.isGone else { return nil }
        let event = EKEvent(eventStore: store)
        event.calendar = calendar
        event.title = session.displayTitle
        event.location = session.location.isEmpty ? nil : session.location
        event.notes = session.goal.isEmpty ? Self.sessionMarker.line : "\(Self.sessionMarker.line)\n" + String(localized: "Cieľ: \(session.goal)")
        event.startDate = session.start
        event.endDate = session.end
        event.addAlarm(EKAlarm(relativeOffset: -30 * 60))
        return save(event)
    }

    /// One occurrence of a weekly training as its own event: used when a cancelled day is restored, because
    /// Apple Calendar cannot bring back a deleted occurrence of a series.
    func export(cadence: TrainingCadence, on day: Date) async -> String? {
        guard let calendar = await targetCalendar(), !cadence.isGone else { return nil }
        let event = EKEvent(eventStore: store)
        event.calendar = calendar
        event.title = cadence.title.isEmpty ? String(localized: "Tréning") : cadence.title
        event.location = cadence.location.isEmpty ? nil : cadence.location
        event.notes = Self.trainingMarker.line
        event.startDate = PlannerCalendar.date(on: day, minutes: cadence.startMinutes)
        event.endDate = PlannerCalendar.date(on: day, minutes: cadence.endMinutes)
        event.addAlarm(EKAlarm(relativeOffset: -30 * 60))
        return save(event)
    }

    /// Removes the occurrence of a weekly series on one day, so Apple Calendar does not remind it.
    /// A day without an occurrence (or a series already gone) counts as done.
    func removeOccurrence(seriesId: String, on day: Date) async -> Bool {
        guard await requestFullAccess() else { return false }
        guard let series = store.event(withIdentifier: seriesId) else { return true }
        let start = PlannerCalendar.startOfDay(day)
        guard let end = PlannerCalendar.calendar.date(byAdding: .day, value: 1, to: start) else { return false }
        let predicate = store.predicateForEvents(withStart: start, end: end, calendars: [series.calendar])
        guard let occurrence = store.events(matching: predicate)
            .first(where: { $0.calendarItemIdentifier == series.calendarItemIdentifier }) else { return true }
        do {
            try store.remove(occurrence, span: .thisEvent)
            return true
        } catch {
            Logger.general.warning("Calendar occurrence removal failed: \(error.localizedDescription, privacy: .public)")
            return false
        }
    }

    enum RemovalResult {
        case removed(Int)
        case accessDenied
    }

    /// Ends a weekly series before today: no future dates, past ones stay in the calendar history.
    /// A series that has not started yet is removed. An event already gone counts as done.
    func retireSeries(id: String) async -> Bool {
        guard await requestFullAccess() else { return false }
        guard let first = store.event(withIdentifier: id) else { return true }
        let today = PlannerCalendar.startOfDay(Date())
        guard first.startDate < today, let rule = first.recurrenceRules?.first else { return remove(first) }

        let lastKept = today.addingTimeInterval(-1)
        if let end = rule.recurrenceEnd?.endDate, end <= lastKept { return true }   // already ended (paused)
        first.recurrenceRules = [EKRecurrenceRule(
            recurrenceWith: rule.frequency,
            interval: rule.interval,
            daysOfTheWeek: rule.daysOfTheWeek,
            daysOfTheMonth: nil,
            monthsOfTheYear: nil,
            weeksOfTheYear: nil,
            daysOfTheYear: nil,
            setPositions: nil,
            end: EKRecurrenceEnd(end: lastKept)
        )]
        return save(first) != nil
    }

    /// Ends the weekly series of the given trainings in Apple Calendar (all future occurrences).
    /// Already deleted events count as done. Past occurrences stay in the calendar history.
    func removeTrainings(eventIds: [String], includeUnknownSeries: Bool = false) async -> RemovalResult {
        guard await requestFullAccess() else { return .accessDenied }
        var removed = Set<String>()

        for id in eventIds {
            guard let event = store.event(withIdentifier: id) else { continue }
            let item = event.calendarItemIdentifier
            if await retireSeries(id: id) { removed.insert(item) }
        }

        // Safety net for series whose id was lost (reinstall, other device): the marker line finds them.
        guard includeUnknownSeries else { return .removed(removed.count) }
        let cal = PlannerCalendar.calendar
        let start = cal.date(byAdding: .day, value: -1, to: Date()) ?? Date()
        let end = cal.date(byAdding: .year, value: 2, to: Date()) ?? Date()
        let predicate = store.predicateForEvents(withStart: start, end: end, calendars: nil)
        for event in store.events(matching: predicate)
        where Self.trainingMarker.marks(event.notes)
            && !removed.contains(event.calendarItemIdentifier) {
            if remove(event) { removed.insert(event.calendarItemIdentifier) }
        }
        return .removed(removed.count)
    }

    /// Removes one event the app created (a competition or a one-off training). An event that is already
    /// gone counts as removed; false means access was denied or removing failed.
    func removeEvent(id: String) async -> Bool {
        guard await requestFullAccess() else { return false }
        guard let event = store.event(withIdentifier: id) else { return true }
        return remove(event)
    }

    private func remove(_ event: EKEvent) -> Bool {
        do {
            try store.remove(event, span: .futureEvents)
            return true
        } catch {
            Logger.general.warning("Calendar removal failed: \(error.localizedDescription, privacy: .public)")
            return false
        }
    }

    private func save(_ event: EKEvent) -> String? {
        do {
            try store.save(event, span: .futureEvents)
            return event.eventIdentifier
        } catch {
            Logger.general.warning("Calendar export failed: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }
}
