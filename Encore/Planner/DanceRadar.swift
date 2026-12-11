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

// MARK: - Corners
extension DanceRadar.Season {
    var hasValues: Bool { values.contains { $0 != nil } }

    /// Which way a dance points from the middle, as a point on the unit circle: x to the right, y down, the first dance
    /// at the top and the rest clockwise.
    static func direction(_ index: Int, of count: Int) -> CGPoint {
        let angle = -Double.pi / 2 + 2 * Double.pi * Double(index) / Double(max(count, 1))
        return CGPoint(x: cos(angle), y: sin(angle))
    }

    /// Where each dance's corner of the shape lies inside the unit circle. A dance without a record has no corner of its
    /// own: it lies on the straight line between the nearest dances with a record. The shape then passes it without a
    /// dent (drawn in the middle it would read as no crosses at all), and it can still flow into a shape that has that
    /// dance.
    var corners: [CGPoint] {
        let count = values.count
        let own: [CGPoint?] = values.enumerated().map { index, value in
            value.map {
                let direction = Self.direction(index, of: count), reach = min(max($0, 0), 1)
                return CGPoint(x: direction.x * reach, y: direction.y * reach)
            }
        }
        return own.indices.map { index in
            if let point = own[index] { return point }
            // The nearest dance with a record on each side, going round the circle.
            let before = (1..<max(count, 1)).map { (index - $0 + count) % count }.first { own[$0] != nil }
            let after = (1..<max(count, 1)).map { (index + $0) % count }.first { own[$0] != nil }
            guard let before, let after, let from = own[before], let to = own[after] else { return .zero }
            let span = (after - before + count) % count
            guard span > 0 else { return from }   // only one dance has a record
            let along = Double((index - before + count) % count) / Double(span)
            return CGPoint(x: from.x + (to.x - from.x) * along, y: from.y + (to.y - from.y) * along)
        }
    }
}

// MARK: - Card
/// The radar with the picked dance written out under it, the strongest one at first.
struct DanceRadarCard: View {
    /// Air between the edge of the glass card and what sits in it, for every card around a radar.
    static let inset: CGFloat = 18

    let radar: DanceRadar

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var picked: String?

    var body: some View {
        // After the other discipline is chosen the picked dance may not be on this radar: then the strongest one shows.
        let dance = picked.flatMap { radar.dances.contains($0) ? $0 : nil } ?? radar.best
        VStack(spacing: 18) {
            DanceRadarChart(radar: radar, picked: dance) { picked = $0 }
            if radar.hasBefore {
                HStack(spacing: 18) {
                    legend(String(localized: "Táto sezóna"), color: Color.gold400, dashed: false)
                    legend(String(localized: "Minulá sezóna"), color: .white.opacity(0.55), dashed: true)
                }
            }
            if let dance {
                let words = radar.words(for: dance)
                VStack(spacing: 4) {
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
                .padding(.horizontal, 14)
                .padding(.vertical, 14)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .accessibilityElement(children: .combine)
            }
        }
        .animation(reduceMotion ? nil : .spring(response: 0.38, dampingFraction: 0.78), value: picked)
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

// MARK: - Shape
/// A list of numbers that SwiftUI can mix, here the corners of a radar shape (x and y of one corner after the other).
/// Two lists are mixed number by number; a shorter one counts as zeros.
nonisolated struct RadarNumbers: VectorArithmetic, Equatable, Sendable {
    var values: [Double]

    init(values: [Double]) { self.values = values }

    init(points: [CGPoint]) { values = points.flatMap { [Double($0.x), Double($0.y)] } }

    static var zero: RadarNumbers { RadarNumbers(values: []) }
    static func + (lhs: RadarNumbers, rhs: RadarNumbers) -> RadarNumbers { combine(lhs, rhs, +) }
    static func - (lhs: RadarNumbers, rhs: RadarNumbers) -> RadarNumbers { combine(lhs, rhs, -) }
    mutating func scale(by rhs: Double) { values = values.map { $0 * rhs } }
    var magnitudeSquared: Double { values.reduce(0) { $0 + $1 * $1 } }

    private static func combine(_ lhs: RadarNumbers, _ rhs: RadarNumbers, _ operation: (Double, Double) -> Double) -> RadarNumbers {
        RadarNumbers(values: (0..<max(lhs.values.count, rhs.values.count)).map { index in
            operation(index < lhs.values.count ? lhs.values[index] : 0, index < rhs.values.count ? rhs.values[index] : 0)
        })
    }
}

/// One season's shape. While it animates, its corners are mixed number by number, so a change of numbers flows from the
/// old shape into the new one instead of jumping, and `grow` pulls the whole shape out of the middle.
struct RadarOutline: Shape {
    var corners: RadarNumbers
    var grow: Double
    let center: CGPoint
    let radius: CGFloat

    var animatableData: AnimatablePair<RadarNumbers, Double> {
        get { AnimatablePair(corners, grow) }
        set { (corners, grow) = (newValue.first, newValue.second) }
    }

    /// The corners on the card, whatever `rect` is: the radar draws all its layers on the same canvas.
    var points: [CGPoint] {
        stride(from: 0, to: corners.values.count - 1, by: 2).map { index in
            CGPoint(x: center.x + corners.values[index] * radius * grow, y: center.y + corners.values[index + 1] * radius * grow)
        }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        points.dropFirst().forEach { path.addLine(to: $0) }
        path.closeSubpath()
        return path
    }
}

// MARK: - Radar
/// Five corners, one per dance; a tap on a dance's name picks it.
struct DanceRadarChart: View {
    let radar: DanceRadar
    let picked: String?
    let pick: (String) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// False until the chart is on screen, then true: the shapes grow out of the middle once.
    @State private var grown = false

    var body: some View {
        GeometryReader { geo in
            // Room for a name above the top corners and under the bottom ones, and beside none of them, so no name
            // runs off the card. A pentagon reaches 1 radius up and 0.81 down; what is left over is air above and below.
            let radius = min((geo.size.height - 80) / 1.81, geo.size.width / 2 - 36)
            let used = radius * 1.81 + 64
            let center = CGPoint(x: geo.size.width / 2, y: (geo.size.height - used) / 2 + 32 + radius)
            let grow = grown ? 1.0 : 0.0
            let directions = radar.dances.indices.map { DanceRadar.Season.direction($0, of: radar.dances.count) }
            ZStack {
                ForEach(1...4, id: \.self) { ring in
                    polygon(directions.map { place($0, Double(ring) / 4, center, radius) })
                        .stroke(Color.white.opacity(ring == 4 ? 0.18 : 0.08), lineWidth: 1)
                }
                Path { path in
                    for direction in directions {
                        path.move(to: center)
                        path.addLine(to: place(direction, 1, center, radius))
                    }
                }
                .stroke(Color.white.opacity(0.08), lineWidth: 1)

                // Last season first, this one over it a moment later.
                outline(radar.before, last: true, grow: grow, center: center, radius: radius)
                outline(radar.now, last: false, grow: grow, center: center, radius: radius)

                ForEach(radar.dances.indices, id: \.self) { index in
                    if radar.now.values[index] != nil {
                        dot(radar.now.corners[index], isPicked: radar.dances[index] == picked, grow: grow, center: center, radius: radius)
                    }
                }

                ForEach(radar.dances.indices, id: \.self) { index in
                    let corner = place(directions[index], 1, center, radius)
                    label(radar.dances[index])
                        .position(x: corner.x, y: corner.y + (corner.y <= center.y ? -20 : 20))
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        // Plays when the chart comes into view, not when the screen is built: it may sit below the fold.
        .onScrollVisibilityChange(threshold: 0.3) { visible in
            if visible { grown = true }
        }
    }

    /// The grow-in of the shapes: last season, then this one with its dots a beat later.
    private func growth(delay: Double) -> Animation? {
        reduceMotion ? nil : .spring(response: 0.75, dampingFraction: 0.74).delay(delay)
    }

    /// One season's shape: filled, outlined, and out of sight (a point in the middle) while it has no record at all.
    private func outline(_ season: DanceRadar.Season, last: Bool, grow: Double, center: CGPoint, radius: CGFloat) -> some View {
        let shape = RadarOutline(corners: RadarNumbers(points: season.corners), grow: season.hasValues ? grow : 0,
                                 center: center, radius: radius)
        return ZStack {
            if last {
                shape.fill(Color.white.opacity(0.08))
                shape.stroke(Color.white.opacity(0.55), style: StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
            } else {
                shape.fill(Color.gold400.opacity(0.28))
                shape.stroke(Color.gold400, style: StrokeStyle(lineWidth: 2, lineJoin: .round))
            }
        }
        .animation(growth(delay: last ? 0 : 0.12), value: grown)
    }

    /// A dot on this season's corner. The picked one is bigger and sits in a soft halo.
    private func dot(_ corner: CGPoint, isPicked: Bool, grow: Double, center: CGPoint, radius: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(Color.gold400.opacity(0.25))
                .frame(width: 26, height: 26)
                .scaleEffect(isPicked ? 1 : 0.2)
                .opacity(isPicked ? 1 : 0)
            Circle()
                .fill(Color.gold400)
                .frame(width: isPicked ? 11 : 6, height: isPicked ? 11 : 6)
        }
        .position(x: center.x + corner.x * radius * grow, y: center.y + corner.y * radius * grow)
        .opacity(grow)
        .transition(.scale(scale: 0.2).combined(with: .opacity))
        .animation(growth(delay: 0.12), value: grown)
    }

    private func label(_ dance: String) -> some View {
        let isPicked = dance == picked
        let words = radar.words(for: dance)
        return Button { pick(dance) } label: {
            Text(DanceNames.display(dance))
                .font(.caption2.weight(.semibold))
                .foregroundColor(isPicked ? Color.obsidian900 : .white.opacity(0.85))
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                // The gold grows on the picked name while it fades from the one that was picked before.
                .background {
                    ZStack {
                        Capsule().fill(Color.white.opacity(0.08))
                        Capsule().fill(Color.gold400)
                            .scaleEffect(isPicked ? 1 : 0.8)
                            .opacity(isPicked ? 1 : 0)
                    }
                }
                .fixedSize()
                .frame(minWidth: 44, minHeight: 40)
                .contentShape(Rectangle())
        }
        .buttonStyle(.pressable(scale: 0.9))
        .accessibilityLabel(Text(verbatim: [DanceNames.display(dance), words.now, words.before].compactMap { $0 }.joined(separator: ", ")))
        .accessibilityAddTraits(isPicked ? .isSelected : [])
    }

    /// A point of the unit circle on the card: `reach` is the share of the radius.
    private func place(_ direction: CGPoint, _ reach: Double, _ center: CGPoint, _ radius: CGFloat) -> CGPoint {
        CGPoint(x: center.x + direction.x * reach * radius, y: center.y + direction.y * reach * radius)
    }

    private func polygon(_ points: [CGPoint]) -> Path {
        Path { path in
            guard let first = points.first else { return }
            path.move(to: first)
            points.dropFirst().forEach { path.addLine(to: $0) }
            path.closeSubpath()
        }
    }
}

// MARK: - Section in Vývoj
struct DanceRadarSection: View {
    let logs: [TrainingLogEntry]

    @ObservedObject private var competitions = CompetitionManager.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var metric: DanceRadar.Metric = .training
    @State private var discipline: DanceRadar.Discipline = .standard

    var body: some View {
        let radar = DanceRadar.make(metric, discipline, logs: logs, results: competitions.results)
        VStack(alignment: .leading, spacing: 10) {
            HomeSectionHeader(title: metric.question, systemImage: "pentagon")
            VStack(alignment: .leading, spacing: 20) {
                VStack(spacing: 10) {
                    PlannerChoice(options: DanceRadar.Metric.allCases.map { ($0, $0.title) }, selection: $metric)
                    PlannerChoice(options: DanceRadar.Discipline.allCases.map { ($0, $0.title) }, selection: $discipline)
                }
                if radar.hasData {
                    // The same card for every choice: its shapes flow from one set of numbers to the other.
                    DanceRadarCard(radar: radar)
                        .transition(.scale(scale: 0.92).combined(with: .opacity))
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
            .padding(DanceRadarCard.inset)
            .homeCard(cornerRadius: 20)
            .animation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.82), value: radar)
        }
        .task(id: metric) {
            // KSIS results only when that view is chosen and they are not loaded yet.
            if metric == .competitions && competitions.results.isEmpty { await competitions.loadAllData() }
        }
    }
}
