import SwiftUI

// MARK: - Birth year
/// Only the year is kept (`profiles.birth_year`). Whoever may still be under 16 is found only by the dancer ID or the
/// QR code (`search_dancers`), and a parent agrees at sign-up: Slovakia keeps the GDPR age of 16 (art. 8).
enum BirthYear {
    static var currentYear: Int { Calendar.current.component(.year, from: Date()) }

    /// Newest first: people look for their own year from the top.
    static var choices: [Int] { Array((currentYear - 100)...(currentYear - 5)).reversed() }

    /// Born after (this year − 17) may still be 15 today. The server's name search uses the same line.
    static func needsParentConsent(_ year: Int) -> Bool { year > currentYear - 17 }

    static func isComplete(_ year: Int?, parentConsent: Bool) -> Bool {
        guard let year else { return false }
        return !needsParentConsent(year) || parentConsent
    }
}

/// The year, and under 16 the parent's consent. Used at sign-up and when an account has no year yet.
struct BirthYearField: View {
    @Binding var year: Int?
    @Binding var parentConsent: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "calendar")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(Color.gold400)
                    .frame(width: 22)
                    .accessibilityHidden(true)
                Text("Rok narodenia")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.white)
                Spacer(minLength: 8)
                Picker("Rok narodenia", selection: $year.animation(.spring(response: 0.35, dampingFraction: 0.85))) {
                    Text("Vyber").tag(Int?.none)
                    ForEach(BirthYear.choices, id: \.self) { choice in
                        Text(String(choice)).tag(Int?.some(choice))
                    }
                }
                .pickerStyle(.menu)
                .tint(Color.gold400)
                .labelsHidden()
            }
            .frame(minHeight: 44)
            .sensoryFeedback(.selection, trigger: year)

            if let year, BirthYear.needsParentConsent(year) {
                PlannerToggleRow(
                    title: String(localized: "Rodič alebo zákonný zástupca súhlasí"),
                    subtitle: String(localized: "Pod 16 rokov to vyžaduje zákon. Podľa mena ťa nikto nenájde, len cez ID tanečníka alebo QR kód."),
                    systemImage: "figure.and.child.holdinghands",
                    isOn: $parentConsent
                )
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
    }
}
