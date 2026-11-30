import SwiftUI

/// Shown once, the first time on Plus or Premium: what was unlocked, and "Ukáž mi" where it is.
struct UnlockedPlanSheet: View {
    let tier: SubscriptionTier
    let features: [SubscriptionPaywallView.Feature]
    let onShow: (SubscriptionPaywallView.Feature) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    /// Premium lists its own features; the Plus ones too when Plus was never announced.
    static func features(unlockedBy tier: SubscriptionTier, hadPlus: Bool) -> [SubscriptionPaywallView.Feature] {
        let plus = SubscriptionPaywallView.features(for: .plus)
        guard tier == .premium else { return plus }
        // Without "Všetko z Plus": the Plus features are listed themselves when they are new.
        let premium = SubscriptionPaywallView.features(for: .premium).filter { $0.icon != "checkmark.seal.fill" }
        return hadPlus ? premium : premium + plus
    }

    var body: some View {
        ZStack {
            EllegancePageBackground()
            ScrollView {
                VStack(spacing: 18) {
                    VStack(spacing: 4) {
                        Text("ENCORE \(tier.rawValue.uppercased())")
                            .font(.system(.caption, design: .rounded).weight(.black))
                            .tracking(1.4)
                            .foregroundStyle(Color.gold400)
                        Text("Odomklo sa ti")
                            .font(.system(.title, design: .rounded).weight(.heavy))
                            .foregroundStyle(.white)
                            .accessibilityAddTraits(.isHeader)
                    }
                    .padding(.top, 12)

                    VStack(spacing: 10) {
                        ForEach(Array(features.enumerated()), id: \.element.id) { index, feature in
                            row(feature)
                                .opacity(appeared ? 1 : 0)
                                .offset(y: appeared ? 0 : 18)
                                .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.8).delay(Double(index) * 0.05), value: appeared)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
            }
            .softTopEdge()
        }
        .safeAreaInset(edge: .bottom) {
            PrimarySheetButton(title: String(localized: "Pokračovať"), isLoading: false, isEnabled: true) { dismiss() }
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
        }
        .preferredColorScheme(.dark)
        .sensoryFeedback(.success, trigger: appeared)
        .onAppear { appeared = true }
    }

    private func row(_ feature: SubscriptionPaywallView.Feature) -> some View {
        HStack(spacing: 12) {
            Image(systemName: feature.icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.gold400)
                .frame(width: 34, height: 34)
                .background(Color.gold500.opacity(0.14), in: Circle())
                .accessibilityHidden(true)
            Text(feature.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            if feature.place != nil {
                Button("Ukáž mi") { onShow(feature) }
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(Color.gold400)
                    .frame(minHeight: 44)
                    .buttonStyle(.pressable)
                    .accessibilityLabel("Ukáž mi: \(feature.title)")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .frame(minHeight: 56)
        .homeCard()
    }
}
