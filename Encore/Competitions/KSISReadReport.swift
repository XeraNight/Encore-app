import Foundation

// MARK: - What looked wrong on a KSIS page
/// The codes `ksis-page` sends in `warnings` (supabase/functions/_shared/ksis-checks.ts). Each says something about the page
/// KSIS sent, never about the world: the app cannot know whether KSIS or the reading is at fault, so it says what it saw.
/// A code this build does not know is left out.
enum KSISCaution: String {
    /// The page does not end with KSIS's footer: cut short, or an error page.
    case pageIncomplete = "page_incomplete"
    case unreadCells = "unread_cells"
    case historyRowsLeftOut = "history_rows_left_out"
    case rowsFewerThanCouples = "rows_fewer_than_couples"
    case roundsDifferFromKey = "rounds_differ_from_key"
    case cupTotalDiffers = "cup_total_differs"
}

// MARK: - A page that ends where KSIS's pages end
/// Whether a page the web view gave is a whole one. Every whole KSIS page ends with its footer; a page cut short, or an
/// error page of KSIS's server, does not. The server checks the same marks and says so in `warnings`.
nonisolated enum KSISPageShape {
    private static let endMarkers = ["class=\"footer\"", "© KSIS", "&copy; KSIS"]
    /// A search and a couple's detail are parts of a page and have no footer.
    private static let partsOfPages: Set<String> = ["search.php", "detail_paru.php"]

    static func hasPageEnd(_ html: String) -> Bool {
        endMarkers.contains { html.contains($0) }
    }

    static func isWhole(url: URL, html: String) -> Bool {
        partsOfPages.contains(url.lastPathComponent) || hasPageEnd(html)
    }
}

// MARK: - What one update read
/// What one update read from KSIS and what looked wrong on the way, so a quiet update says what it looked at, and a page
/// that looked wrong is named, instead of "everything is up to date" over a page that held nothing.
struct KSISReadReport: Equatable {
    private(set) var couplePages = 0
    private(set) var competitions = 0
    private(set) var marksPages = 0
    private(set) var resultPages = 0
    private(set) var cupTables = 0
    private(set) var calendarEvents: Int?
    private(set) var ignoredRows = 0
    private(set) var unreadCells = 0
    private(set) var cautions: [KSISCaution] = []

    /// One answer of the server for a page that was saved or read.
    mutating func note(_ reply: KSISPageReply) {
        switch reply.kind {
        case .couplePage:
            couplePages += 1
            competitions += reply.competitions ?? 0
        case .marks: marksPages += 1
        case .results: resultPages += 1
        case .slpStandings: if reply.standings != nil { cupTables += 1 }
        default: break
        }
        ignoredRows += reply.ignoredRows ?? 0
        unreadCells += reply.unreadCells ?? 0
        for code in reply.warnings ?? [] {
            if let caution = KSISCaution(rawValue: code), !cautions.contains(caution) { cautions.append(caution) }
        }
    }

    mutating func noteCalendar(events: Int) {
        calendarEvents = events
    }

    /// "Páry 2 · Súťaže 92 · Kalendár 46": what was read, as numbers that do not depend on how a count is declined.
    var readLine: String? {
        var parts: [String] = []
        if couplePages > 0 {
            parts.append(String(localized: "Páry \(couplePages)"))
            parts.append(String(localized: "Súťaže \(competitions)"))
        }
        if resultPages > 0 { parts.append(String(localized: "Listiny \(resultPages)")) }
        if marksPages > 0 { parts.append(String(localized: "Krížiky \(marksPages)")) }
        if let calendarEvents { parts.append(String(localized: "Kalendár \(calendarEvents)")) }
        if cupTables > 0 { parts.append(String(localized: "Pohár \(cupTables)")) }
        // A label and its number stay on one line: "Súťaže" at the end of a line and "17" on the next reads as two things.
        return parts.isEmpty ? nil : parts.map { $0.replacingOccurrences(of: " ", with: "\u{00A0}") }.joined(separator: " · ")
    }

    /// What a quiet update says: that nothing is new, and what was looked at to know.
    var nothingNewSentence: String {
        guard let line = readLine else { return String(localized: "Nič nové.") }
        return String(localized: "Nič nové. Prečítané z KSIS: \(line).")
    }

    /// The cautions in words, at most three.
    var cautionSentences: [String] {
        cautions.prefix(3).map { caution in
            switch caution {
            case .pageIncomplete: String(localized: "KSIS poslal neúplnú stránku. Údaje z nej nemusia byť úplné.")
            case .unreadCells: String(localized: "V histórii súťaží sú údaje, ktoré sa nepodarilo prečítať: \(unreadCells).")
            case .historyRowsLeftOut: String(localized: "Súťaže z histórie, ktoré sa nepodarilo zaradiť: \(ignoredRows).")
            case .rowsFewerThanCouples: String(localized: "Výsledková listina súťaže má menej párov, než KSIS uvádza.")
            case .roundsDifferFromKey: String(localized: "Počet párov v kolách hodnotenia nesedí s postupovým kľúčom KSIS.")
            case .cupTotalDiffers: String(localized: "V poradí Slovenského pohára nesedia súčty bodov.")
            }
        }
    }
}

// MARK: - The last line of an update
/// What the window says when an update is done: what was saved (or that KSIS had nothing new, and what was looked at),
/// what could not be read, and what looked wrong on the pages that were.
struct KSISUpdateSummary: Equatable {
    let text: String
    let cautions: [String]

    static func make(newResults: Int, newMarks: Int, marksLeft: Int, withoutHistory: Int,
                     problems: KSISUpdateProblems, report: KSISReadReport) -> KSISUpdateSummary {
        var lines: [String] = []
        if newResults > 0 { lines.append(String(localized: "\(newResults) nových súťaží")) }
        if newMarks > 0 { lines.append(String(localized: "krížiky k \(newMarks) súťažiam")) }
        let nothingToSay = withoutHistory > 0 || marksLeft > 0 || problems.sentence != nil
        var text = ""
        if !lines.isEmpty {
            text = String(localized: "Uložené: \(lines.joined(separator: ", ")).") + " "
        } else if !nothingToSay {
            text = report.nothingNewSentence
        }
        if withoutHistory > 0 {
            text += String(localized: "História chýba pri \(withoutHistory) pároch, pozri Moje výsledky.")
        }
        if let sentence = problems.sentence { text += " \(sentence)" }
        return KSISUpdateSummary(text: text.trimmingCharacters(in: .whitespaces), cautions: report.cautionSentences)
    }
}
