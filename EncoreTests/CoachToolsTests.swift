import Testing
import Foundation
@testable import Encore

/// Guest coach keys must round-trip through the QR link and nothing else may pass as a key.
struct CoachToolsTests {

    @Test func keyLinkRoundTrips() throws {
        let token = "0123456789abcdef0123456789abcdef"
        let link = try #require(GuestCoachLink.url(token: token))
        #expect(link.absoluteString == "encore://guest?k=\(token)")
        #expect(GuestCoachLink.token(from: link.absoluteString) == token)
        #expect(GuestCoachLink.token(from: "  \(link.absoluteString)\n") == token)
    }

    @Test func onlyAWellFormedKeyIsAccepted() {
        #expect(GuestCoachLink.token(from: "encore://guest?k=1234") == nil)                                  // too short
        #expect(GuestCoachLink.token(from: "encore://guest?k=0123456789abcdef0123456789abcdeg") == nil)     // not hex
        #expect(GuestCoachLink.token(from: "https://guest?k=0123456789abcdef0123456789abcdef") == nil)     // other scheme
        #expect(GuestCoachLink.token(from: "encore://add?k=0123456789abcdef0123456789abcdef") == nil)      // invite link
        #expect(GuestCoachLink.token(from: "ENC1:routine-share-code") == nil)                               // routine QR
        #expect(GuestCoachLink.token(from: "encore://guest?k=0123456789ABCDEF0123456789ABCDEF") == "0123456789abcdef0123456789abcdef")
    }

    @Test func lessonDateIsTheLocalDay() throws {
        var components = DateComponents()
        components.year = 2026
        components.month = 10
        components.day = 9
        components.hour = 23
        components.minute = 30
        let lateEvening = try #require(Calendar.current.date(from: components))
        #expect(CoachLesson.dayString(lateEvening) == "2026-10-09")
    }
}
