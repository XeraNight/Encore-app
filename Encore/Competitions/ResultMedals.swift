import SwiftUI

// MARK: - Ako ste dopadli
/// One circle per competition with the couple's place, a block per season, oldest first inside it. One gold for every
/// place, never gold, silver and bronze: filled for the podium, outlined for a final below it. The tapped competition
/// (the newest at first) is written out under the circles with the number of couples, so a 1st of 9 never looks like
/// a 1st of 40. When the card opens, the circles come up one after another.
struct ResultMedals: View {
    let results: [CompetitionResult]
    var titleSuffix = ""
    let open: (CompetitionResult) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pickedId: UUID?
    /// Turns true when the card is on screen; the circles come up one after another from then on.
    @State private var appeared = false

    private var picked: CompetitionResult? {
        results.first { $0.id == pickedId } ?? results.max { $0.date < $1.date }
    }

    /// Newest season first.
    private var seasons: [(year: Int, results: [CompetitionResult])] {
        let byYear: [Int: [CompetitionResult]] = Dictionary(grouping: results) { result in
            result.dateValue.map { SeasonStats.seasonStartYear(of: $0) } ?? 0
        }
        return byYear.keys.sorted(by: >).map { year in
            (year, (byYear[year] ?? []).sorted { $0.date < $1.date })
        }
    }

    var body: some View {
        let seasons = seasons
        // The circles come up in reading order, all within about 0.6 s however many there are.
        let order = Dictionary(seasons.flatMap(\.results).enumerated().map { ($1.id, $0) }, uniquingKeysWith: { first, _ in first })
        let step = min(0.035, 0.6 / Double(max(order.count, 1)))
        VStack(alignment: .leading, spacing: 10) {
            HomeSectionHeader(title: String(localized: "AKO STE DOPADLI?") + titleSuffix, systemImage: "medal.fill")
            VStack(alignment: .leading, spacing: 16) {
                ForEach(seasons, id: \.year) { season in
                    VStack(alignment: .leading, spacing: 10) {
                        if seasons.count > 1 {
                            Text(SeasonStats.seasonTitle(season.year))
                                .font(.caption.weight(.bold))
                                .foregroundColor(Color.textSecondary)
                        }
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 48), spacing: 8)], spacing: 8) {
                            ForEach(season.results) { medal($0, order: order[$0.id] ?? 0, step: step) }
                        }
                    }
                }
                HStack(spacing: 16) {
                    legend(String(localized: "na pódiu"), filled: true)
                    legend(String(localized: "vo finále"), filled: false)
                }
                if let picked {
                    Button { open(picked) } label: { detail(picked) }
                        .buttonStyle(.pressable(scale: 0.98))
                        // Last of all: the line about the newest competition comes in once the circles are there.
                        .opacity(appeared || reduceMotion ? 1 : 0)
                        .offset(y: appeared || reduceMotion ? 0 : 10)
                        .animation(reduceMotion ? nil : .easeOut(duration: 0.35).delay(Double(order.count) * step + 0.1), value: appeared)
                }
            }
            .padding(14)
            .homeCard(cornerRadius: 20)
        }
        .animation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.75), value: pickedId)
        .sensoryFeedback(.selection, trigger: pickedId)
        .onAppear { appeared = true }
    }

    private func medal(_ result: CompetitionResult, order: Int, step: Double) -> some View {
        let isPodium = (result.placement ?? .max) <= 3
        let isFinal = !isPodium && result.rounds?.contains(where: \.isFinal) == true
        let isPicked = result.id == picked?.id
        return Button { pickedId = result.id } label: {
            Text(verbatim: result.placement.map { "\($0)." } ?? "–")
                .font(.system(.subheadline, design: .rounded).weight(.heavy))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundColor(isPodium ? Color.obsidian900 : isFinal ? Color.gold400 : .white.opacity(0.65))
                .frame(width: 40, height: 40)
                .background(isPodium ? AnyShapeStyle(Color.goldLinearGradient) : AnyShapeStyle(Color.white.opacity(isFinal ? 0 : 0.09)), in: Circle())
                .overlay(Circle().strokeBorder(Color.gold400.opacity(isFinal ? 0.9 : 0), lineWidth: 2))
                .padding(4)
                .overlay(Circle().strokeBorder(Color.gold400.opacity(isPicked ? 1 : 0), lineWidth: 1.5))
                .scaleEffect(isPicked ? 1.08 : 1)
        }
        .buttonStyle(.pressable(scale: 0.88))
        .popsIn(appeared, order: order, step: step, bouncy: isPodium)
        .accessibilityLabel(Text(verbatim: "\(headline(result)), \(result.displayName)"))
        .accessibilityAddTraits(isPicked ? .isSelected : [])
    }

    private func legend(_ text: String, filled: Bool) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(filled ? AnyShapeStyle(Color.goldLinearGradient) : AnyShapeStyle(Color.clear))
                .overlay(Circle().strokeBorder(Color.gold400.opacity(filled ? 0 : 0.9), lineWidth: 1.5))
                .frame(width: 11, height: 11)
            Text(text)
                .font(.caption)
                .foregroundColor(Color.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }

    /// "3. miesto z 18 párov", and under it where and when. A tap opens the whole result.
    private func detail(_ result: CompetitionResult) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(headline(result))
                    .font(.system(.title3, design: .rounded).weight(.heavy))
                    .foregroundColor(.white)
                Text(whereAndWhen(result))
                    .font(.caption)
                    .foregroundColor(Color.textSecondary)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.bold))
                .foregroundColor(.white.opacity(0.4))
        }
        .padding(14)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func headline(_ result: CompetitionResult) -> String {
        guard let number = result.placement else { return result.placeLine }
        let place = result.placementText.isEmpty ? KSISPlace.ordinal(number) : KSISPlace.localized(result.placementText)
        let first = String(localized: "\(place) miesto")
        return result.coupleCount > 0 ? "\(first) \(String(localized: "z \(result.coupleCount) párov"))" : first
    }

    private func whereAndWhen(_ result: CompetitionResult) -> String {
        let name = result.displayName
        let town = ResultPlacesMap.town(of: result).flatMap { name.localizedCaseInsensitiveContains($0) ? nil : $0 }
        let date = result.dateValue?.formatted(.dateTime.day().month().year())
        return [name, town, date].compactMap { $0 }.joined(separator: " · ")
    }
}
