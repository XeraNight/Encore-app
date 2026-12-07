import SwiftUI
import OSLog

// MARK: - One update from KSIS
/// What one tap reads from KSIS.
enum KSISUpdateJob: String, Identifiable {
    /// Couples, points, every competition, the crosses still missing, the cup and the calendar.
    case everything
    /// The competition calendar alone.
    case calendar
    /// The next crosses still missing, nothing else.
    case marks

    var id: String { rawValue }
}

/// Goes through the KSIS pages one at a time in a window the dancer sees, and only after their tap. When KSIS shows
/// its check, the dancer passes it in that window and the run goes on; nothing here tries to get around it.
@MainActor
@Observable
final class KSISUpdateRun {
    enum Phase {
        case reading(String)
        /// The connection is gone; the update waits for it and goes on by itself.
        case waitingForNetwork
        case waitingForCheck
        /// Couples of this dancer not saved yet: saving them needs the partner's yes.
        case newCouples([KSISPageReply.ListedCouple])
        /// The dancer's earlier couples found by name: each one is ticked, a namesake abroad is unticked by hand.
        case foundCouples([KSISPageReply.FoundCouple])
        /// What was saved and what looked wrong on the pages, and how many competitions still have crosses to read.
        case finished(KSISUpdateSummary, marksLeft: Int)
        case failed(String)
    }

    private typealias Page = KSISPage

    /// Crosses read in one update; the next update goes on with the rest.
    private static let marksPerRun = 30
    /// A pause between pages, so KSIS sees a person's pace and not a burst.
    private static let pause = Duration.milliseconds(700)

    let job: KSISUpdateJob
    /// Set when only one couple is read (see `scope`): its history, its class and points when it is the current couple,
    /// and the crosses and places still missing from its results. Nothing of the other couples, the cup or the calendar.
    let onlyCouple: UserCouple?
    let web = KSISWebController()
    private(set) var phase: Phase = .reading(String(localized: "Otváram KSIS…"))
    /// Which step the update is on and how far, for the panel.
    private(set) var progress: KSISReadingProgress
    /// The page being read is taking long (KSIS is slow, or the network is weak).
    var isSlow: Bool { waiter.isSlow }

    private let manager = CompetitionManager.shared
    private var task: Task<Void, Never>?
    private let waiter = KSISPageWaiter()
    private var consentWaiter: CheckedContinuation<Bool, Never>?
    /// The ticked couples, or nil when the dancer skipped the question.
    private var foundWaiter: CheckedContinuation<[Int]?, Never>?
    /// The found couples the dancer keeps ticked.
    var ticked: Set<Int> = []
    private var lastLabel = String(localized: "Otváram KSIS…")
    /// What could not be read or saved, for the last line.
    private var problems = KSISUpdateProblems()
    /// What was read and what looked wrong on it, for the last line.
    private var report = KSISReadReport()
    private var isClosed = false

    init(job: KSISUpdateJob, couple: UserCouple? = nil) {
        let scoped = Self.scope(job: job, couple: couple)
        self.job = job
        self.onlyCouple = scoped
        self.progress = KSISReadingProgress(stage: Self.stages(for: job, couple: scoped).first ?? .couples)
        // Without a dancer there is no first page; saying so beats a spinner that never ends.
        waiter.isPaused = { [weak self] in self?.isWaitingForCheck ?? false }
        if startURL == nil { phase = .failed(String(localized: "Najprv sa nájdi v KSIS: v zozname členov ťukni Som to ja pri svojom mene.")) }
    }

    // MARK: One couple or everyone
    /// The couple counts only for the update of everything and only when KSIS gave it a page of its own: a couple
    /// without one has to be found by name first, which the update of everything does.
    nonisolated static func scope(job: KSISUpdateJob, couple: UserCouple?) -> UserCouple? {
        guard job == .everything, let couple, couple.coupleId != nil else { return nil }
        return couple
    }

    /// The steps the panel shows: one couple has only its history and its crosses.
    nonisolated static func stages(for job: KSISUpdateJob, couple: UserCouple?) -> [KSISReadingProgress.Stage] {
        couple == nil ? KSISReadingProgress.stages(for: job) : [.history, .marks]
    }

    /// The first page of one couple's update: the couple's own page.
    nonisolated static func firstPath(of couple: UserCouple) -> String? {
        couple.coupleId.map { "par.php?id=\($0)" }
    }

    /// The steps the panel shows for this run.
    var stages: [KSISReadingProgress.Stage] { Self.stages(for: job, couple: onlyCouple) }

    /// What this run is about: one couple's results, or every result of the dancer.
    private func resultsInScope() -> [CompetitionResult] {
        onlyCouple.map(manager.results(for:)) ?? manager.results
    }

    /// The first page. Nil only without a dancer, and the update is not offered then.
    var startURL: URL? {
        switch job {
        case .calendar: return KSISEvent.calendarURL()
        case .marks: return KSISBrowserView.page("menu.php?akcia=S")
        case .everything:
            if let couple = onlyCouple, let path = Self.firstPath(of: couple) { return KSISBrowserView.page(path) }
            return manager.dancer.flatMap { KSISBrowserView.couplesURL(surname: KSISBrowserView.surname(of: $0.name)) }
        }
    }

    var isFinished: Bool {
        switch phase {
        case .finished, .failed: return true
        default: return false
        }
    }

    /// The page takes taps only for KSIS's check: a link tapped during the run would be read in place of the next page.
    var isWaitingForCheck: Bool {
        if case .waitingForCheck = phase { return true }
        return false
    }

    // MARK: Pages arriving from the web view
    func pageLoaded(url: URL, html: String) {
        guard !isClosed else { return }
        if KSISCalendarPage.isChallengePage(html) {
            phase = .waitingForCheck
            return
        }
        let page = Page(url: url, html: html)
        if waiter.isWaiting {
            phase = .reading(lastLabel)
            waiter.deliver(page)
        } else if task == nil {
            task = Task { await run(first: page) }
        }
    }

    func pageFailed() {
        if waiter.isWaiting {
            waiter.fail(.network)
        } else if task == nil {
            phase = .failed(CompetitionManager.ActionError.network.localizedDescription)
        }
    }

    func answerNewCouples(save: Bool) {
        consentWaiter?.resume(returning: save)
        consentWaiter = nil
    }

    func answerFoundCouples(save: Bool) {
        foundWaiter?.resume(returning: save ? Array(ticked) : nil)
        foundWaiter = nil
    }

    /// The next crosses, without reading the rest again.
    func readMoreMarks() {
        guard isFinished else { return }
        problems = KSISUpdateProblems()
        report = KSISReadReport()
        task = Task {
            do {
                try await readMarks()
            } catch is CancellationError {
                // Closed by the dancer.
            } catch {
                phase = .failed(error.localizedDescription)
            }
        }
    }

    /// The window closed: what is saved stays, the next update goes on from there.
    func cancel() {
        isClosed = true
        web.stopLoading()
        task?.cancel()
        waiter.cancel()
        answerNewCouples(save: false)
        answerFoundCouples(save: false)
    }

    // MARK: The run
    private func run(first: Page) async {
        do {
            let first = try await wholePage(first)
            switch job {
            case .calendar:
                try rememberCalendar(first)
                phase = .finished(KSISUpdateSummary(text: String(localized: "Kalendár je aktuálny."), cautions: []), marksLeft: 0)
            case .marks:
                try await readMarks()
            case .everything:
                if let couple = onlyCouple {
                    try await updateOneCouple(couple, first: first)
                } else {
                    try await updateEverything(first: first)
                }
            }
        } catch is CancellationError {
            // Closed by the dancer.
        } catch let failure as KSISCalendarPage.Failure {
            phase = .failed(Self.calendarNotTaken(failure))
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }

    private func updateEverything(first: Page) async throws {
        let resultsBefore = manager.results.count
        let marksBefore = manager.results.filter { $0.rounds?.isEmpty == false }.count

        try await updateCouples(first)
        try await updateAllCouples()
        await manager.loadAllData()
        try await updatePointsAndHistory()
        await manager.loadAllData()
        let marksLeft = try await updateMarks()
        await manager.loadAllData()
        try await updateCup()

        say(String(localized: "Kalendár súťaží…"), stage: .calendar)
        do {
            if let url = KSISEvent.calendarURL() { try rememberCalendar(try await open(url)) }
        } catch let failure as KSISCalendarPage.Failure {
            problems.note(Self.calendarNotTaken(failure))
        }

        let newResults = manager.results.count - resultsBefore
        let newMarks = manager.results.filter { $0.rounds?.isEmpty == false }.count - marksBefore
        phase = .finished(summary(newResults: newResults, newMarks: newMarks, marksLeft: marksLeft), marksLeft: marksLeft)
    }

    /// One couple, picked in Výsledky: its own page is the first one open, so its history is read and saved; the current
    /// couple's class and points come from its detail page; then the crosses and places still missing from its results.
    private func updateOneCouple(_ couple: UserCouple, first: Page) async throws {
        let resultsBefore = resultsInScope().count
        let marksBefore = resultsInScope().filter { $0.rounds?.isEmpty == false }.count

        say(String(localized: "História súťaží…"), stage: .history)
        try await save(first)
        if couple.isCurrent, let pair = couple.pairNumber, let url = KSISBrowserView.coupleDetail(pair) {
            say(String(localized: "Triedy a body…"), stage: .history)
            try await save(try await open(url))
        }
        await manager.loadAllData()
        let marksLeft = try await updateMarks()
        await manager.loadAllData()

        let newResults = resultsInScope().count - resultsBefore
        let newMarks = resultsInScope().filter { $0.rounds?.isEmpty == false }.count - marksBefore
        phase = .finished(summary(newResults: newResults, newMarks: newMarks, marksLeft: marksLeft), marksLeft: marksLeft)
    }

    /// The dancer's couples in KSIS, the ended ones too, recognised by the server from the dancer's KSIS number and name.
    private func updateCouples(_ page: Page) async throws {
        say(String(localized: "Hľadám vaše páry…"), stage: .couples)
        let mine = (try await manager.read(url: page.url, html: page.html).couples ?? []).filter(\.isMine)
        guard !mine.isEmpty else { return }
        let new = mine.filter { !$0.isLinked }
        if new.isEmpty {
            try await save(page)
        } else if await askAboutNewCouples(new) {
            try await save(page, consent: true)
        }
        try Task.checkCancellation()
    }

    private func askAboutNewCouples(_ couples: [KSISPageReply.ListedCouple]) async -> Bool {
        phase = .newCouples(couples)
        return await withCheckedContinuation { consentWaiter = $0 }
    }

    private func readMarks() async throws {
        let marksBefore = resultsInScope().filter { $0.rounds?.isEmpty == false }.count
        let marksLeft = try await updateMarks()
        await manager.loadAllData()
        let newMarks = resultsInScope().filter { $0.rounds?.isEmpty == false }.count - marksBefore
        phase = .finished(summary(newResults: 0, newMarks: newMarks, marksLeft: marksLeft), marksLeft: marksLeft)
    }

    /// Every couple the dancer ever had, each with its KSIS id. The couples list keeps only the current partnerka
    /// under a pair number and no id at all; KSIS's search by name keeps them all. The server saves the dancer's
    /// couples it already knows, and new ones only when ticked here.
    private func updateAllCouples() async throws {
        guard let dancer = manager.dancer else { return }
        try await searchCouples(surname: KSISBrowserView.surname(of: dancer.name), otherName: nil, of: dancer)
        // Couples danced under another surname (a maiden name) are found under that one.
        if let other = KSISOtherSurname.get(for: dancer.personNumber) {
            let given = dancer.name.split(separator: " ").dropFirst().joined(separator: " ")
            try await searchCouples(surname: other, otherName: given.isEmpty ? other : "\(other) \(given)", of: dancer)
        }
    }

    private func searchCouples(surname: String, otherName: String?, of dancer: KSISDancer) async throws {
        guard let url = KSISBrowserView.nameSearchURL(surname) else { return }
        say(String(localized: "Hľadám všetky vaše páry…"), stage: .couples)
        let page = try await open(url)
        let found: [KSISPageReply.FoundCouple]
        do {
            found = try await manager.read(url: page.url, html: page.html, otherName: otherName).found ?? []
        } catch CompetitionManager.ActionError.server(let message) {
            problems.note(message)
            return
        }
        let notMine = KSISNotMine.ids(for: dancer.personNumber)
        let new = found.filter { $0.isNew && !notMine.contains($0.parId) }
        let answer = new.isEmpty ? [] : await askAboutFoundCouples(new)
        let picked = answer ?? []
        if let answer {
            KSISNotMine.add(Set(new.map(\.parId)).subtracting(answer), for: dancer.personNumber)
        }
        guard !picked.isEmpty || found.contains(where: { $0.status == "claim" || $0.status == "same" }) else { return }
        try await save(page, consent: !picked.isEmpty, parIds: picked, otherName: otherName)
        try Task.checkCancellation()
    }

    private func askAboutFoundCouples(_ couples: [KSISPageReply.FoundCouple]) async -> [Int]? {
        ticked = Set(couples.map(\.parId))
        phase = .foundCouples(couples)
        return await withCheckedContinuation { foundWaiter = $0 }
    }

    /// Class and points of the current couple, then every competition of every couple. A couple that ended keeps
    /// only its history: its pair number can belong to a new couple by now.
    private func updatePointsAndHistory() async throws {
        if let pair = manager.activeCouple?.pairNumber, let url = KSISBrowserView.coupleDetail(pair) {
            say(String(localized: "Triedy a body…"), stage: .history)
            try await save(try await open(url))
        }
        let histories = manager.couples.compactMap(\.coupleId)
        for (index, coupleId) in histories.enumerated() {
            say(histories.count == 1 ? String(localized: "História súťaží…") : String(localized: "História súťaží, pár \(index + 1) z \(histories.count)…"),
                stage: .history, done: index, of: histories.count)
            if let url = KSISBrowserView.page("par.php?id=\(coupleId)") {
                try await save(try await open(url))
            }
        }
    }

    /// Crosses of the competitions without them and the place of those saved without one, newest first (of one couple
    /// when the run is about one). Returns how many are left for the next update.
    private func updateMarks() async throws -> Int {
        let missing = resultsInScope().filter { manager.isMissingMarks($0) || manager.isMissingVenue($0) }
        let batch = missing.prefix(Self.marksPerRun)
        for (index, result) in batch.enumerated() {
            say(String(localized: "Krížiky a miesta \(index + 1) z \(batch.count)…"), stage: .marks, done: index, of: batch.count)
            var outcome = SavedPage.notThere
            // The crosses page carries the place too. A competition KSIS has no crosses for keeps its place on
            // the results page.
            if result.rounds?.isEmpty == false || manager.isMissingMarks(result) {
                outcome = try await savePage("hodnot_sut.php?sutaz_id=\(result.sutazId)", expecting: .marks)
                if case .notThere = outcome { manager.noteNoMarks(result) }
            }
            if case .notThere = outcome, manager.isMissingVenue(result) {
                outcome = try await savePage("sutaz.php?sutaz_id=\(result.sutazId)", expecting: .results)
            }
            switch outcome {
            case .saved(venue: .none), .notThere:
                if manager.isMissingVenue(result) { manager.noteNoVenue(result) }
            case .saved, .failed:
                break
            }
        }
        return missing.count - batch.count
    }

    private enum SavedPage {
        case saved(venue: String?)
        /// The couple is not on the page.
        case notThere
        /// Not saved this time; the next update asks again.
        case failed
    }

    private func savePage(_ path: String, expecting kind: KSISPageReply.Kind) async throws -> SavedPage {
        guard let url = KSISBrowserView.page(path) else { return .failed }
        let page = try await open(url)
        do {
            let reply = try await manager.save(url: page.url, html: page.html, reloads: false)
            report.note(reply)
            // A redirect or a check page in place of the one asked for says nothing about the competition: it is not
            // remembered as one KSIS has no crosses or place for, the next update asks again.
            guard reply.kind == kind else {
                problems.note(String(localized: "KSIS poslal inú stránku, než sa žiadala. Skús to o chvíľu znova."))
                return .failed
            }
            return .saved(venue: reply.competition?.venue)
        } catch CompetitionManager.ActionError.notFound {
            return .notThere
        } catch CompetitionManager.ActionError.server(let message) {
            problems.note(message)
            return .failed
        }
    }

    private func updateCup() async throws {
        guard let couple = manager.activeCouple, let group = SlovakCup.Group(ageCategory: couple.ageCategory) else { return }
        let disciplines = SlovakCup.disciplines(for: couple)
        for (index, discipline) in disciplines.enumerated() {
            say(String(localized: "Slovenský pohár \(discipline.title)…"), stage: .cup, done: index, of: disciplines.count)
            guard let url = SlovakCup.standingsURL(group: group, discipline: discipline) else { continue }
            let page = try await open(url)
            do {
                let reply = try await manager.read(url: page.url, html: page.html)
                report.note(reply)
                if let standings = reply.standings { SlovakCupStore.shared.remember(standings) }
            } catch CompetitionManager.ActionError.server(let message) {
                problems.note(message)
            }
        }
    }

    // MARK: Steps
    private func say(_ label: String, stage: KSISReadingProgress.Stage, done: Int? = nil, of total: Int? = nil) {
        lastLabel = label
        if progress.stage == stage {
            progress.done = done
            progress.total = total
        } else {
            progress = KSISReadingProgress(stage: stage, done: done, total: total)
        }
        phase = .reading(label)
    }

    /// The page, tried again (after the network is back) when it did not come or stops short; the update stops only
    /// after the tries (see `KSISWaitPolicy.page`).
    private func open(_ url: URL) async throws -> Page {
        try await Task.sleep(for: Self.pause)
        return try await KSISWaitPolicy.page(
            fetch: { try await waiter.page(start: { web.load(url) }, stop: { [web] in web.stopLoading() }) },
            breathe: { try await waitForConnection() })
    }

    /// The first page arrives on its own, not through `open`: one that stops short is loaded again like any other.
    /// The crosses read nothing from it.
    private func wholePage(_ page: Page) async throws -> Page {
        guard job != .marks, !KSISPageShape.isWhole(url: page.url, html: page.html) else { return page }
        return try await open(page.url)
    }

    /// With the network gone, waits for it and says so; with the network there, takes a short breath first.
    private func waitForConnection() async throws {
        if NetworkMonitor.shared.isOnline {
            try await Task.sleep(for: .seconds(3))
            return
        }
        phase = .waitingForNetwork
        let isBack = await NetworkMonitor.shared.waitUntilOnline(timeout: KSISWaitPolicy.offlineWait)
        try Task.checkCancellation()
        guard isBack else { throw KSISPageWaiter.Failure.network }
        phase = .reading(lastLabel)
        try await Task.sleep(for: .seconds(1))
    }

    /// One page that cannot be saved does not stop the rest; without internet nothing can go on.
    private func save(_ page: Page, consent: Bool = false, parIds: [Int]? = nil, otherName: String? = nil) async throws {
        do {
            report.note(try await manager.save(url: page.url, html: page.html, consent: consent, parIds: parIds,
                                               otherName: otherName, reloads: false))
        } catch CompetitionManager.ActionError.server(let message), CompetitionManager.ActionError.notFound(let message) {
            problems.note(message)
            Logger.sync.error("KSIS update: page not saved")
        }
    }

    /// The calendar is taken only when it is whole and has what the saved one had; otherwise the saved one stays.
    private func rememberCalendar(_ page: Page) throws {
        let events = try KSISCalendarPage.parse(page.html)
        guard !KSISCalendarPage.looksThinner(events, than: KSISCalendarStore.shared.events) else {
            throw KSISCalendarPage.Failure.layoutChanged
        }
        KSISCalendarStore.shared.remember(events)
        report.noteCalendar(events: events.count)
    }

    /// What the dancer is told when the calendar was not taken (a robot check never gets this far: `pageLoaded` waits for it).
    private static func calendarNotTaken(_ failure: KSISCalendarPage.Failure) -> String {
        switch failure {
        case .incomplete: String(localized: "KSIS poslal neúplný kalendár. Ostáva posledný načítaný.")
        case .layoutChanged, .challenge: String(localized: "KSIS zmenil stránku kalendára. Ostáva posledný načítaný.")
        }
    }

    private func summary(newResults: Int, newMarks: Int, marksLeft: Int) -> KSISUpdateSummary {
        KSISUpdateSummary.make(newResults: newResults, newMarks: newMarks, marksLeft: marksLeft,
                               withoutHistory: manager.couples.filter { $0.coupleId == nil }.count,
                               problems: problems, report: report)
    }
}

// MARK: - What went wrong
/// What could not be read or saved in one update, each message once and at most two in the last line, so the dancer
/// is told which page and why, not only that "some pages" failed.
struct KSISUpdateProblems: Equatable {
    private(set) var messages: [String] = []

    mutating func note(_ message: String) {
        if !messages.contains(message) { messages.append(message) }
    }

    var sentence: String? {
        messages.isEmpty ? nil : "Nepodarilo sa: " + messages.prefix(2).joined(separator: " ")
    }
}

// MARK: - Namesakes
/// Couples on the KSIS search the dancer said are not theirs: the search shows names, not personal numbers, so a
/// namesake abroad looks the same. Kept on this iPhone for the dancer's KSIS number and never asked about again.
enum KSISNotMine {
    private static func key(_ personNumber: Int) -> String { "encore.ksis.notMine.\(personNumber)" }

    static func ids(for personNumber: Int) -> Set<Int> {
        Set(UserDefaults.standard.array(forKey: key(personNumber)) as? [Int] ?? [])
    }

    static func add(_ parIds: Set<Int>, for personNumber: Int) {
        guard !parIds.isEmpty else { return }
        UserDefaults.standard.set(Array(ids(for: personNumber).union(parIds)), forKey: key(personNumber))
    }
}

/// Another surname the dancer competed under in KSIS (a maiden name), so Aktualizovať finds those couples too. Kept on
/// this iPhone for the dancer's KSIS number.
enum KSISOtherSurname {
    private static func key(_ personNumber: Int) -> String { "encore.ksis.otherSurname.\(personNumber)" }

    static func get(for personNumber: Int) -> String? {
        UserDefaults.standard.string(forKey: key(personNumber)).flatMap { $0.isEmpty ? nil : $0 }
    }

    static func set(_ surname: String, for personNumber: Int) {
        let trimmed = surname.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            UserDefaults.standard.removeObject(forKey: key(personNumber))
        } else {
            UserDefaults.standard.set(trimmed, forKey: key(personNumber))
        }
    }
}

// MARK: - What looked wrong
/// What looked wrong on the pages that were read: the pages were saved as they came, and the dancer is told.
struct KSISCautionLines: View {
    let sentences: [String]

    var body: some View {
        if !sentences.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(sentences, id: \.self) { sentence in
                    Label(sentence, systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote.weight(.semibold))
                        .foregroundColor(Color.gold300)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text("Skontroluj to v KSIS alebo skús aktualizáciu neskôr znova.")
                    .font(.footnote)
                    .foregroundColor(.white.opacity(0.7))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - The window
/// KSIS as it is, with one panel saying what is being read. Closing it keeps what is saved.
struct KSISUpdateSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var run: KSISUpdateRun
    @State private var consent = false
    @State private var doneTick = 0
    /// Counts the tries, so a new try gets a new page view.
    @State private var attempt = 0

    init(job: KSISUpdateJob, couple: UserCouple? = nil) {
        _run = State(initialValue: KSISUpdateRun(job: job, couple: couple))
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            ZStack(alignment: .bottom) {
                if let url = run.startURL {
                    KSISWebView(startURL: url, controller: run.web) { url, html in
                        run.pageLoaded(url: url, html: html)
                    } onPageFailed: {
                        run.pageFailed()
                    }
                    .id(attempt)
                    .ignoresSafeArea(edges: .bottom)
                    .allowsHitTesting(run.isWaitingForCheck)
                }
                // Without a signal the page behind the panel is only a white sheet.
                if !NetworkMonitor.shared.isOnline {
                    EllegancePageBackground()
                }
                panel
                    .padding(.horizontal, 10)
                    .padding(.bottom, 8)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { run.web.setBottomInset($0) }
            }
        }
        .background(EllegancePageBackground())
        // A light runs round the edge while the update reads, so it is plain that something long is going on.
        .overlay { EncoreEdgeGlow(isActive: isReading) }
        .sensoryFeedback(.success, trigger: doneTick)
        .onChange(of: run.isFinished) { _, isFinished in
            guard isFinished else { return }
            doneTick += 1
            if run.job == .calendar, case .finished = run.phase { dismiss() }
        }
        // A locked screen would stop the pages; the screen stays on while the update works.
        .onAppear { UIApplication.shared.isIdleTimerDisabled = isWorking }
        .onChange(of: isWorking) { _, working in UIApplication.shared.isIdleTimerDisabled = working }
        .onChange(of: run.progress.stage) { _, stage in
            AccessibilityNotification.Announcement(String(localized: "Sťahujem z KSIS: \(stage.title)")).post()
        }
        .onDisappear {
            run.cancel()
            UIApplication.shared.isIdleTimerDisabled = false
        }
        .preferredColorScheme(.dark)
    }

    /// A new update from the start; what was saved stays and is not read again.
    private func retry() {
        run.cancel()
        run = KSISUpdateRun(job: run.job, couple: run.onlyCouple)
        consent = false
        attempt += 1
    }

    private var isReading: Bool {
        if case .reading = run.phase { return true }
        return false
    }

    /// Reading, or waiting for the network to come back: the screen must not lock.
    private var isWorking: Bool {
        switch run.phase {
        case .reading, .waitingForNetwork: return true
        default: return false
        }
    }

    private var title: String {
        switch run.job {
        case .calendar: return String(localized: "Kalendár z KSIS")
        case .marks: return String(localized: "Krížiky z KSIS")
        case .everything: return run.onlyCouple == nil ? String(localized: "Aktualizovať z KSIS") : String(localized: "Výsledky páru z KSIS")
        }
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            LiquidGlassCircleButton(icon: "xmark", label: String(localized: "Zavrieť"), size: 40) { dismiss() }
            Spacer(minLength: 4)
            VStack(spacing: 1) {
                Text(title)
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundColor(.white)
                Text("Zdroj výsledkov: SZTŠ")
                    .font(.caption2)
                    .foregroundColor(Color.textSecondary)
            }
            Spacer(minLength: 4)
            Color.clear.frame(width: 40, height: 40)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    @ViewBuilder
    private var panel: some View {
        VStack(alignment: .leading, spacing: 12) {
            switch run.phase {
            case .reading(let label):
                KSISReadingPanel(label: label, progress: run.progress, stages: run.stages,
                                 isSlow: run.isSlow)
            case .waitingForNetwork:
                HStack(spacing: 14) {
                    InfinityLoopView(width: 46, color: Color.gold400.opacity(0.55))
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Čakám na pripojenie")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundColor(.white)
                        Text("Zapni Wi-Fi alebo dáta. Appka pokračuje sama, čo je uložené, ostáva.")
                            .font(.footnote)
                            .foregroundColor(.white.opacity(0.75))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            case .waitingForCheck:
                Label("Čakám na overenie KSIS", systemImage: "person.badge.shield.checkmark.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.white)
                Text("Dokonči overenie na stránke vyššie, potom sa ukladanie samo rozbehne.")
                    .font(.footnote)
                    .foregroundColor(.white.opacity(0.7))
            case .newCouples(let couples):
                newCouples(couples)
            case .foundCouples(let couples):
                foundCouples(couples)
            case .finished(let summary, let marksLeft):
                if !summary.text.isEmpty {
                    Label(summary.text, systemImage: "checkmark.circle.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(.white)
                        .fixedSize(horizontal: false, vertical: true)
                }
                KSISCautionLines(sentences: summary.cautions)
                if marksLeft > 0 {
                    marksLeftNote(marksLeft)
                    PrimarySheetButton(title: String(localized: "Čítať ďalej"), isLoading: false, isEnabled: true) { run.readMoreMarks() }
                    secondaryButton(String(localized: "Neskôr")) { dismiss() }
                } else {
                    PrimarySheetButton(title: String(localized: "Hotovo"), isLoading: false, isEnabled: true) { dismiss() }
                }
            case .failed(let text):
                Text(text)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.white)
                    .fixedSize(horizontal: false, vertical: true)
                if run.startURL != nil {
                    PrimarySheetButton(title: String(localized: "Skúsiť znova"), isLoading: false, isEnabled: true) { retry() }
                    secondaryButton(String(localized: "Zavrieť")) { dismiss() }
                } else {
                    PrimarySheetButton(title: String(localized: "Zavrieť"), isLoading: false, isEnabled: true) { dismiss() }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .ksisPanel()
    }

    @ViewBuilder
    private func newCouples(_ couples: [KSISPageReply.ListedCouple]) -> some View {
        Text(couples.count == 1 ? "Našiel som nový pár" : "Našiel som nové páry (\(couples.count))")
            .font(.subheadline.weight(.bold))
            .foregroundColor(.white)
        ForEach(couples) { couple in
            Text("\(couple.partner) & \(couple.partnerka)\(couple.isActive ? " · " + String(localized: "aktuálny") : "")")
                .font(.footnote.weight(.semibold))
                .foregroundColor(Color.gold300)
        }
        KSISConsentToggle(isOn: $consent)
        PrimarySheetButton(title: String(localized: "Uložiť"), isLoading: false, isEnabled: consent) {
            run.answerNewCouples(save: true)
            // The yes was for these couples; the ones found next are asked about on their own.
            consent = false
        }
        secondaryButton(String(localized: "Preskočiť")) {
            run.answerNewCouples(save: false)
            consent = false
        }
    }

    /// The earlier couples, each ticked: a namesake abroad has the same name and is unticked by hand.
    @ViewBuilder
    private func foundCouples(_ couples: [KSISPageReply.FoundCouple]) -> some View {
        Text(couples.count == 1 ? "Našiel som ďalší pár" : "Našiel som ďalšie páry (\(couples.count))")
            .font(.subheadline.weight(.bold))
            .foregroundColor(.white)
        Text("Páry s tvojím menom, aj skončené. Odškrtni tie, ktoré nie sú tvoje, napríklad menovca z inej krajiny. Appka si to zapamätá.")
            .font(.footnote)
            .foregroundColor(.white.opacity(0.7))
            .fixedSize(horizontal: false, vertical: true)
        if couples.count > 4 {
            ScrollView { foundRows(couples) }
                .frame(height: 230)
        } else {
            foundRows(couples)
        }
        KSISConsentToggle(isOn: $consent)
        PrimarySheetButton(title: run.ticked.isEmpty ? String(localized: "Ani jeden nie je môj") : String(localized: "Uložiť"), isLoading: false,
                           isEnabled: run.ticked.isEmpty || consent) {
            run.answerFoundCouples(save: true)
            // The yes was for these couples; the next ones are asked about on their own.
            consent = false
        }
        secondaryButton(String(localized: "Preskočiť")) {
            run.answerFoundCouples(save: false)
            consent = false
        }
    }

    private func foundRows(_ couples: [KSISPageReply.FoundCouple]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(couples) { couple in
                Toggle(isOn: tick(couple.parId)) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(couple.partner) & \(couple.partnerka)")
                            .font(.footnote.weight(.semibold))
                            .foregroundColor(Color.gold300)
                            .lineLimit(2)
                        Text([couple.club, String(localized: "\(couple.competitions) súťaží")]
                            .filter { !$0.isEmpty }.joined(separator: " · "))
                            .font(.caption)
                            .foregroundColor(Color.textSecondary)
                    }
                }
                .tint(Color.gold400)
            }
        }
        .sensoryFeedback(.selection, trigger: run.ticked)
    }

    private func tick(_ parId: Int) -> Binding<Bool> {
        Binding {
            run.ticked.contains(parId)
        } set: { isOn in
            if isOn { run.ticked.insert(parId) } else { run.ticked.remove(parId) }
        }
    }

    /// Crosses and the place are one KSIS page per competition, read 30 at a time.
    private func marksLeftNote(_ count: Int) -> some View {
        let rounds = (count + 29) / 30
        return VStack(alignment: .leading, spacing: 3) {
            Text("Zostáva dočítať \(String(localized: "\(count) súťaží"))")
                .font(.subheadline.weight(.bold))
                .foregroundColor(.white)
            Text("Číta sa po 30 súťaží, ešte \(String(localized: "\(rounds) kôl")).")
                .font(.footnote)
                .foregroundColor(Color.gold300)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.encoreCrimson.opacity(0.6), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.gold400.opacity(0.5), lineWidth: 0.5))
    }

    private func secondaryButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .font(.subheadline.weight(.semibold))
            .foregroundColor(Color.gold400)
            .frame(maxWidth: .infinity, minHeight: 44)
            .buttonStyle(.pressable)
    }
}
