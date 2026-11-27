import SwiftUI

/// The iPhone has no network. Like a message that waits: what is written stays on this iPhone and goes up by itself when
/// the connection is back, so the dancer is asked for nothing. A tap says what works meanwhile and what waits.
struct OfflinePill: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showsWhatWorks = false

    private var isOffline: Bool { !NetworkMonitor.shared.isOnline }

    var body: some View {
        ZStack {
            if isOffline {
                Button { showsWhatWorks = true } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "icloud.slash")
                            .font(.caption.weight(.bold))
                            .foregroundColor(Color.gold400)
                        Text("Bez internetu · čo funguje?")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(.white.opacity(0.9))
                            .lineLimit(1)
                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.bold))
                            .foregroundColor(.white.opacity(0.55))
                    }
                    .padding(.horizontal, 14)
                    .frame(minHeight: 32)
                    .background(Color.white.opacity(0.1), in: Capsule())
                    .overlay(Capsule().stroke(Color.gold400.opacity(0.4), lineWidth: 1))
                    .contentShape(Capsule())
                }
                .buttonStyle(.pressable)
                .padding(.top, 6)
                .transition(.move(edge: .top).combined(with: .opacity))
                .accessibilityLabel("Bez internetu. Zobraziť, čo funguje.")
            }
        }
        .frame(maxWidth: .infinity)
        .animation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.85), value: isOffline)
        .sensoryFeedback(.warning, trigger: isOffline) { _, offline in offline }
        .sheet(isPresented: $showsWhatWorks) { OfflineHelpSheet() }
    }
}

/// What works without a signal and what needs one. Keep it true: change it together with the feature.
private struct OfflineHelpSheet: View {
    @Environment(\.dismiss) private var dismiss

    private static let works = [
        "Poznámky, hlasovky, videá a Denník",
        "Zostavy, plátno a figúry",
        "Kalendár, reflexie a Top 3",
        "Metronóm, zrkadlo, kamera a porovnanie videí",
        "Uložené výsledky, páry a zoznam priateľov"
    ]
    private static let waits = [
        "Odoslanie zmien do cloudu a partnerovi (odíde samo po pripojení)",
        "Načítanie a stránky KSIS",
        "Pridávanie a rušenie prepojení",
        "Nákup alebo obnovenie predplatného"
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                EllegancePageBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        section("FUNGUJE AJ TERAZ", icon: "checkmark.circle.fill", tint: Color.syncEmerald, items: Self.works)
                        section("POČKÁ NA INTERNET", icon: "clock.fill", tint: Color.gold400, items: Self.waits)
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Bez internetu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Hotovo") { dismiss() } }
            }
        }
        .presentationDetents([.medium, .large])
        .preferredColorScheme(.dark)
    }

    private func section(_ title: String, icon: String, tint: Color, items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HomeSectionHeader(title: title, systemImage: icon)
            VStack(alignment: .leading, spacing: 12) {
                ForEach(items, id: \.self) { item in
                    Label {
                        Text(item)
                            .font(.subheadline)
                            .foregroundColor(.white)
                            .fixedSize(horizontal: false, vertical: true)
                    } icon: {
                        Image(systemName: icon).foregroundColor(tint)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .homeCard(cornerRadius: 18)
        }
    }
}
