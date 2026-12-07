import SwiftUI
import Supabase

// MARK: - Gender
/// What the dancer says about themselves, to address them in the words that fit. "Nechcem uviesť" is an answer like the
/// others: the wording stays neutral and nothing else is asked or guessed. It lives with the account (Auth user metadata
/// `gender`, no table): the server never reads it, and a new iPhone gets it with the sign-in.
enum Gender: String, CaseIterable, Sendable {
    case man
    case woman
    /// "Nechcem uviesť". Stored as "none".
    case undisclosed = "none"

    /// The side KSIS gives the dancer in their couple: partner is the man, partnerka the woman.
    init?(ksisSide: String?) {
        switch ksisSide {
        case "partner": self = .man
        case "partnerka": self = .woman
        default: return nil
        }
    }

    /// What the account carries (`gender` in the Auth user metadata). Anything unknown counts as not answered.
    init?(metadata: [String: AnyJSON]?) {
        guard case let .string(raw)? = metadata?["gender"], let gender = Gender(rawValue: raw) else { return nil }
        self = gender
    }

    /// The dancer's own answer first, "Nechcem uviesť" included; only without one, what KSIS shows.
    static func resolved(chosen: Gender?, ksisSide: String?) -> Gender? {
        chosen ?? Gender(ksisSide: ksisSide)
    }

    var title: String {
        switch self {
        case .man: String(localized: "Muž")
        case .woman: String(localized: "Žena")
        case .undisclosed: String(localized: "Nechcem uviesť")
        }
    }
}

/// "Pohlavie" with Muž · Žena · Nechcem uviesť, and why it is asked. Used at sign-up, in the window for accounts without
/// a year and in the profile. Nothing is chosen until the dancer taps.
struct GenderField: View {
    @Binding var selection: Gender?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: "person.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(Color.gold400)
                    .frame(width: 22)
                    .accessibilityHidden(true)
                Text("Pohlavie")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.white)
            }
            PlannerChoice(options: Gender.allCases.map { (value: Gender?.some($0), title: $0.title) }, selection: $selection)
            Text("Podľa toho upravíme texty v appke. Pri „Nechcem uviesť“ ostanú neutrálne.")
                .font(.footnote)
                .foregroundColor(Color.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
