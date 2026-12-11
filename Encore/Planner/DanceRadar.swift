import SwiftUI

// MARK: - Ktorý tanec ide
/// One value per dance for this season and for the last one, so the two shapes show progress. Every value is counted
/// from the dancer's own records; nothing is estimated.
struct DanceRadar: Equatable {
    enum Metric: String, CaseIterable, Identifiable {
        case training, competitions
        var id: String { rawValue }
        var title: String { self == .training ? String(localized: "Tréning") : String(localized: "Súťaže") }
        /// The one question the card answers.
        var question: String {
            self == .training ? String(localized: "ČO NAJVIAC TRÉNUJEŠ?") : String(localized: "KTORÝ TANEC VÁM IDE?")
        }
    }

    enum Discipline: String, CaseIterable, Identifiable {
        case standard, latin
        var id: String { rawValue }
        var title: String { self == .standard ? String(localized: "ŠTT") : String(localized: "LAT") }
        /// Dances as Encore stores them, in the order KSIS dances them.
        var dances: [String] { self == .standard ? Array(DanceNames.order.prefix(5)) : Array(DanceNames.order.suffix(5)) }
        var ksisCode: String { self == .standard ? "STT" : "LAT" }

        /// nil for the ten-dance and the rest, which are not five dances.
        init?(ksisCode: String) {
            guard let match = Self.allCases.first(where: { $0.ksisCode == ksisCode }) else { return nil }
            self = match
        }
    }

    struct Season: Equatable {
        /// How far from the middle each dance is drawn, 0…1; nil where there is no record.
        let values: [Double?]
        /// What the words say: crosses out of ten, or trainings with the dance.
        let numbers: [Int?]
    }

    let metric: Metric
    let dances: [String]
    let before: Season
    let now: Season

    var hasData: Bool { (before.values + now.values).contains { $0 != nil } }
    var hasBefore: Bool { before.values.contains { $0 != nil } }

    /// The strongest dance of this season, or of the last one while this season has nothing yet. Of two level ones the
    /// first in KSIS's order.
    var best: String? {
        let season = now.values.contains { $0 != nil } ? now : before
        return zip(dances, season.values)
            .compactMap { dance, value in value.map { (dance: dance, value: $0) } }
            .max { $0.value < $1.value }?.dance
    }

    /// "8 z 10 krížikov" and "minulú sezónu 6 z 10", or how many trainings had the dance.
    func words(for dance: String) -> (now: String, before: String?) {
        guard let index = dances.firstIndex(of: dance) else { return ("", nil) }
        let current = now.numbers[index], last = before.numbers[index]
        switch metric {
        case .competitions:
            return (current.map { String(localized: "\($0) z 10 krížikov") } ?? String(localized: "túto sezónu ešte nič"),
                    last.map { String(localized: "minulú sezónu \($0) z 10") })
        case .training:
            return (String(localized: "\(current ?? 0)× na tréningu"),
                    last.map { String(localized: "minulú sezónu \($0)×") })
        }
    }

    static func make(_ metric: Metric, _ discipline: Discipline, logs: [TrainingLogEntry], results: [CompetitionResult],
                     today: Date = Date()) -> DanceRadar {
        let year = SeasonStats.seasonStartYear(of: today)
        let dances = discipline.dances
        func season(_ start: Int) -> Season {
            switch metric {
            case .training:
                let mine = logs.filter { SeasonStats.seasonStartYear(of: $0.day) == start }
                let counts = dances.map { dance in mine.filter { $0.dancesNamed.contains(dance) }.count }
                // Against the busiest dance of the same season: this one is not over, so its counts are smaller.
                guard let most = counts.max(), most > 0 else {
                    return Season(values: dances.map { _ in nil }, numbers: dances.map { _ in nil })
                }
                return Season(values: counts.map { Double($0) / Double(most) }, numbers: counts)
            case .competitions:
                let rated = SeasonStats(results: results, seasonStartYear: start)
                    .disciplines.first { $0.code == discipline.ksisCode }?.dances ?? []
                let rates = dances.map { dance in rated.first { $0.dance == dance }?.rate }
                return Season(values: rates, numbers: rates.map { rate in rate.map { Int(($0 * 10).rounded()) } })
            }
        }
        return DanceRadar(metric: metric, dances: dances, before: season(year - 1), now: season(year))
    }
}

extension TrainingLogEntry {
    /// The dances a reflection names: the training's dance and the dance of each feeling.
    var dancesNamed: Set<String> {
        Set([danceName].compactMap { $0 } + moments.compactMap(\.danceName))
    }
}

// MARK: - Card
/// The radar with the picked dance written out under it, the strongest one at first.
struct DanceRadarCard: View {
    let radar: DanceRadar

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var picked: String?

    var body: some View {
        let dance = picked ?? radar.best
        VStack(spacing: 12) {
            DanceRadarChart(radar: radar, picked: dance) { picked = $0 }
            if radar.hasBefore {
                HStack(spacing: 16) {
                    legend(String(localized: "Táto sezóna"), color: Color.gold400, dashed: false)
                    legend(String(localized: "Minulá sezóna"), color: .white.opacity(0.55), dashed: true)
                }
            }
            if let dance {
                let words = radar.words(for: dance)
                VStack(spacing: 3) {
                    Text(verbatim: "\(DanceNames.display(dance)): \(words.now)")
                        .font(.system(.title3, design: .rounded).weight(.heavy))
                        .foregroundColor(.white)
                        .contentTransition(.numericText())
                    if let before = words.before {
                        Text(before)
                            .font(.subheadline)
                            .foregroundColor(Color.textSecondary)
                    }
                }
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .padding(12)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .accessibilityElement(children: .combine)
            }
        }
        .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.8), value: picked)
        .sensoryFeedback(.selection, trigger: picked)
    }

    private func legend(_ title: String, color: Color, dashed: Bool) -> some View {
        HStack(spacing: 6) {
            Capsule()
                .stroke(color, style: StrokeStyle(lineWidth: 2, dash: dashed ? [3, 3] : []))
                .frame(width: 18, height: 2)
            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundColor(.white.opacity(0.8))
        }
    }
}

// MARK: - Radar
/// Five corners, one per dance; a tap on a dance's name picks it.
struct DanceRadarChart: View {
    let radar: DanceRadar
    let picked: String?
    let pick: (String) -> Void

    var body: some View {
        GeometryReader { geo in
            // Room for a name above the top corners and under the bottom ones, and beside none of them, so no name
            // runs off the card. A pentagon reaches 1 radius up and 0.81 down.
            let radius = min((geo.size.height - 64) / 1.81, geo.size.width / 2 - 36)
            let center = CGPoint(x: geo.size.width / 2, y: radius + 32)
            ZStack {
                ForEach(1...4, id: \.self) { ring in
                    outline(radar.dances.map { _ in Double(ring) / 4 }, center, radius)
                        .stroke(Color.white.opacity(ring == 4 ? 0.18 : 0.08), lineWidth: 1)
                }
                Path { path in
                    for index in radar.dances.indices {
                        path.move(to: center)
                        path.addLine(to: point(index, 1, center, radius))
                    }
                }
                .stroke(Color.white.opacity(0.08), lineWidth: 1)

                let before = outline(radar.before.values, center, radius)
                before.fill(Color.white.opacity(0.08))
                before.stroke(Color.white.opacity(0.55), style: StrokeStyle(lineWidth: 1.5, dash: [4, 4]))

                let now = outline(radar.now.values, center, radius)
                now.fill(Color.gold400.opacity(0.28))
                now.stroke(Color.gold400, lineWidth: 2)
                ForEach(radar.dances.indices, id: \.self) { index in
                    if let value = radar.now.values[index] {
                        let size: CGFloat = radar.dances[index] == picked ? 11 : 6
                        Circle()
                            .fill(Color.gold400)
                            .frame(width: size, height: size)
                            .position(point(index, value, center, radius))
                    }
                }

                ForEach(radar.dances.indices, id: \.self) { index in
                    let corner = point(index, 1, center, radius)
                    label(radar.dances[index])
                        .position(x: corner.x, y: corner.y + (corner.y <= center.y ? -20 : 20))
                }
            }
        }
        .aspectRatio(1.1, contentMode: .fit)
    }

    private func label(_ dance: String) -> some View {
        let isPicked = dance == picked
        let words = radar.words(for: dance)
        return Button { pick(dance) } label: {
            Text(DanceNames.display(dance))
                .font(.caption2.weight(isPicked ? .heavy : .semibold))
                .foregroundColor(isPicked ? Color.obsidian900 : .white.opacity(0.85))
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(isPicked ? Color.gold400 : Color.white.opacity(0.08), in: Capsule())
                .fixedSize()
                .frame(minWidth: 44, minHeight: 40)
                .contentShape(Rectangle())
        }
        .buttonStyle(.pressable(scale: 0.9))
        .accessibilityLabel(Text(verbatim: [DanceNames.display(dance), words.now, words.before].compactMap { $0 }.joined(separator: ", ")))
        .accessibilityAddTraits(isPicked ? .isSelected : [])
    }

    /// The first dance at the top, the rest clockwise.
    private func point(_ index: Int, _ value: Double, _ center: CGPoint, _ radius: CGFloat) -> CGPoint {
        let angle = -Double.pi / 2 + 2 * Double.pi * Double(index) / Double(max(radar.dances.count, 1))
        return CGPoint(x: center.x + CGFloat(cos(angle) * value) * radius, y: center.y + CGFloat(sin(angle) * value) * radius)
    }

    /// A dance without a record gets no corner: drawn in the middle, it would read as no crosses at all.
    private func outline(_ values: [Double?], _ center: CGPoint, _ radius: CGFloat) -> Path {
        Path { path in
            let corners = values.enumerated().compactMap { index, value in
                value.map { point(index, min(max($0, 0), 1), center, radius) }
            }
            guard let first = corners.first else { return }
            path.move(to: first)
            corners.dropFirst().forEach { path.addLine(to: $0) }
            path.closeSubpath()
        }
    }
}

// MARK: - Section in Vývoj
struct DanceRadarSection: View {
    let logs: [TrainingLogEntry]

    @ObservedObject private var competitions = CompetitionManager.shared
    @State private var metric: DanceRadar.Metric = .training
    @State private var discipline: DanceRadar.Discipline = .standard

    var body: some View {
        let radar = DanceRadar.make(metric, discipline, logs: logs, results: competitions.results)
        VStack(alignment: .leading, spacing: 10) {
            HomeSectionHeader(title: metric.question, systemImage: "pentagon")
            VStack(alignment: .leading, spacing: 12) {
                PlannerChoice(options: DanceRadar.Metric.allCases.map { ($0, $0.title) }, selection: $metric)
                PlannerChoice(options: DanceRadar.Discipline.allCases.map { ($0, $0.title) }, selection: $discipline)
                if radar.hasData {
                    DanceRadarCard(radar: radar)
                        .id("\(metric.rawValue).\(discipline.rawValue)")
                        .transition(.scale(scale: 0.85).combined(with: .opacity))
                } else {
                    Text(metric == .training
                         ? "Pri reflexii po tréningu vyber tanec a tvar sa tu začne kresliť."
                         : "V Súťažiach ulož krížiky porotcov zo súťaží.")
                        .font(.footnote)
                        .foregroundColor(.white.opacity(0.7))
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.vertical, 8)
                }
            }
            .padding(14)
            .homeCard(cornerRadius: 20)
            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: radar)
        }
        .sensoryFeedback(.selection, trigger: metric)
        .sensoryFeedback(.selection, trigger: discipline)
        .task(id: metric) {
            // KSIS results only when that view is chosen and they are not loaded yet.
            if metric == .competitions && competitions.results.isEmpty { await competitions.loadAllData() }
        }
    }
}
