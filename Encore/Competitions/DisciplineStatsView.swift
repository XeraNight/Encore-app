import Charts
import SwiftUI

// MARK: - Štandard / Latina / Desaťtance
/// One couple in one discipline: class and points as KSIS has them, the Slovenský pohár, and where the
/// couple placed, how each dance fared and who judged it. Only what KSIS publishes is counted: dances are rated,
/// judges are listed by how often they judged the couple, never ranked. The ten-dance has no class, points or cup in
/// KSIS, so it shows none of the three.
struct DisciplineStatsView: View {
    let couple: UserCouple
    /// "STT", "LAT" or "10T".
    let discipline: String

    @ObservedObject private var manager = CompetitionManager.shared
    @ObservedObject private var cupStore = SlovakCupStore.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Everything by default; a season picked stays picked.
    @AppStorage("disciplineStatsScope") private var scope = Scope.all
    @State private var pickedDate: Date?
    @State private var pickedId: UUID?
    @State private var openJudge: String?
    /// The town picked on the map of where the couple danced.
    @State private var pickedTown: String?
    @State private var showsAllJudges = false
    @State private var selectedResult: CompetitionResult?
    @State private var browser: KSISBrowserTarget?
    @State private var appeared = false
    /// The crosses line starts to draw itself once it is on screen, not when the screen opens far above it.
    @State private var lineDrawn = false
    /// The points counted so far while the card opens; from 0 up to the real number.
    @State private var shownPoints = 0

    private enum Scope: String, CaseIterable {
        case all, season, previous

        var title: String {
            switch self {
            case .all: return String(localized: "Celkovo")
            case .season: return String(localized: "Táto sezóna")
            case .previous: return String(localized: "Minulá sezóna")
            }
        }
    }

    /// " · 2026/27" on every section while one season is picked, so a short list never looks like all of them.
    private var scopeSuffix: String {
        seasonYear.map { " · \(SeasonStats.seasonTitle($0))" } ?? ""
    }

    /// One point in the chart: a competition with its share of crosses.
    private struct Point: Identifiable {
        let id: UUID
        let date: Date
        let value: Double
    }

    private var title: String { CompetitionResult.disciplineTitle(of: discipline) }
    private var isTenDance: Bool { discipline == "10T" }
    /// Nothing saved in this period: a whole sentence per discipline, because Slovak declines its name.
    private var emptyPeriod: String {
        if isTenDance { return String(localized: "V tomto období nemáte v desaťtancoch uloženú žiadnu súťaž.") }
        return discipline == "LAT"
            ? String(localized: "V tomto období nemáte v latine uloženú žiadnu súťaž.")
            : String(localized: "V tomto období nemáte v štandarde uloženú žiadnu súťaž.")
    }
    private var standing: UserCouple.Standing { discipline == "LAT" ? couple.lat : couple.stt }
    private var spring: Animation? { reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.85) }

    private var seasonYear: Int? {
        let now = SeasonStats.seasonStartYear(of: Date())
        switch scope {
        case .season: return now
        case .previous: return now - 1
        case .all: return nil
        }
    }

    /// The discipline's competitions in the scope, newest first.
    private var results: [CompetitionResult] {
        manager.results(for: couple)
            .filter { $0.discipline == discipline }
            .filter { result in seasonYear == nil || result.dateValue.map { SeasonStats.seasonStartYear(of: $0) } == seasonYear }
            .sorted { $0.date > $1.date }
    }

    var body: some View {
        let results = results
        let stats = SeasonStats(results: results, seasonStartYear: nil)
        ZStack {
            EllegancePageBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    if !isTenDance { standingCard }
                    scopePicker
                    tiles(results, stats)
                    if !isTenDance { cupSection }
                    if results.isEmpty {
                        note(emptyPeriod)
                    } else {
                        ResultMedals(results: results, titleSuffix: scopeSuffix) { selectedResult = $0 }
                        dancesSection(stats)
                        crossesChart(results, stats)
                        judgesSection(results)
                        placesSection(results)
                    }
                    if !results.isEmpty { competitionsSection(results) }
                    footnote(results)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 120)
                .animation(spring, value: scope)
            }
            .softTopEdge()
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.selection, trigger: scope)
        .sensoryFeedback(.selection, trigger: pickedId)
        .onChange(of: scope) { _, _ in
            pickedId = nil
            pickedTown = nil
        }
        .onAppear {
            withAnimation(reduceMotion ? nil : .spring(response: 0.8, dampingFraction: 0.85).delay(0.1)) { appeared = true }
            withAnimation(reduceMotion ? nil : .easeOut(duration: 1.1).delay(0.25)) { shownPoints = standing.points ?? 0 }
        }
        .onChange(of: standing.points) { _, points in
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.7)) { shownPoints = points ?? 0 }
        }
        .sheet(item: $selectedResult) { result in
            KSISResultDetailView(result: result) { url in
                selectedResult = nil
                browser = KSISBrowserTarget(url: url)
            }
        }
        .fullScreenCover(item: $browser) { KSISBrowserView(startURL: $0.url) }
        .preferredColorScheme(.dark)
    }

    // MARK: Class and points
    private var standingCard: some View {
        HStack(alignment: .center, spacing: 16) {
            Text(standing.className ?? "–")
                .font(.system(size: 52, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
                .frame(minWidth: 56)
                .popsIn(appeared, order: 0, bouncy: true)
            VStack(alignment: .leading, spacing: 5) {
                Text(couple.title)
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.white)
                    .lineLimit(2)
                HStack(spacing: 12) {
                    pointsLabel
                    Label("\(standing.finals.map(String.init) ?? "–") finále", systemImage: "rosette")
                }
                .font(.caption.weight(.bold))
                .foregroundColor(.white.opacity(0.8))
                if let change = standing.lastChange.flatMap({ KSISBrowserView.displayDate($0, numeric: true) }) {
                    Text("Zmena triedy alebo bodov \(change)")
                        .font(.caption2)
                        .foregroundColor(Color.textSecondary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .homeCard(cornerRadius: 20)
        .accessibilityElement(children: .combine)
    }

    /// The points roll up from 0 when the card opens. The finished text sits underneath, unseen, so nothing next to
    /// it shifts while the number grows.
    private var pointsLabel: some View {
        let shown = reduceMotion ? (standing.points ?? 0) : shownPoints
        return Label {
            Text(verbatim: Self.pointsText(standing.points))
                .monospacedDigit()
                .hidden()
                .overlay(alignment: .leading) {
                    if standing.points == nil {
                        Text(verbatim: Self.pointsText(nil))
                    } else {
                        CountingText(value: Double(shown)) { Self.pointsText($0) }
                    }
                }
        } icon: {
            Image(systemName: "star.fill")
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: Self.pointsText(standing.points)))
    }

    private static func pointsText(_ points: Int?) -> String {
        points.map { String(localized: "\($0) bodov") } ?? String(localized: "– bodov")
    }

    // MARK: Period
    private var scopePicker: some View {
        HStack(spacing: 8) {
            ForEach(Scope.allCases, id: \.self) { item in
                Button { scope = item } label: { FilterChip(title: item.title, isOn: scope == item) }
                    .buttonStyle(.pressable)
            }
        }
    }

    private func tiles(_ results: [CompetitionResult], _ stats: SeasonStats) -> some View {
        HStack(spacing: 10) {
            tile("\(results.count)", String(localized: "súťaží"))
            tile("\(results.filter { ($0.placement ?? .max) <= 3 }.count)", String(localized: "na pódiu"))
            tile(stats.bestPlaceLine ?? "–", String(localized: "najlepšie"))
        }
        .padding(14)
        .homeCard(cornerRadius: 20)
    }

    private func tile(_ value: String, _ caption: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.system(.title3, design: .rounded).weight(.heavy))
                .foregroundColor(Color.gold300)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .contentTransition(.numericText())
            Text(caption)
                .font(.caption2.weight(.semibold))
                .foregroundColor(Color.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    // MARK: Slovenský pohár
    /// The last table read from KSIS, with the couple's row; only for couples in the cup in this discipline.
    @ViewBuilder
    private var cupSection: some View {
        let cupDiscipline: SlovakCup.Discipline = discipline == "LAT" ? .latin : .standard
        if let group = SlovakCup.Group(ageCategory: couple.ageCategory),
           SlovakCup.disciplines(for: couple).contains(cupDiscipline) {
            let saved = cupStore.standings(group: group, discipline: cupDiscipline)
            let entry = saved.flatMap { SlovakCup.entry(in: $0.standings, for: couple) }
            VStack(alignment: .leading, spacing: 10) {
                HomeSectionHeader(title: String(localized: "SLOVENSKÝ POHÁR"), systemImage: "trophy.fill")
                VStack(alignment: .leading, spacing: 12) {
                    if let saved, let entry {
                        SlovakCupStatusView(status: SlovakCup.status(of: entry, in: saved.standings, group: group),
                                            showsChampionship: group == .adults || (couple.ageCategory ?? "").contains("II"))
                        SlovakCupTable(standings: saved.standings, own: entry.parId)
                    } else {
                        Text(saved == nil ? "Poradie sa načíta pri Aktualizovať z KSIS." : "V tomto poradí zatiaľ nie ste.")
                            .font(.footnote)
                            .foregroundColor(.white.opacity(0.7))
                    }
                    HStack {
                        if let saved {
                            Text("Načítané \(EncoreTime.dayAndClock(saved.readAt))")
                                .font(.caption)
                                .foregroundColor(Color.textSecondary)
                        }
                        Spacer(minLength: 8)
                        Button {
                            if let url = SlovakCup.standingsURL(group: group, discipline: cupDiscipline) {
                                browser = KSISBrowserTarget(url: url)
                            }
                        } label: {
                            Label("Poradie v KSIS", systemImage: "list.number")
                                .font(.caption.weight(.bold))
                                .foregroundColor(Color.gold400)
                                .frame(minHeight: 36)
                        }
                        .buttonStyle(.pressable)
                    }
                }
                .padding(14)
                .homeCard(cornerRadius: 20)
            }
        }
    }

    // MARK: Crosses over time
    @ViewBuilder
    private func crossesChart(_ results: [CompetitionResult], _ stats: SeasonStats) -> some View {
        let points: [Point] = stats.timeline.compactMap { item in
            item.rate.map { Point(id: item.id, date: item.date, value: $0 * 100) }
        }
        // One competition draws no line.
        if points.count > 1 {
            VStack(alignment: .leading, spacing: 10) {
                HomeSectionHeader(title: String(localized: "KRÍŽIKY V ČASE") + scopeSuffix, systemImage: "chart.xyaxis.line")
                VStack(alignment: .leading, spacing: 10) {
                    chart(points)
                        .mask { WipeMask(progress: lineDrawn || reduceMotion ? 1 : 0) }
                        .animation(reduceMotion ? nil : .easeInOut(duration: 1.0).delay(0.1), value: lineDrawn)
                        .onScrollVisibilityChange(threshold: 0.4) { if $0 { lineDrawn = true } }
                    if let picked = results.first(where: { $0.id == pickedId }) {
                        Button { selectedResult = picked } label: {
                            CompetitionResultRow(result: picked, isMissingMarks: manager.isMissingMarks(picked))
                                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.pressable(scale: 0.98))
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    } else {
                        Text("Podiel krížikov zo všetkých tancov a kôl. Ťukni na bod a uvidíš súťaž.")
                            .font(.caption)
                            .foregroundColor(Color.textSecondary)
                    }
                }
                .padding(14)
                .homeCard(cornerRadius: 20)
                .animation(spring, value: pickedId)
            }
        }
    }

    private func chart(_ points: [Point]) -> some View {
        Chart(points) { point in
            LineMark(x: .value("Dátum", point.date), y: .value("Hodnota", point.value))
                .foregroundStyle(Color.gold400.opacity(0.55))
                .interpolationMethod(.monotone)
            PointMark(x: .value("Dátum", point.date), y: .value("Hodnota", point.value))
                .foregroundStyle(point.id == pickedId ? Color.encoreCrimsonLight : Color.gold300)
                .symbolSize(point.id == pickedId ? 140 : 50)
        }
        .chartYScale(domain: .automatic(includesZero: true))
        .chartYAxis {
            AxisMarks(position: .trailing, values: [0.0, 50, 100]) { value in
                AxisGridLine().foregroundStyle(ChartAxisText.grid)
                AxisValueLabel {
                    ChartAxisText("\(Int((value.as(Double.self) ?? 0).rounded())) %")
                }
            }
        }
        .chartXAxis {
            let dates = Set([points.map(\.date).min(), points.map(\.date).max()].compactMap { $0 }).sorted()
            let spansYear = (dates.last?.timeIntervalSince(dates.first ?? .now) ?? 0) > 300 * 24 * 3600
            AxisMarks(values: dates) { value in
                // The first date starts at its point and the last one ends at its point, so neither runs off the card.
                AxisValueLabel(anchor: dates.count == 1 ? .top : value.index == 0 ? .topLeading : .topTrailing) {
                    if let date = value.as(Date.self) { ChartAxisText(Self.axisDate(date, withYear: spansYear)) }
                }
            }
        }
        .chartXScale(range: .plotDimension(padding: 18))
        .chartXSelection(value: $pickedDate)
        .onChange(of: pickedDate) { _, date in
            guard let date else { return }
            pickedId = points.min { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) }?.id
        }
        .frame(height: 190)
        .accessibilityLabel("Podiel krížikov v čase")
    }

    /// "7. 9." within a year, "9/24" over a longer time: short enough for the first and last date to fit.
    private static func axisDate(_ date: Date, withYear: Bool) -> String {
        let parts = PlannerCalendar.calendar.dateComponents([.day, .month, .year], from: date)
        let day = parts.day ?? 0, month = parts.month ?? 0, year = (parts.year ?? 0) % 100
        return withYear ? "\(month)/\(String(format: "%02d", year))" : "\(day). \(month)."
    }

    // MARK: Dances
    @ViewBuilder
    private func dancesSection(_ stats: SeasonStats) -> some View {
        // This season against the last one, whatever period is picked above.
        let radar = DanceRadar.Discipline(ksisCode: discipline)
            .map { DanceRadar.make(.competitions, $0, logs: [], results: manager.results(for: couple)) }
        if let radar, radar.hasData {
            VStack(alignment: .leading, spacing: 10) {
                HomeSectionHeader(title: radar.metric.question, systemImage: "pentagon")
                DanceRadarCard(radar: radar)
                    .padding(DanceRadarCard.inset)
                    .homeCard(cornerRadius: 20)
            }
        }
        WorkOnCard(results: manager.results(for: couple).filter { $0.discipline == discipline })
        if let rated = stats.disciplines.first {
            // Bars where there is no radar: the ten-dance, or crosses only from older seasons.
            if radar?.hasData != true, !rated.dances.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    HomeSectionHeader(title: String(localized: "KRÍŽIKY PODĽA TANCOV") + scopeSuffix, systemImage: "xmark.circle")
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(rated.dances) { dance in
                            crossBar(dance, isWeakest: dance.id == rated.weakest?.id)
                        }
                    }
                    .padding(14)
                    .homeCard(cornerRadius: 20)
                }
            }
            if !rated.finals.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    HomeSectionHeader(title: String(localized: "VO FINÁLE") + scopeSuffix, systemImage: "trophy.fill")
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(rated.finals) { final in
                            HStack {
                                Text(DanceNames.display(final.dance))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundColor(.white)
                                Spacer()
                                Text(final.average.formatted(.number.precision(.fractionLength(1))))
                                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                                    .monospacedDigit()
                                    .foregroundColor(Color.gold300)
                            }
                            .accessibilityElement(children: .combine)
                        }
                        Text("Priemerné miesto, na ktoré vás porotcovia vo finále dali. Menej je lepšie.")
                            .font(.caption)
                            .foregroundColor(Color.textSecondary)
                    }
                    .padding(14)
                    .homeCard(cornerRadius: 20)
                }
            }
        }
    }

    private func crossBar(_ dance: SeasonStats.DanceRate, isWeakest: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(DanceNames.display(dance.dance))
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.white)
                Spacer()
                Text("\(Int((dance.rate * 100).rounded())) %")
                    .font(.system(.subheadline, design: .rounded).weight(.heavy))
                    .monospacedDigit()
                    .foregroundColor(isWeakest ? Color.latinRed : Color.gold300)
                    .contentTransition(.numericText())
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.08))
                    Capsule()
                        .fill(isWeakest
                              ? AnyShapeStyle(Color.latinRed)
                              : AnyShapeStyle(LinearGradient(colors: [Color.gold400, Color.gold500], startPoint: .leading, endPoint: .trailing)))
                        .frame(width: geo.size.width * (appeared ? dance.rate : 0))
                }
            }
            .frame(height: 8)
            .animation(.spring(response: 0.6, dampingFraction: 0.85), value: dance.rate)
            Text("\(dance.crosses) z \(dance.marks) krížikov")
                .font(.caption2)
                .foregroundColor(.white.opacity(0.45))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(DanceNames.display(dance.dance)): \(Int((dance.rate * 100).rounded())) percent krížikov, \(dance.crosses) z \(dance.marks)")
    }

    // MARK: Judges
    @ViewBuilder
    private func judgesSection(_ results: [CompetitionResult]) -> some View {
        let judges = JudgeStat.all(in: results)
        if !judges.isEmpty {
            let shown = showsAllJudges ? judges : Array(judges.prefix(8))
            VStack(alignment: .leading, spacing: 10) {
                HomeSectionHeader(title: String(localized: "POROTCOVIA") + scopeSuffix, systemImage: "person.3.fill", count: judges.count)
                VStack(spacing: 0) {
                    ForEach(shown) { judge in
                        judgeRow(judge)
                        if judge.id != shown.last?.id { HomeRowDivider() }
                    }
                    if judges.count > shown.count {
                        HomeRowDivider()
                        Button {
                            withAnimation(spring) { showsAllJudges = true }
                        } label: {
                            Text("Všetci porotcovia (\(judges.count))")
                                .font(.footnote.weight(.semibold))
                                .foregroundColor(Color.gold400)
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.pressable)
                    }
                }
                .homeCard(cornerRadius: 20)
                Text("Každý porotca, ktorý vás hodnotil, podľa toho, koľkokrát. Ťukni a uvidíš kde a ako, ako to KSIS zverejňuje.")
                    .font(.caption)
                    .foregroundColor(Color.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func judgeRow(_ judge: JudgeStat) -> some View {
        let isOpen = openJudge == judge.id
        return VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(spring) { openJudge = isOpen ? nil : judge.id }
            } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(judge.name)
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(.white)
                        if let city = judge.city, !city.isEmpty {
                            Text(city)
                                .font(.caption)
                                .foregroundColor(Color.textSecondary)
                        }
                    }
                    Spacer(minLength: 8)
                    Text("\(judge.competitions.count)×")
                        .font(.system(.subheadline, design: .rounded).weight(.heavy))
                        .monospacedDigit()
                        .foregroundColor(Color.gold300)
                        .accessibilityLabel("Hodnotil vás \(judge.competitions.count)×")
                    Image(systemName: "chevron.down")
                        .font(.caption.weight(.bold))
                        .foregroundColor(.white.opacity(0.4))
                        .rotationEffect(.degrees(isOpen ? 180 : 0))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable(scale: 0.98))
            .accessibilityHint(isOpen ? "Skryť súťaže" : "Ukázať súťaže")

            if isOpen {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(judge.competitions) { judged in
                        Button { selectedResult = judged.result } label: {
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                Text(judged.result.dateValue?.formatted(.dateTime.day().month(.defaultDigits).year(.twoDigits)) ?? "")
                                    .font(.caption.monospacedDigit())
                                    .foregroundColor(Color.textSecondary)
                                    .frame(width: 62, alignment: .leading)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(judged.result.displayName)
                                        .font(.caption)
                                        .foregroundColor(.white.opacity(0.85))
                                        .lineLimit(1)
                                    if let town = ResultPlacesMap.town(of: judged.result) {
                                        Text(town)
                                            .font(.caption2)
                                            .foregroundColor(Color.textSecondary)
                                    }
                                }
                                Spacer(minLength: 6)
                                VStack(alignment: .trailing, spacing: 1) {
                                    if judged.marks > 0 {
                                        Text("\(judged.crosses) z \(judged.marks) ✕")
                                    }
                                    if let final = judged.finalAverage {
                                        Text("finále Ø \(final.formatted(.number.precision(.fractionLength(0...1))))")
                                    }
                                }
                                .font(.caption.weight(.bold).monospacedDigit())
                                .foregroundColor(Color.gold300)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.pressable(scale: 0.98))
                    }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 12)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    // MARK: Places
    /// Where the couple danced, from KSIS's "Miesto:", which comes with the results and crosses pages. A tap on a town
    /// picks its competitions in the list below.
    @ViewBuilder
    private func placesSection(_ results: [CompetitionResult]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HomeSectionHeader(title: String(localized: "KDE STE TANCOVALI") + scopeSuffix, systemImage: "map")
            ResultPlacesMap(results: results, town: $pickedTown)
        }
        .animation(spring, value: pickedTown)
        .sensoryFeedback(.selection, trigger: pickedTown)
    }

    // MARK: Competitions
    private func competitionsSection(_ all: [CompetitionResult]) -> some View {
        let results = pickedTown.map { town in all.filter { ResultPlacesMap.town(of: $0) == town } } ?? all
        return VStack(alignment: .leading, spacing: 10) {
            HomeSectionHeader(title: (pickedTown.map { String(localized: "SÚŤAŽE · \($0.uppercased())") } ?? String(localized: "SÚŤAŽE")) + scopeSuffix,
                              systemImage: "list.bullet", count: results.count)
            VStack(spacing: 0) {
                ForEach(results) { result in
                    Button { selectedResult = result } label: {
                        CompetitionResultRow(result: result, isMissingMarks: manager.isMissingMarks(result))
                    }
                    .buttonStyle(.pressable(scale: 0.98))
                    if result.id != results.last?.id { HomeRowDivider() }
                }
            }
            .homeCard(cornerRadius: 20)
        }
    }

    private func footnote(_ results: [CompetitionResult]) -> some View {
        let missing = results.filter(manager.isMissingMarks).count
        var text = String(localized: "Počítané len z toho, čo KSIS zverejňuje. Skrytí porotcovia sa nerátajú.")
        if missing > 0 {
            text += " " + String(localized: "Krížiky chýbajú pri \(missing) súťažiach, dočítaš ich cez Aktualizovať z KSIS.")
        }
        return Text(text)
            .font(.caption)
            .foregroundColor(.white.opacity(0.45))
            .fixedSize(horizontal: false, vertical: true)
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundColor(.white.opacity(0.7))
            .fixedSize(horizontal: false, vertical: true)
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .homeCard(cornerRadius: 20)
    }
}

// MARK: - Line that draws itself
/// Uncovers what it masks from the left, with a soft edge so a point fades in as the edge passes it: 0 shows
/// nothing, 1 shows everything. Animating `progress` draws a chart's line from its first point to its last.
struct WipeMask: View, Animatable {
    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        GeometryReader { proxy in
            let width = max(proxy.size.width, 1)
            let feather = min(36, width * 0.15)
            // The soft edge runs from `edge - feather` to `edge`; at 1 the whole edge is past the right end.
            let edge = progress * (width + feather)
            LinearGradient(
                stops: [
                    .init(color: .black, location: 0),
                    .init(color: .black, location: max(0, (edge - feather) / width)),
                    .init(color: .clear, location: min(1, edge / width)),
                ],
                startPoint: .leading, endPoint: .trailing
            )
        }
    }
}

// MARK: - Number that counts up
/// A number that runs through every value on its way instead of jumping: animate `value` and the digits count.
struct CountingText: View, Animatable {
    var value: Double
    /// The text for one whole number, so a unit and its Slovak plural come along ("2 body", "5 bodov").
    let text: (Int) -> String

    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        Text(verbatim: text(Int(value.rounded())))
            .monospacedDigit()
            .lineLimit(1)
            .fixedSize()
    }
}

// MARK: - Who judged the couple
/// Every judge who gave the couple a mark, in any round, as KSIS publishes it: how often and where, never who was
/// kind. The shadow jury and judges KSIS keeps hidden have no marks, so they are not here.
struct JudgeStat: Identifiable {
    struct Judged: Identifiable {
        let result: CompetitionResult
        /// Crosses and marks from the rounds before the final.
        let crosses: Int
        let marks: Int
        /// The judge's places for the couple in the final, one per dance; empty when the couple was not in it.
        let finalPlaces: [Int]
        var id: UUID { result.id }

        var finalAverage: Double? {
            finalPlaces.isEmpty ? nil : Double(finalPlaces.reduce(0, +)) / Double(finalPlaces.count)
        }
    }

    let name: String
    let city: String?
    var competitions: [Judged]

    var id: String { name }

    /// Most competitions first, then by name.
    static func all(in results: [CompetitionResult]) -> [JudgeStat] {
        var byName: [String: JudgeStat] = [:]
        for result in results {
            let published = (result.judges ?? []).filter { !$0.hidden && !$0.isShadow }
            let names = Dictionary(published.compactMap { judge in judge.name.map { (judge.letter, $0) } },
                                   uniquingKeysWith: { first, _ in first })
            var tallies: [String: (crosses: Int, marks: Int, places: [Int])] = [:]
            for round in result.rounds ?? [] where !round.isScores {
                for dance in round.dances {
                    for mark in dance.marks {
                        guard let name = mark.name ?? mark.letter.flatMap({ names[$0] }) else { continue }
                        let value = mark.mark.trimmingCharacters(in: .whitespaces).uppercased()
                        var tally = tallies[name, default: (0, 0, [])]
                        if round.isFinal {
                            guard let place = Int(value) else { continue }
                            tally.places.append(place)
                        } else {
                            guard value == "X" || value == "." else { continue }
                            tally.marks += 1
                            if value == "X" { tally.crosses += 1 }
                        }
                        tallies[name] = tally
                    }
                }
            }
            for (name, tally) in tallies {
                let city = published.first { $0.name == name }?.city
                byName[name, default: JudgeStat(name: name, city: city, competitions: [])].competitions
                    .append(Judged(result: result, crosses: tally.crosses, marks: tally.marks, finalPlaces: tally.places))
            }
        }
        return byName.values.sorted { first, second in
            first.competitions.count != second.competitions.count
                ? first.competitions.count > second.competitions.count
                : first.name.localizedCompare(second.name) == .orderedAscending
        }
    }
}

// MARK: - Slovenský pohár table
/// The leaders and the couple's own row, as KSIS ranks them.
struct SlovakCupTable: View {
    let standings: SlovakCupStandings
    let own: Int

    private static let leaders = 10

    var body: some View {
        let top = Array(standings.entries.prefix(Self.leaders))
        let ownEntry = standings.entries.first { $0.parId == own }
        VStack(spacing: 0) {
            ForEach(top) { row($0) }
            if let ownEntry, !top.contains(where: { $0.parId == own }) {
                Text("…")
                    .font(.caption.weight(.bold))
                    .foregroundColor(Color.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: 20)
                row(ownEntry)
            }
        }
        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func row(_ entry: SlovakCupStandings.Entry) -> some View {
        let isOwn = entry.parId == own
        return HStack(spacing: 10) {
            Text(entry.place?.display ?? "–")
                .font(.caption.weight(.bold).monospacedDigit())
                .foregroundColor(isOwn ? Color.obsidian900 : Color.textSecondary)
                .frame(width: 44, alignment: .leading)
            Text("\(entry.partner) & \(entry.partnerka)")
                .font(.caption.weight(isOwn ? .bold : .regular))
                .foregroundColor(isOwn ? Color.obsidian900 : .white.opacity(0.85))
                .lineLimit(1)
            Spacer(minLength: 6)
            Text("\(entry.total)")
                .font(.caption.weight(.heavy).monospacedDigit())
                .foregroundColor(isOwn ? Color.obsidian900 : Color.gold300)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background {
            if isOwn { RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.gold400) }
        }
        .accessibilityElement(children: .combine)
    }
}
