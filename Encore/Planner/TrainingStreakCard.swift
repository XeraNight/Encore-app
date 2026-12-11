import SwiftUI

// MARK: - Chodíš na tréningy?
/// How many weeks in a row had a training, over a calendar of the last weeks: a column per week, gold where there was
/// a training, a cross where it was cancelled. It counts weeks, not days, so a day off never ends the row.
struct TrainingStreakCard: View {
    let trends: TrainingTrends

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    /// "po" … "ne", Monday first.
    private var weekdays: [String] {
        let symbols = PlannerCalendar.calendar.shortStandaloneWeekdaySymbols
        return (1...7).map { symbols[$0 % 7] }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HomeSectionHeader(title: String(localized: "CHODÍŠ NA TRÉNINGY?"), systemImage: "calendar.badge.checkmark")
            VStack(alignment: .leading, spacing: 16) {
                headline
                grid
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
        .onAppear { appeared = true }
    }

    private var headline: some View {
        HStack(spacing: 12) {
            Image(systemName: "flame.fill")
                .font(.system(size: 36))
                .foregroundStyle(trends.weekStreak > 0 ? Color.gold400 : Color.white.opacity(0.25))
                .symbolEffect(.bounce, value: reduceMotion ? false : appeared)
                .accessibilityHidden(true)
            if trends.weekStreak > 0 {
                Text("\(trends.weekStreak) týždňov po sebe")
                    .font(.system(.title, design: .rounded).weight(.heavy))
                    .foregroundColor(.white)
            } else {
                Text("Ďalším tréningom začneš novú sériu.")
                    .font(.headline)
                    .foregroundColor(.white)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var grid: some View {
        Grid(horizontalSpacing: 4, verticalSpacing: 4) {
            ForEach(0..<7, id: \.self) { weekday in
                GridRow {
                    Text(weekdays[weekday])
                        .font(.caption2)
                        .foregroundColor(Color.textSecondary)
                        .gridColumnAlignment(.leading)
                    ForEach(Array(trends.weeks.enumerated()), id: \.element.id) { column, week in
                        square(week.days[weekday])
                            .aspectRatio(1, contentMode: .fit)
                            .scaleEffect(appeared || reduceMotion ? 1 : 0.3)
                            .animation(.spring(response: 0.35, dampingFraction: 0.65).delay(Double(column) * 0.03), value: appeared)
                    }
                }
            }
        }
        // The number above says it; eighty squares would only be noise to VoiceOver.
        .accessibilityHidden(true)
    }

    private func square(_ day: TrainingTrends.Day) -> some View {
        RoundedRectangle(cornerRadius: 4, style: .continuous)
            .fill(day == .trained ? Color.gold400 : Color.white.opacity(day == .ahead ? 0.03 : 0.09))
            .overlay {
                if day == .cancelled {
                    Image(systemName: "xmark")
                        .font(.system(size: 9, weight: .heavy))
                        .foregroundColor(.white.opacity(0.75))
                }
            }
    }

    private func legend(_ title: String, day: TrainingTrends.Day) -> some View {
        HStack(spacing: 6) {
            square(day).frame(width: 14, height: 14)
            Text(title)
                .font(.caption)
                .foregroundColor(Color.textSecondary)
        }
        .accessibilityHidden(true)
    }
}
