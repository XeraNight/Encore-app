import SwiftUI
import SwiftData
import UserNotifications

/// Under the calendar's day, what matters now: reminders that are off, and the open Top 3. Today's trainings are in the
/// calendar's day; the next competition, with its Súťažný deň, is in the Súťaže list.
struct PlannerTodayView: View {
    /// Something is planned, so reminders matter.
    let hasPlan: Bool

    @ObservedObject private var notifications = NotificationManager.shared

    /// Reminders need the system permission; a dancer who switched them off inside Encore is left alone.
    private var remindersBlocked: Bool { !notifications.isAuthorized && hasPlan }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            if remindersBlocked { remindersCard }
            LessonPrioritiesSection()
        }
    }

    // MARK: Reminders off
    private var remindersCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "bell.slash.fill")
                .font(.headline)
                .foregroundColor(Color.gold400)
            VStack(alignment: .leading, spacing: 8) {
                Text("Pripomienky sú vypnuté")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.white)
                Text("Nepríde ti pripomienka pred tréningom, výzva na reflexiu ani pripomienka súťaže.")
                    .font(.footnote)
                    .foregroundColor(Color.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Zapnúť pripomienky", action: enableReminders)
                    .font(.footnote.weight(.bold))
                    .foregroundColor(Color.gold400)
                    .frame(minHeight: 44)
                    .buttonStyle(.pressable)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .plannerCard()
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    /// First time: the system question. Refused before: only Settings can change it.
    private func enableReminders() {
        Task {
            let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
            if status == .notDetermined {
                _ = await notifications.requestAuthorization()
            } else if let url = URL(string: UIApplication.openSettingsURLString) {
                await UIApplication.shared.open(url)
            }
        }
    }
}

// MARK: - This week
/// This week: trainings behind you against the plan, how many of them have a reflection, and the dance
/// worked on most (from the reflections). A training counts once it has ended and was not cancelled; the bar
/// shows the hours.
struct PlannerWeekSummary: View {
    let cadences: [TrainingCadence]
    let sessions: [PlannedSession]
    let logs: [TrainingLogEntry]

    @ObservedObject private var subscriptionManager = SubscriptionManager.shared
    @State private var showTrends = false
    @State private var showPaywall = false

    private struct Totals: Equatable {
        var doneMinutes = 0
        var plannedMinutes = 0
        var done = 0
        var planned = 0
        var reflected = 0
        var topDance: String?
    }

    private var totals: Totals {
        let cal = PlannerCalendar.calendar
        let now = Date()
        let today = PlannerCalendar.startOfDay(now)
        let monday = cal.date(byAdding: .day, value: 1 - PlannerCalendar.isoWeekday(of: today), to: today) ?? today
        var totals = Totals()
        var entryIds = Set<UUID>()
        for offset in 0..<7 {
            guard let day = cal.date(byAdding: .day, value: offset, to: monday) else { continue }
            for occurrence in TrainingOccurrence.on(day, cadences: cadences, sessions: sessions, logs: logs) {
                let entry = occurrence.entry(in: logs)
                guard entry?.status != .skipped else { continue }
                let minutes = Int(occurrence.end.timeIntervalSince(occurrence.start) / 60)
                totals.plannedMinutes += minutes
                totals.planned += 1
                guard occurrence.end <= now else { continue }
                totals.doneMinutes += minutes
                totals.done += 1
                if let entry {
                    entryIds.insert(entry.id)
                    if !entry.reflectionNote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { totals.reflected += 1 }
                }
            }
        }
        let dances = logs.filter { entryIds.contains($0.id) }.compactMap(\.danceName)
        totals.topDance = Dictionary(grouping: dances, by: { $0 }).max { $0.value.count < $1.value.count }?.key
        return totals
    }

    var body: some View {
        let totals = totals
        if totals.plannedMinutes > 0 {
            VStack(alignment: .leading, spacing: 10) {
                HomeSectionHeader(title: String(localized: "TENTO TÝŽDEŇ"), systemImage: "chart.bar.fill")
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 10) {
                        tile("\(totals.done)", String(localized: "z \(totals.planned) tréningov"))
                        tile("\(totals.reflected)", String(localized: "s reflexiou"))
                        tile(totals.topDance.map(DanceNames.display) ?? "–", String(localized: "najviac riešené"))
                    }
                    progressBar(done: totals.doneMinutes, planned: totals.plannedMinutes)
                    trendsButton
                }
                .padding(14)
                .homeCard(cornerRadius: 20)
                .animation(.spring(response: 0.5, dampingFraction: 0.85), value: totals)
            }
            .railStop(.week)
            .sheet(isPresented: $showTrends) { TrainingTrendsView(cadences: cadences, sessions: sessions, logs: logs) }
            .sheet(isPresented: $showPaywall) { SubscriptionPaywallView(initialTier: .plus) }
        }
    }

    /// Weeks and months behind this week (Plus).
    private var trendsButton: some View {
        let hasPlus = subscriptionManager.currentTier >= .plus
        return Button {
            if hasPlus { showTrends = true } else { showPaywall = true }
        } label: {
            HStack(spacing: 6) {
                Text("Vývoj za mesiac a sezónu")
                if !hasPlus {
                    Text("PLUS")
                        .font(.system(.caption2, design: .rounded).weight(.black))
                        .foregroundColor(Color.obsidian900)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.gold400, in: Capsule())
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
            }
            .font(.footnote.weight(.bold))
            .foregroundColor(Color.gold400)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable(scale: 0.98))
    }

    private func tile(_ value: String, _ caption: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.system(.title3, design: .rounded).weight(.heavy))
                .foregroundColor(Color.gold300)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .contentTransition(.numericText())
            Text(caption)
                .font(.caption2.weight(.semibold))
                .foregroundColor(Color.textSecondary)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func progressBar(done: Int, planned: Int) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.08))
                Capsule()
                    .fill(LinearGradient(colors: [Color.gold400, Color.gold500], startPoint: .leading, endPoint: .trailing))
                    .frame(width: geo.size.width * min(1, CGFloat(done) / CGFloat(max(planned, 1))))
            }
        }
        .frame(height: 6)
        .accessibilityHidden(true)
    }

    /// "4,5 h", "45 min".
    private func hours(_ minutes: Int) -> String {
        if minutes > 0 && minutes < 60 { return "\(minutes) min" }
        let value = Double(minutes) / 60
        return "\(value.formatted(.number.precision(.fractionLength(0...1)))) h"
    }
}
