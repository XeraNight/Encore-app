import Testing
import Foundation
@testable import Encore

/// What an update says after it read KSIS: what it looked at, what looked wrong on the pages, and a page that stops
/// short is read again. The two couple-page replies are what `ksis-page` really sends for the anonymized page
/// `fixtures/ksis/couple_page_18978.html` as it is and with three of its cells written the way KSIS could write them
/// another way (produced by the server's own readers, see supabase/functions/_shared/ksis-checks.test.ts).
@MainActor
struct KSISReadReportTests {

    private static let quietCoupleReply = #"{"kind":"couple_page","couple":{"parId":18978,"partner":"Tanečný Adam","partnerka":"Tanečná Eva","club":"TK ELLEGANCE Košice","ageCategory":"Dospelí","stt":{"className":"D","standing":{"points":89,"finals":5}},"lat":{"className":"D","standing":{"points":91,"finals":5}}},"competitions":18,"isOwn":false,"isLinked":false,"skippedRows":0,"ignoredRows":0,"unreadCells":0}"#
    private static let spoiledCoupleReply = #"{"kind":"couple_page","couple":{"parId":18978,"partner":"Tanečný Adam","partnerka":"Tanečná Eva","club":"TK ELLEGANCE Košice","ageCategory":"Dospelí","stt":{"className":"D","standing":{"points":89,"finals":5}},"lat":{"className":"D","standing":{"points":91,"finals":5}}},"competitions":17,"isOwn":false,"isLinked":false,"skippedRows":0,"ignoredRows":1,"unreadCells":3,"warnings":["unread_cells","history_rows_left_out"]}"#

    private func reply(_ json: String) throws -> KSISPageReply {
        try JSONDecoder().decode(KSISPageReply.self, from: Data(json.utf8))
    }

    private func fixture(_ name: String) throws -> String {
        let root = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appending(path: "fixtures/ksis/\(name)"), encoding: .utf8)
    }

    /// The line as it reads: a label and its number are kept together by a no-break space.
    private func plain(_ text: String?) -> String? {
        text?.replacingOccurrences(of: "\u{00A0}", with: " ")
    }

    private func summary(_ report: KSISReadReport, newResults: Int = 0, newMarks: Int = 0, marksLeft: Int = 0,
                         withoutHistory: Int = 0, problems: KSISUpdateProblems = KSISUpdateProblems()) -> KSISUpdateSummary {
        KSISUpdateSummary.make(newResults: newResults, newMarks: newMarks, marksLeft: marksLeft, withoutHistory: withoutHistory,
                               problems: problems, report: report)
    }

    // MARK: What the server says about a page
    @Test func aRealCouplePageComesWithNothingToWarnAbout() throws {
        let page = try reply(Self.quietCoupleReply)
        #expect(page.warnings == nil)
        #expect(page.ignoredRows == 0)
        #expect(page.unreadCells == 0)

        var report = KSISReadReport()
        report.note(page)
        #expect(report.cautions.isEmpty)
        #expect(plain(report.readLine) == "Páry 1 · Súťaže 18")
    }

    @Test func aSpoiledCouplePageSaysHowManyCellsAndRowsWereLost() throws {
        let page = try reply(Self.spoiledCoupleReply)
        #expect(page.warnings == ["unread_cells", "history_rows_left_out"])

        var report = KSISReadReport()
        report.note(page)
        #expect(report.cautions == [.unreadCells, .historyRowsLeftOut])
        #expect(report.cautionSentences == [
            "V histórii súťaží sú údaje, ktoré sa nepodarilo prečítať: 3.",
            "Súťaže z histórie, ktoré sa nepodarilo zaradiť: 1.",
        ])
    }

    @Test func aReplyFromAnOlderServerWithoutTheNewFieldsStillReads() throws {
        let page = try reply(#"{"kind":"results"}"#)
        #expect(page.warnings == nil)
        #expect(page.ignoredRows == nil)
        #expect(page.unreadCells == nil)
        var report = KSISReadReport()
        report.note(page)
        #expect(report.cautions.isEmpty)
    }

    // MARK: What one update read
    @Test func theNumbersAddUpOverThePagesOfOneUpdate() throws {
        var report = KSISReadReport()
        report.note(try reply(Self.quietCoupleReply))
        report.note(try reply(Self.spoiledCoupleReply))
        report.note(try reply(#"{"kind":"results"}"#))
        report.note(try reply(#"{"kind":"marks"}"#))
        report.note(try reply(#"{"kind":"marks"}"#))
        report.noteCalendar(events: 46)
        #expect(plain(report.readLine) == "Páry 2 · Súťaže 35 · Listiny 1 · Krížiky 2 · Kalendár 46")
        #expect(report.readLine?.contains("Súťaže\u{00A0}35") == true)
        // Cells and rows of the pages add up too.
        #expect(report.cautionSentences.first == "V histórii súťaží sú údaje, ktoré sa nepodarilo prečítať: 3.")
    }

    @Test func aWarningIsSaidOnceAndACodeThisBuildDoesNotKnowIsLeftOut() throws {
        var report = KSISReadReport()
        let odd = try reply(#"{"kind":"results","warnings":["rows_fewer_than_couples","something_new"]}"#)
        report.note(odd)
        report.note(odd)
        #expect(report.cautions == [.rowsFewerThanCouples])
    }

    @Test func everyCodeTheServerCanSendHasASentence() throws {
        for caution in [KSISCaution.pageIncomplete, .unreadCells, .historyRowsLeftOut, .rowsFewerThanCouples, .roundsDifferFromKey,
                        .cupTotalDiffers] {
            var report = KSISReadReport()
            report.note(try reply(#"{"kind":"results","warnings":["\#(caution.rawValue)"]}"#))
            #expect(report.cautionSentences.count == 1)
            #expect(report.cautionSentences.allSatisfy { !$0.isEmpty })
        }
    }

    @Test func atMostThreeCautionsAreShown() throws {
        var report = KSISReadReport()
        report.note(try reply(#"{"kind":"results","warnings":["page_incomplete","unread_cells","history_rows_left_out","rows_fewer_than_couples"]}"#))
        #expect(report.cautions.count == 4)
        #expect(report.cautionSentences.count == 3)
    }

    // MARK: The last line
    @Test func aQuietUpdateSaysWhatItLookedAtAndNotThatEverythingIsUpToDate() throws {
        var report = KSISReadReport()
        report.note(try reply(Self.quietCoupleReply))
        report.noteCalendar(events: 46)
        let last = summary(report)
        #expect(plain(last.text) == "Nič nové. Prečítané z KSIS: Páry 1 · Súťaže 18 · Kalendár 46.")
        #expect(last.cautions.isEmpty)
    }

    @Test func anUpdateThatReadNothingSaysOnlyThatNothingIsNew() {
        #expect(summary(KSISReadReport()).text == "Nič nové.")
    }

    @Test func aPageThatLookedWrongIsNamedEvenWhenNothingIsNew() throws {
        var report = KSISReadReport()
        report.note(try reply(Self.spoiledCoupleReply))
        let last = summary(report)
        #expect(last.text.hasPrefix("Nič nové."))
        #expect(last.cautions.count == 2)
    }

    @Test func whatWasSavedIsSaidInsteadOfThatNothingIsNew() throws {
        var report = KSISReadReport()
        report.note(try reply(Self.quietCoupleReply))
        let last = summary(report, newResults: 2, newMarks: 1)
        #expect(last.text.hasPrefix("Uložené: "))
        #expect(!last.text.contains("Nič nové"))
    }

    @Test func aProblemOrAMissingHistoryOrCrossesLeftAreSaidAndNothingIsNewIsNot() {
        var problems = KSISUpdateProblems()
        problems.note("Prvá.")
        #expect(summary(KSISReadReport(), problems: problems).text == "Nepodarilo sa: Prvá.")
        #expect(summary(KSISReadReport(), marksLeft: 12).text.isEmpty)
        let history = summary(KSISReadReport(), withoutHistory: 2).text
        #expect(history.hasPrefix("História chýba"))
        #expect(!history.contains("Nič nové"))
    }

    // MARK: A page that ends where KSIS's pages end
    @Test func everyWholePageEndsWithTheFooterAndTheSamePageCutInHalfDoesNot() throws {
        let root = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let names = try FileManager.default.contentsOfDirectory(atPath: root.appending(path: "fixtures/ksis").path())
            .filter { $0.hasSuffix(".html") && !$0.hasPrefix("search_") && !$0.hasPrefix("couple_detail_") }
        #expect(names.count >= 16)
        for name in names {
            let html = try fixture(name)
            #expect(KSISPageShape.hasPageEnd(html), "\(name) has no footer")
            #expect(!KSISPageShape.hasPageEnd(String(html.prefix(html.count / 2))), "\(name) cut in half still has one")
        }
    }

    @Test func aSearchAndACouplesDetailArePartsOfAPageAndAreNotAskedForAFooter() throws {
        let search = try fixture("search_tanecny.html")
        let detail = try fixture("couple_detail_95397.html")
        #expect(!KSISPageShape.hasPageEnd(search))
        #expect(!KSISPageShape.hasPageEnd(detail))
        let searchURL = try #require(KSISBrowserView.nameSearchURL("Tanečný"))
        let detailURL = try #require(KSISBrowserView.coupleDetail(95397))
        #expect(KSISPageShape.isWhole(url: searchURL, html: search))
        #expect(KSISPageShape.isWhole(url: detailURL, html: detail))
    }

    @Test func anErrorPageOfAServerAndACutPageAreNotWholeOnAnyOtherPage() throws {
        let error = "<html><head><title>502 Bad Gateway</title></head><body><h1>Bad Gateway</h1></body></html>"
        for path in ["par.php?id=18978", "sutaz.php?sutaz_id=12094", "hodnot_sut.php?sutaz_id=12094", "slp_poradie.php?rok=2026"] {
            let url = try #require(KSISBrowserView.page(path))
            #expect(!KSISPageShape.isWhole(url: url, html: error), "\(path)")
            #expect(!KSISPageShape.isWhole(url: url, html: ""), "\(path)")
        }
        // The calendar and the couples list are one script (menu.php) with other arguments: no exemption for it.
        let calendar = try #require(KSISEvent.calendarURL())
        let html = try fixture("calendar.html")
        #expect(KSISPageShape.isWhole(url: calendar, html: html))
        #expect(!KSISPageShape.isWhole(url: calendar, html: String(html.prefix(html.count / 2))))
    }

    // MARK: A page that stops short is got again
    /// The pages the fake web view gives one after the other (the last one again and again), and how many it was asked
    /// for and how many breaths were taken between.
    private final class Fetches {
        private let results: [Result<KSISPage, KSISPageWaiter.Failure>]
        private(set) var fetched = 0
        private(set) var breaths = 0

        init(_ results: [Result<KSISPage, KSISPageWaiter.Failure>]) { self.results = results }

        func next() throws -> KSISPage {
            defer { fetched += 1 }
            return try results[min(fetched, results.count - 1)].get()
        }

        func breathe() { breaths += 1 }
    }

    private func page(whole: Bool) throws -> KSISPage {
        KSISPage(url: try #require(KSISBrowserView.page("par.php?id=18978")),
                 html: whole ? "<div class=\"footer\"><p>© KSIS 2026</p></div>" : "<table><tr><td>Dátum</td>")
    }

    private func get(_ fetches: Fetches, retries: Int = KSISWaitPolicy.retries) async throws -> KSISPage {
        try await KSISWaitPolicy.page(retries: retries, fetch: { try fetches.next() }, breathe: { fetches.breathe() })
    }

    /// The failure `get` ends with, nil when it gives a page.
    private func failure(of fetches: Fetches, retries: Int = KSISWaitPolicy.retries) async -> KSISPageWaiter.Failure? {
        do {
            _ = try await get(fetches, retries: retries)
            return nil
        } catch let failure as KSISPageWaiter.Failure {
            return failure
        } catch {
            return nil
        }
    }

    @Test func aWholePageIsTakenAtOnce() async throws {
        let fetches = Fetches([.success(try page(whole: true))])
        let got = try await get(fetches)
        #expect(KSISPageShape.hasPageEnd(got.html))
        #expect(fetches.fetched == 1)
        #expect(fetches.breaths == 0)
    }

    @Test func aPageThatStopsShortIsGotAgainAfterABreathAndTheWholeOneIsKept() async throws {
        let fetches = Fetches([.success(try page(whole: false)), .success(try page(whole: true))])
        let got = try await get(fetches)
        #expect(KSISPageShape.hasPageEnd(got.html))
        #expect(fetches.fetched == 2)
        #expect(fetches.breaths == 1)
    }

    @Test func aPageThatStaysCutShortIsReadAsItIsAfterTheTriesAndNeverStopsTheUpdate() async throws {
        let fetches = Fetches([.success(try page(whole: false))])
        let got = try await get(fetches)
        #expect(!KSISPageShape.hasPageEnd(got.html))
        #expect(fetches.fetched == KSISWaitPolicy.retries + 1)
        #expect(fetches.breaths == KSISWaitPolicy.retries)
    }

    @Test func aFailureAndACutPageShareTheSameTries() async throws {
        let fetches = Fetches([.failure(.network), .success(try page(whole: false)), .success(try page(whole: false)),
                               .success(try page(whole: true))])
        let got = try await get(fetches)
        // Three tries are all there are (the first and two more): the whole page behind them is never asked for.
        #expect(!KSISPageShape.hasPageEnd(got.html))
        #expect(fetches.fetched == 3)
    }

    @Test func aFailureAfterTheLastTryIsThrownAndAFailureBeforeItIsGotOver() async throws {
        let lost = Fetches([.failure(.timedOut)])
        #expect(await failure(of: lost) == .timedOut)
        #expect(lost.fetched == KSISWaitPolicy.retries + 1)

        let recovered = Fetches([.failure(.network), .success(try page(whole: true))])
        let got = try await get(recovered)
        #expect(KSISPageShape.hasPageEnd(got.html))
        #expect(recovered.breaths == 1)
    }

    @Test func withoutTriesAPageIsTakenAsItComesAndAFailureIsThrown() async throws {
        let cut = Fetches([.success(try page(whole: false))])
        _ = try await get(cut, retries: 0)
        #expect(cut.fetched == 1)
        let lost = Fetches([.failure(.network)])
        #expect(await failure(of: lost, retries: 0) == .network)
        #expect(lost.fetched == 1)
    }
}
