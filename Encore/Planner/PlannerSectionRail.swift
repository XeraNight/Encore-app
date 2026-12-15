import SwiftUI

// MARK: - Parts of the Kalendár
/// The parts of the Kalendár page that the rail on its right edge jumps between, top to bottom. A part that is not on
/// the page (nothing planned this week, no past competitions) does not report itself and gets no dot.
enum PlannerStop: Int, CaseIterable, Identifiable {
    case calendar, day, competitions, week, past

    var id: Int { rawValue }

    /// The part with the chosen day says Dnes only while that day is today.
    func title(dayIsToday: Bool) -> String {
        switch self {
        case .calendar: return String(localized: "Kalendár")
        case .day: return dayIsToday ? String(localized: "Dnes") : String(localized: "Deň")
        case .competitions: return String(localized: "Súťaže")
        case .week: return String(localized: "Tento týždeň")
        case .past: return String(localized: "Minulé")
        }
    }

    /// The scroll area's own coordinate space, which every part measures itself in.
    static let space = "plannerRail"

    /// A part counts as reached once its top is this close to the top of the scroll area (points). Small on purpose:
    /// after a jump the part sits at the very top, and the next one must not already count.
    static let reach: CGFloat = 60

    /// The part the rail shows for where the page is now: the last one whose top has reached the top of the scroll
    /// area, or the last one there is once the end of the page is on screen (the last parts are too short to ever
    /// reach the top).
    static func current(tops: [PlannerStop: CGFloat], atEnd: Bool) -> PlannerStop? {
        let present = allCases.filter { tops[$0] != nil }
        guard let first = present.first else { return nil }
        if atEnd { return present.last }
        return present.last { (tops[$0] ?? .infinity) <= reach } ?? first
    }
}

// MARK: - The part the rail jumped to
/// The part the rail jumped to, held while the page settles there and until the page is moved by hand. The page alone
/// cannot say which part was meant: a short last part cannot reach the top, and a jump to the part before it ends in
/// the very same place.
struct PlannerRailChoice: Equatable {
    let stop: PlannerStop
    private var settlesBy: Date
    private var rest: CGFloat = 0

    /// How long the jump may take to arrive.
    static let settle: TimeInterval = 0.9
    /// How far the part may move from where it came to rest before the page counts as moved by hand (points).
    static let moved: CGFloat = 24

    init(stop: PlannerStop, now: Date = Date()) {
        self.stop = stop
        settlesBy = now.addingTimeInterval(Self.settle)
    }

    /// Whether the choice still stands, given where the chosen part's top is now (nil: it is no longer on the page).
    mutating func holds(top: CGFloat?, now: Date = Date()) -> Bool {
        guard let top else { return false }
        if now < settlesBy {
            rest = top
            return true
        }
        return abs(top - rest) <= Self.moved
    }
}

// MARK: - What the page tells the rail
/// Positions of the parts, all in the scroll area's own space.
struct PlannerRailMarks: Equatable {
    var tops: [PlannerStop: CGFloat] = [:]
    /// The bottom edge of the page, below the last card and the room for the dock.
    var end: CGFloat?
    /// The visible height of the scroll area.
    var area: CGFloat?
}

struct PlannerRailKey: PreferenceKey {
    static var defaultValue: PlannerRailMarks { PlannerRailMarks() }

    static func reduce(value: inout PlannerRailMarks, nextValue: () -> PlannerRailMarks) {
        let next = nextValue()
        value.tops.merge(next.tops) { _, new in new }
        value.end = next.end ?? value.end
        value.area = next.area ?? value.area
    }
}

/// Reports where a view is in the scroll area.
private struct RailMeasure: View {
    let marks: (CGRect) -> PlannerRailMarks

    var body: some View {
        GeometryReader { geo in
            Color.clear.preference(key: PlannerRailKey.self, value: marks(geo.frame(in: .named(PlannerStop.space))))
        }
    }
}

extension View {
    /// Marks the top of a part of the page: the rail jumps here and follows it. Put it inside the part's own
    /// condition, so a part that is not shown does not report itself.
    func railStop(_ stop: PlannerStop) -> some View {
        id(stop).background(RailMeasure { PlannerRailMarks(tops: [stop: $0.minY]) })
    }

    /// Marks the bottom edge of the page.
    func railEnd() -> some View {
        background(RailMeasure { PlannerRailMarks(end: $0.maxY) })
    }

    /// The rail on the right edge: drag along it to jump between the parts marked with `railStop` inside this scroll view.
    func plannerSectionRail(dayIsToday: Bool) -> some View {
        modifier(PlannerSectionRailModifier(dayIsToday: dayIsToday))
    }
}

// MARK: - Following the page
private struct PlannerSectionRailModifier: ViewModifier {
    let dayIsToday: Bool

    @State private var stops: [PlannerStop] = []
    @State private var current: PlannerStop?
    @State private var choice: PlannerRailChoice?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.horizontalSizeClass) private var sizeClass

    func body(content: Content) -> some View {
        ScrollViewReader { proxy in
            content
                .coordinateSpace(name: PlannerStop.space)
                .background(GeometryReader { area in
                    Color.clear.preference(key: PlannerRailKey.self, value: PlannerRailMarks(area: area.size.height))
                })
                .onPreferenceChange(PlannerRailKey.self) { follow($0) }
                .overlay(alignment: .trailing) {
                    // With fewer than three parts there is nothing to jump between. On a wide screen the parts stand in two
                    // columns side by side, not one under another, so there is no line to run along.
                    if sizeClass != .regular, stops.count >= 3, let current {
                        PlannerSectionRail(stops: stops, current: current, dayIsToday: dayIsToday) { jump(to: $0, proxy) }
                    }
                }
        }
    }

    /// Only a change of the parts or of the current one touches the state, not every point of scrolling.
    private func follow(_ marks: PlannerRailMarks) {
        let present = PlannerStop.allCases.filter { marks.tops[$0] != nil }
        if present != stops { stops = present }

        var shown: PlannerStop?
        if var held = choice {
            if held.holds(top: marks.tops[held.stop]) {
                shown = held.stop
                if held != choice { choice = held }
            } else {
                choice = nil
            }
        }
        let atEnd = marks.end.map { $0 <= (marks.area ?? 0) + 1 } ?? false
        let now = shown ?? PlannerStop.current(tops: marks.tops, atEnd: atEnd)
        if now != current { current = now }
    }

    private func jump(to stop: PlannerStop, _ proxy: ScrollViewProxy) {
        choice = PlannerRailChoice(stop: stop)
        current = stop
        withAnimation(reduceMotion ? nil : .spring(response: 0.38, dampingFraction: 0.9)) {
            proxy.scrollTo(stop, anchor: .top)
        }
    }
}

// MARK: - The rail
/// A slim glass track with a dot for every part of the page. Touch it and drag: the page jumps to the part under the
/// finger, a gold label names it and each new part ticks. VoiceOver adjusts it like a slider.
struct PlannerSectionRail: View {
    let stops: [PlannerStop]
    let current: PlannerStop
    let dayIsToday: Bool
    let onSelect: (PlannerStop) -> Void

    /// The part under the finger, kept a moment after it lets go so the label can be read.
    @State private var touched: PlannerStop?
    @State private var hiding: Task<Void, Never>?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let rowHeight: CGFloat = 40
    /// The glass track is narrow enough to stay clear of the cards (they end 20 points from the edge); the finger gets
    /// a little room to its left.
    private let trackWidth: CGFloat = 18
    private let touchRoom: CGFloat = 8

    private var shown: PlannerStop { touched ?? current }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(stops) { stop in
                dot(stop).frame(width: trackWidth, height: rowHeight)
            }
        }
        .background(Capsule().fill(Color.white.opacity(touched == nil ? 0.06 : 0.14)))
        .overlay(Capsule().stroke(Color.gold400.opacity(touched == nil ? 0.2 : 0.5), lineWidth: 0.5))
        .padding(.leading, touchRoom)
        .contentShape(Rectangle())
        .gesture(drag)
        .overlay(alignment: .topTrailing) { label }
        .padding(.trailing, 2)
        .animation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.75), value: shown)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: touched)
        .sensoryFeedback(.selection, trigger: touched) { _, new in new != nil }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Časti kalendára")
        .accessibilityValue(shown.title(dayIsToday: dayIsToday))
        .accessibilityAdjustableAction { direction in
            guard let index = stops.firstIndex(of: current) else { return }
            let next = index + (direction == .increment ? 1 : -1)
            guard stops.indices.contains(next) else { return }
            select(stops[next])
            hideLabelSoon()
        }
    }

    private func dot(_ stop: PlannerStop) -> some View {
        let isShown = stop == shown
        return Circle()
            .fill(isShown ? Color.gold400 : Color.white.opacity(0.4))
            .frame(width: isShown ? 9 : 5, height: isShown ? 9 : 5)
    }

    /// Next to the dot under the finger.
    @ViewBuilder
    private var label: some View {
        if let touched, let index = stops.firstIndex(of: touched) {
            Text(touched.title(dayIsToday: dayIsToday))
                .font(.system(.caption, design: .rounded).weight(.black))
                .tracking(1.2)
                .foregroundColor(Color.gold400)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.obsidian900.opacity(0.92), in: Capsule())
                .overlay(Capsule().stroke(Color.gold400.opacity(0.6), lineWidth: 0.75))
                .fixedSize()
                .frame(height: rowHeight)
                .offset(x: -(trackWidth + 10), y: CGFloat(index) * rowHeight)
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.9, anchor: .trailing)))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                hiding?.cancel()
                let index = min(max(Int(value.location.y / rowHeight), 0), stops.count - 1)
                if stops[index] != touched { select(stops[index]) }
            }
            .onEnded { _ in hideLabelSoon() }
    }

    private func select(_ stop: PlannerStop) {
        touched = stop
        onSelect(stop)
    }

    private func hideLabelSoon() {
        hiding?.cancel()
        hiding = Task {
            try? await Task.sleep(for: .milliseconds(700))
            guard !Task.isCancelled else { return }
            touched = nil
        }
    }
}
