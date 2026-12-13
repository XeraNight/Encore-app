import SwiftUI

// MARK: - Month calendar (shared by Súťaže → Výsledky and Plán → Kalendár)
/// How one day looks in the grid.
struct CalendarDayMark: Equatable {
    enum Ring: Equatable {
        /// Gold outline: something that happened (a saved result).
        case solid
        /// Dashed gold outline: something planned (a competition ahead).
        case dashed
        /// Filled gold: a podium (1.–3. place).
        case filled
    }

    var ring: Ring? = nil
    /// Up to three dots under the number (discipline or kind of training).
    var dots: [Color] = []

    var isEmpty: Bool { ring == nil && dots.isEmpty }
}

/// The arithmetic of swiping between months, kept apart from the view so it can be tested.
enum MonthSwipe {
    /// A finger that moves clearly more sideways than up or down is a month swipe; anything else is the page scrolling.
    static func isSideways(_ translation: CGSize) -> Bool {
        abs(translation.width) > abs(translation.height) * 1.5
    }

    /// Seconds without movement after which a finger counts as resting: lifting it then is no flick.
    static let restingAfter: TimeInterval = 0.08

    /// How far the grids follow the finger: one to one, never beyond one page.
    static func follow(_ dx: CGFloat, pageWidth: CGFloat) -> CGFloat {
        min(max(dx, -pageWidth), pageWidth)
    }

    /// +1 for the next month (the finger went left), -1 for the previous one, 0 when the swipe falls short and the
    /// grids go back. `predicted` is where the finger was heading when it lifted, so a quick flick counts for more
    /// than a slow drag of the same length.
    static func step(predicted: CGFloat, pageWidth: CGFloat) -> Int {
        guard pageWidth > 0, abs(predicted) > pageWidth * 0.35 else { return 0 }
        return predicted < 0 ? 1 : -1
    }

    /// The start speed of the settling spring, in the unit `interpolatingSpring` counts in: how fast the finger was
    /// going, over how far the grids still have to travel. Never negative (a finger going the other way adds nothing),
    /// and capped so a hard flick does not throw the grids across the card.
    static func launchSpeed(fingerSpeed: CGFloat, distance: CGFloat) -> Double {
        guard abs(distance) > 1 else { return 0 }
        return Double(min(max(-fingerSpeed / distance, 0), 8))
    }
}

/// How far the grids are moved sideways: the finger while it is down, then what is left of a month change. It lives in
/// a class of its own so a frame of dragging redraws only each grid's offset (`PageSlide`), not its two hundred cells.
@MainActor @Observable
private final class MonthPager {
    var x: CGFloat = 0
    /// When the finger last moved. Nothing draws from it, so it is not observed.
    @ObservationIgnored var lastMove = Date.distantPast
    /// How far the finger had already gone when the swipe was recognised, so the grids start moving from where they are.
    @ObservationIgnored var start: CGFloat = 0
    /// When the last month swipe ended. The day under the finger must not count that lift as a tap.
    @ObservationIgnored var swipeEnded = Date.distantPast
}

/// Puts one grid in its place: a page to the side for every slot away from the middle one, moved along by the pager.
/// A grid fades a little the further it is from the middle.
private struct PageSlide: ViewModifier {
    let slot: Int
    let width: CGFloat
    let pager: MonthPager

    func body(content: Content) -> some View {
        let offset = CGFloat(slot) * width + pager.x
        content
            .opacity(width > 0 ? 1 - 0.4 * min(abs(offset) / width, 1) : (slot == 0 ? 1 : 0))
            .offset(x: offset)
    }
}

/// A month grid and the place it holds beside the middle one (0). Its identity is the month, so when the month in the
/// middle changes, every grid stays the same view and only its slot number changes.
private struct GridSlot: Identifiable {
    let slot: Int
    let month: Date
    var id: Date { month }
}

/// Month grid on a glass card (BRAND_GUIDELINES §1A): the grid follows the finger and the next or previous month
/// comes in beside it; a flick or a drag past a third of the card changes the month, the arrows do the same with a
/// slide. "Dnes" jumps back, the gold selection slides between days. When a month lands its marks come up row by row.
struct MonthCalendarCard: View {
    @Binding var month: Date
    @Binding var selectedDay: Date?
    let mark: (Date) -> CalendarDayMark
    var legend: [(mark: CalendarDayMark, title: String)] = []
    /// Plán lets every day be picked (to add something); Výsledky only days with a mark.
    var selectsEmptyDays = false
    /// Tapping the selected day again clears the selection (Výsledky shows the whole month then).
    var deselectsOnSecondTap = true
    var accessibilityLabel: (Date) -> String = { $0.formatted(.dateTime.day().month(.wide)) }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var selectionNamespace
    /// +1 when the month changed forward, -1 backward.
    @State private var direction = 1
    @State private var pager = MonthPager()
    /// True while a finger is down on the card; it goes false when the gesture ends or the system cancels it.
    @GestureState private var touching = false
    /// Whether the finger that is down moves sideways (a month swipe) or up and down (the page scrolling), decided once.
    @State private var sideways: Bool?
    @State private var pageWidth: CGFloat = 0
    /// After a jump of more than one month: the month that was in the middle, kept beside the new one while it slides out.
    @State private var leaving: Date?
    /// The months whose marks are up. A month that has just landed is not in it yet, so its marks come up row by row.
    @State private var lit: Set<Date> = []

    static let calendar = PlannerCalendar.calendar
    private static let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)
    /// Seconds between one cell's marks coming up and the next one's.
    private static let waveStep = 0.012

    var body: some View {
        VStack(spacing: 10) {
            header
            weekdayRow
            pages
            if !legend.isEmpty { legendRow }
        }
        .padding(14)
        .homeCard(cornerRadius: 20)
        .simultaneousGesture(swipe)
        .sensoryFeedback(.selection, trigger: selectedDay)
        .sensoryFeedback(.impact(weight: .light), trigger: month)
        .onAppear { lit.insert(month) }
        .onChange(of: touching) { _, isDown in
            guard !isDown, let wasSideways = sideways else { return }
            sideways = nil
            // A swipe the system cancelled never reaches `onEnded`: the grids must not stay where the finger left them.
            if wasSideways {
                pager.swipeEnded = .now
                release(velocity: 0, step: 0)
            }
        }
    }

    /// A finger that swiped the month is still lifting off a day: that is no tap on the day.
    private var swiping: Bool {
        sideways == true || Date.now.timeIntervalSince(pager.swipeEnded) < 0.3
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: 8) {
            Text(monthTitle)
                .font(.system(.title3, design: .rounded).weight(.heavy))
                .foregroundColor(.white)
                // One line for every month: a long name beside the Dnes button would otherwise wrap and push the grid down.
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .contentTransition(.numericText(countsDown: direction < 0))
                .accessibilityAddTraits(.isHeader)

            Spacer(minLength: 4)

            if !isCurrentMonth {
                Button("Dnes") {
                    go(to: Self.startOfMonth(Date()), selecting: selectsEmptyDays ? Self.calendar.startOfDay(for: Date()) : nil)
                }
                .font(.caption.weight(.bold))
                .foregroundColor(Color.obsidian900)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.gold400, in: Capsule())
                .frame(minHeight: 44)
                .buttonStyle(.pressable(scale: 0.92))
                .transition(.scale(scale: 0.6).combined(with: .opacity))
            }

            arrowButton("chevron.left", label: String(localized: "Predchádzajúci mesiac"), offset: -1)
            arrowButton("chevron.right", label: String(localized: "Ďalší mesiac"), offset: 1)
        }
    }

    private func arrowButton(_ systemImage: String, label: String, offset: Int) -> some View {
        Button {
            if let next = Self.calendar.date(byAdding: .month, value: offset, to: month) { go(to: next) }
        } label: {
            Image(systemName: systemImage)
                .font(.footnote.weight(.bold))
                .foregroundColor(Color.gold400)
                .frame(width: 32, height: 32)
                .background(Color.white.opacity(0.07), in: Circle())
                .overlay(Circle().stroke(Color.white.opacity(0.10), lineWidth: 1))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.pressable(scale: 0.88))
        .accessibilityLabel(label)
    }

    private var weekdayRow: some View {
        let symbols = Self.calendar.shortStandaloneWeekdaySymbols
        // Calendar symbols start on Sunday; the grid starts on Monday.
        let mondayFirst = Array(symbols[1...]) + [symbols[0]]
        return HStack(spacing: 0) {
            ForEach(Array(mondayFirst.enumerated()), id: \.offset) { _, symbol in
                Text(symbol.uppercased())
                    .font(.system(.caption2, design: .rounded).weight(.bold))
                    .foregroundColor(.white.opacity(0.4))
                    .frame(maxWidth: .infinity)
            }
        }
        .accessibilityHidden(true)
    }

    // MARK: Grid

    /// The month in the middle and the ones around it, side by side. Only the middle one gives the card its height; the
    /// others wait beside it, out of sight, and are cut off by the card's edge.
    private var pages: some View {
        ZStack(alignment: .topLeading) {
            ForEach(slots) { item in
                monthGrid(item.month, active: item.slot == 0)
                    .frame(height: item.slot == 0 ? nil : 0, alignment: .top)
                    .modifier(PageSlide(slot: item.slot, width: pageWidth, pager: pager))
                    .allowsHitTesting(item.slot == 0)
                    .accessibilityHidden(item.slot != 0)
            }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { pageWidth = $0 }
        // A few points beyond the grid, so the dots under the last row are not cut flat. The next month starts a whole
        // page away, so nothing of it shows in that margin.
        .clipShape(Rectangle().inset(by: -6))
    }

    /// Two months on each side. After a jump of more than one month the old middle one takes the place beside the new
    /// one that it slides out through, and only one more on each side is kept.
    private var slots: [GridSlot] {
        let places = leaving == nil ? Array(-2...2) : [-1, 0, 1]
        return places.map { place in
            if let leaving, place == -direction { return GridSlot(slot: place, month: leaving) }
            return GridSlot(slot: place, month: Self.month(month, offsetBy: place))
        }
    }

    private func monthGrid(_ month: Date, active: Bool) -> some View {
        // Marks are up for a month that has landed (and for the one that is leaving, until it is gone); with Reduce
        // Motion always. A month beside the middle one shows its numbers only.
        let marksUp = reduceMotion || lit.contains(month)
        return LazyVGrid(columns: Self.columns, spacing: 4) {
            ForEach(Array(Self.gridDays(of: month).enumerated()), id: \.offset) { index, day in
                if let day {
                    dayCell(day, index: index, in: month, active: active, marksUp: marksUp)
                } else {
                    Color.clear.frame(height: 44)
                }
            }
        }
    }

    private func dayCell(_ day: Date, index: Int, in month: Date, active: Bool, marksUp: Bool) -> some View {
        // The middle month builds its marks before they are up, so they are there to pop in.
        let dayMark = active || marksUp ? mark(day) : CalendarDayMark()
        let shownMark = marksUp ? dayMark : CalendarDayMark()
        let isSelected = active && selectedDay == day
        let isToday = Self.calendar.isDateInToday(day)
        let content = ZStack {
            if isSelected {
                Circle()
                    .fill(Color.gold400.opacity(0.18))
                    .overlay(Circle().stroke(Color.gold400, lineWidth: 1.5))
                    .frame(width: 40, height: 40)
                    .matchedGeometryEffect(id: month, in: selectionNamespace)
            }
            ring(dayMark.ring, isToday: isToday)
                .popsIn(marksUp || dayMark.ring == nil, order: index, step: Self.waveStep, bouncy: dayMark.ring == .filled)
            Text("\(Self.calendar.component(.day, from: day))")
                .font(.system(.subheadline, design: .rounded).weight(shownMark.isEmpty ? .medium : .heavy))
                .foregroundColor(numberColor(shownMark, isToday: isToday))
                .animation(reduceMotion || !marksUp ? nil : .easeOut(duration: 0.25).delay(Double(index) * Self.waveStep), value: marksUp)
        }
        .frame(maxWidth: .infinity, minHeight: 44)
        .overlay(alignment: .bottom) {
            HStack(spacing: 3) {
                ForEach(Array(dayMark.dots.prefix(3).enumerated()), id: \.offset) { _, color in
                    Circle().fill(color).frame(width: 5, height: 5)
                }
            }
            .popsIn(marksUp || dayMark.dots.isEmpty, order: index, step: Self.waveStep)
            .offset(y: 1)
        }
        .scaleEffect(isSelected ? 1.08 : 1)
        .contentShape(Rectangle())

        // Always the same kind of view, a button that is switched off where nothing can be picked: when a month moves
        // to the middle its cells only change state, so no old cells linger and fade out beside the new ones.
        let selectable = active && (selectsEmptyDays || !dayMark.isEmpty)
        return Button {
            guard !swiping else { return }
            withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(response: 0.35, dampingFraction: 0.75)) {
                selectedDay = isSelected && deselectsOnSecondTap ? nil : day
            }
        } label: {
            content
        }
        .buttonStyle(.pressable(scale: 0.88))
        .disabled(!selectable)
        .accessibilityHidden(!selectable)
        .accessibilityLabel(selectable ? accessibilityLabel(day) : "")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder
    private func ring(_ ring: CalendarDayMark.Ring?, isToday: Bool) -> some View {
        switch ring {
        case .filled:
            Circle().fill(Color.goldLinearGradient).frame(width: 32, height: 32)
        case .solid:
            Circle().stroke(Color.gold500.opacity(0.85), lineWidth: 1.2).frame(width: 32, height: 32)
        case .dashed:
            Circle()
                .stroke(Color.gold400.opacity(0.9), style: StrokeStyle(lineWidth: 1.2, dash: [3, 2.5]))
                .frame(width: 32, height: 32)
        case nil:
            if isToday {
                Circle().fill(Color.white.opacity(0.12)).frame(width: 32, height: 32)
            }
        }
    }

    private func numberColor(_ dayMark: CalendarDayMark, isToday: Bool) -> Color {
        if dayMark.ring == .filled { return Color.obsidian900 }
        if dayMark.ring != nil { return Color.gold300 }
        return .white.opacity(isToday || !dayMark.dots.isEmpty ? 1 : 0.55)
    }

    private var legendRow: some View {
        HStack(spacing: 12) {
            ForEach(Array(legend.enumerated()), id: \.offset) { _, item in
                HStack(spacing: 5) {
                    legendSymbol(item.mark)
                    Text(item.title)
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(Color.textSecondary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.top, 2)
    }

    @ViewBuilder
    private func legendSymbol(_ item: CalendarDayMark) -> some View {
        switch item.ring {
        case .filled: Circle().fill(Color.goldLinearGradient).frame(width: 9, height: 9)
        case .solid: Circle().stroke(Color.gold500, lineWidth: 1.2).frame(width: 9, height: 9)
        case .dashed: Circle().stroke(Color.gold400, style: StrokeStyle(lineWidth: 1.2, dash: [2, 1.5])).frame(width: 9, height: 9)
        case nil: Circle().fill(item.dots.first ?? .white).frame(width: 6, height: 6)
        }
    }

    // MARK: Month change

    private var swipe: some Gesture {
        // 24 points before the card takes the finger: the page's own scrolling starts sooner, so an up-and-down
        // move that begins on the calendar still scrolls the page.
        DragGesture(minimumDistance: 24)
            .updating($touching) { _, state, _ in state = true }
            .onChanged { value in
                if sideways == nil {
                    sideways = MonthSwipe.isSideways(value.translation)
                    if sideways == true {
                        leaving = nil
                        pager.start = value.translation.width - pager.x
                    }
                }
                pager.lastMove = value.time
                guard sideways == true, !reduceMotion, pageWidth > 0 else { return }
                pager.x = MonthSwipe.follow(value.translation.width - pager.start, pageWidth: pageWidth)
            }
            .onEnded { value in
                let wasSideways = sideways == true
                sideways = nil
                guard wasSideways else { return }
                pager.swipeEnded = .now
                // A finger that stood still before lifting is not a flick, whatever speed it had before it stopped.
                let resting = value.time.timeIntervalSince(pager.lastMove) > MonthSwipe.restingAfter
                let velocity = resting ? 0 : value.velocity.width
                let predicted = resting ? value.translation.width : value.predictedEndTranslation.width
                release(velocity: velocity, step: MonthSwipe.step(predicted: predicted, pageWidth: pageWidth))
            }
    }

    /// The finger lifted: change the month when the swipe went far or fast enough, otherwise the grids spring back.
    private func release(velocity: CGFloat, step: Int) {
        if step != 0, let target = Self.calendar.date(byAdding: .month, value: step, to: month) {
            go(to: target, velocity: velocity)
        } else if pager.x != 0 {
            withAnimation(Self.settleSpring(velocity: velocity, from: pager.x)) { pager.x = 0 }
        }
    }

    /// Moves to another month. Every grid is tied to its month, so the change only renumbers the slots: the offset is
    /// moved one page the other way in the same moment and nothing shifts on the screen. Then the offset springs to 0
    /// with the finger's speed and the grids slide into place. A second change in the middle of a slide simply
    /// redirects the spring. With Reduce Motion the months are swapped at once.
    private func go(to newMonth: Date, selecting day: Date? = nil, velocity: CGFloat = 0) {
        guard newMonth != month else {
            if let day { selectedDay = day }
            return
        }
        let step = newMonth > month ? 1 : -1
        let oldMonth = month
        let slides = !reduceMotion && pageWidth > 0
        // All in one block: the slots and the offset must change in the same update or the grids jump for a frame.
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(response: 0.42, dampingFraction: 0.86)) {
            direction = step
            leaving = slides && Self.calendar.date(byAdding: .month, value: step, to: oldMonth) != newMonth ? oldMonth : nil
            if slides { pager.x += CGFloat(step) * pageWidth }
            lit = [oldMonth]
            month = newMonth
            selectedDay = day
        }
        guard slides else { return }
        // The slide starts a moment later, once the grids have been renumbered, so each part has its own animation.
        Task { @MainActor in
            withAnimation(Self.settleSpring(velocity: velocity, from: pager.x), completionCriteria: .logicallyComplete) {
                pager.x = 0
            } completion: {
                if month == newMonth { leaving = nil }
            }
            try? await Task.sleep(for: .milliseconds(160))
            if month == newMonth { lit.insert(newMonth) }
        }
    }

    private static func settleSpring(velocity: CGFloat, from start: CGFloat) -> Animation {
        .interpolatingSpring(mass: 1, stiffness: 380, damping: 30, initialVelocity: MonthSwipe.launchSpeed(fingerSpeed: velocity, distance: start))
    }

    // MARK: Dates

    /// The month's days with leading and trailing blanks so the grid starts on Monday and ends on Sunday.
    private static func gridDays(of month: Date) -> [Date?] {
        let count = calendar.range(of: .day, in: .month, for: month)?.count ?? 0
        let leading = PlannerCalendar.isoWeekday(of: month) - 1
        var days: [Date?] = Array(repeating: nil, count: leading)
        for offset in 0..<count {
            days.append(calendar.date(byAdding: .day, value: offset, to: month))
        }
        days.append(contentsOf: Array(repeating: nil, count: (7 - days.count % 7) % 7))
        return days
    }

    private static func month(_ month: Date, offsetBy months: Int) -> Date {
        calendar.date(byAdding: .month, value: months, to: month) ?? month
    }

    private var monthTitle: String {
        let index = Self.calendar.component(.month, from: month) - 1
        let name = Self.calendar.standaloneMonthSymbols[index]
        return "\(name.prefix(1).uppercased())\(name.dropFirst()) \(Self.calendar.component(.year, from: month))"
    }

    private var isCurrentMonth: Bool {
        Self.calendar.isDate(month, equalTo: Date(), toGranularity: .month)
    }

    static func startOfMonth(_ date: Date) -> Date {
        calendar.date(from: calendar.dateComponents([.year, .month], from: date)) ?? calendar.startOfDay(for: date)
    }
}

// MARK: - Results on the calendar
extension CompetitionResult {
    /// Gold ring (filled for 1.–3. place) and a dot in the discipline colour.
    static func calendarMark(for results: [CompetitionResult]) -> CalendarDayMark {
        guard !results.isEmpty else { return CalendarDayMark() }
        let isPodium = results.contains { ($0.placement ?? Int.max) <= 3 }
        return CalendarDayMark(
            ring: isPodium ? .filled : .solid,
            dots: results.map { $0.discipline == "LAT" ? Color.latinPink : $0.discipline == "STT" ? Color.standardBlue : Color.gold400 }
        )
    }
}
