import SwiftUI

// MARK: - Chodíš na tréningy?
/// How many weeks in a row had a training, and the last four weeks as a small calendar: a row per week, Monday to
/// Sunday from left to right, a gold square where there was a training, a cross where it was cancelled. It counts
/// weeks, not days, so a day off never ends the row.
///
/// When it opens, the squares come up in time order (the gold ones pop, the others fade in), the number counts up
/// from zero and today's square pulses once. A tap on the flame makes it jump. Nothing loops, and with Reduce Motion
/// the card just shows its final state.
struct TrainingStreakCard: View {
    let trends: TrainingTrends

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false
    /// The number on screen; it counts up to `trends.weekStreak` when the card opens.
    @State private var shownStreak = 0
    @State private var flameBounces = 0
    @State private var flameTaps = 0

    /// The column of today in the newest row: the last day that is not still ahead.
    private var todayColumn: Int? { trends.weeks.last?.days.lastIndex { $0 != .ahead } }

    /// "PO" … "NE", Monday first, as in the month calendar.
    private var weekdays: [String] {
        let symbols = PlannerCalendar.calendar.shortStandaloneWeekdaySymbols
        return (1...7).map { symbols[$0 % 7].uppercased() }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HomeSectionHeader(title: String(localized: "CHODÍŠ NA TRÉNINGY?"), systemImage: "calendar.badge.checkmark")
            VStack(alignment: .leading, spacing: 16) {
                headline
                calendar
                HStack(spacing: 16) {
                    legend(String(localized: "tréning"), day: .trained)
                    legend(String(localized: "zrušený"), day: .cancelled)
                    Spacer(minLength: 8)
                    Text("Posledných \(TrainingTrends.weekCount) týždňov")
                        .font(.caption)
                        .foregroundColor(Color.textSecondary)
                }
            }
            .padding(16)
            .homeCard(cornerRadius: 20)
        }
        .onAppear(perform: play)
    }

    /// Plays the opening once; coming back to the card does not replay it.
    private func play() {
        guard !appeared else { return }
        appeared = true
        guard !reduceMotion else {
            shownStreak = trends.weekStreak
            return
        }
        if trends.weekStreak > 0 { flameBounces += 1 }
        withAnimation(.easeOut(duration: 0.9).delay(0.1)) { shownStreak = trends.weekStreak }
    }

    // MARK: Headline
    private var headline: some View {
        HStack(spacing: 12) {
            flame
            if trends.weekStreak > 0 {
                streakNumber
            } else {
                Text("Ďalším tréningom začneš novú sériu.")
                    .font(.headline)
                    .foregroundColor(.white)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var flame: some View {
        Image(systemName: "flame.fill")
            .font(.system(size: 36))
            .foregroundStyle(trends.weekStreak > 0 ? Color.gold400 : Color.white.opacity(0.25))
            .symbolEffect(.bounce, value: flameBounces)
            .contentShape(Rectangle())
            .onTapGesture {
                guard trends.weekStreak > 0 else { return }
                flameTaps += 1
                if !reduceMotion { flameBounces += 1 }
            }
            .sensoryFeedback(.impact(weight: .light), trigger: flameTaps)
            .accessibilityHidden(true)
    }

    /// The finished text sits underneath, unseen, so the card keeps its height while the number counts up.
    private var streakNumber: some View {
        ZStack(alignment: .topLeading) {
            streakText(trends.weekStreak).hidden()
            streakText(shownStreak)
                .contentTransition(.numericText(value: Double(shownStreak)))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(trends.weekStreak) týždňov po sebe"))
    }

    private func streakText(_ weeks: Int) -> some View {
        Text("\(weeks) týždňov po sebe")
            .font(.system(.title, design: .rounded).weight(.heavy))
            .foregroundColor(.white)
    }

    // MARK: Calendar
    @ViewBuilder
    private var calendar: some View {
        let weeks = trends.weeks
        let todayRow = weeks.count - 1
        let today = todayColumn
        Grid(horizontalSpacing: 6, verticalSpacing: 6) {
            GridRow {
                ForEach(weekdays, id: \.self) { name in
                    Text(name)
                        .font(.system(.caption2, design: .rounded).weight(.bold))
                        .foregroundColor(.white.opacity(0.4))
                }
            }
            ForEach(Array(weeks.enumerated()), id: \.element.id) { row, week in
                GridRow {
                    ForEach(0..<7, id: \.self) { weekday in
                        let order = row * 7 + weekday
                        let isToday = row == todayRow && weekday == today
                        animatedSquare(week.days[weekday], order: order, isToday: isToday)
                    }
                }
            }
        }
        // The number above says it; twenty-eight squares would only be noise to VoiceOver.
        .accessibilityHidden(true)
    }

    /// The squares come up in time order. A training pops with a bounce, the rest fade in softly, so the eye lands
    /// on the gold ones. Today's square pulses once when the wave is over.
    private func animatedSquare(_ day: TrainingTrends.Day, order: Int, isToday: Bool) -> some View {
        let gold = day == .trained
        let shown = appeared || reduceMotion
        let pop = Animation.spring(response: 0.4, dampingFraction: 0.5)
        let fade = Animation.easeOut(duration: 0.3)
        return square(day, radius: 9, glyph: 14)
            .aspectRatio(1, contentMode: .fit)
            .scaleEffect(shown ? 1 : (gold ? 0.2 : 0.85))
            .opacity(shown || gold ? 1 : 0)
            .animation((gold ? pop : fade).delay(Double(order) * 0.015), value: appeared)
            .keyframeAnimator(initialValue: 1.0, trigger: isToday && !reduceMotion && appeared) { content, scale in
                content.scaleEffect(scale)
            } keyframes: { _ in
                KeyframeTrack {
                    LinearKeyframe(1.0, duration: 1.0)
                    SpringKeyframe(1.22, duration: 0.2, spring: .bouncy)
                    SpringKeyframe(1.0, duration: 0.4, spring: .bouncy)
                }
            }
    }

    private func square(_ day: TrainingTrends.Day, radius: CGFloat, glyph: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(day == .trained ? Color.gold400 : Color.white.opacity(day == .ahead ? 0.03 : 0.09))
            .overlay {
                if day == .cancelled {
                    Image(systemName: "xmark")
                        .font(.system(size: glyph, weight: .heavy))
                        .foregroundColor(.white.opacity(0.75))
                }
            }
    }

    private func legend(_ title: String, day: TrainingTrends.Day) -> some View {
        HStack(spacing: 6) {
            square(day, radius: 4, glyph: 9).frame(width: 14, height: 14)
            Text(title)
                .font(.caption)
                .foregroundColor(Color.textSecondary)
        }
        .accessibilityHidden(true)
    }
}
