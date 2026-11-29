import SwiftUI
import AVKit

// MARK: - Round glass button
/// Floating icon action on the canvas (BRAND_GUIDELINES §1A: secondary icon action, 36–44 pt glass circle).
public struct LiquidGlassCircleButton: View {
    public let icon: String
    public let label: String
    public var isActive: Bool = false
    public var activeColor: Color = LuxuryTheme.gold400
    public var size: CGFloat = 44
    public let action: () -> Void

    @State private var tapCount = 0

    public init(
        icon: String,
        label: String,
        isActive: Bool = false,
        activeColor: Color = LuxuryTheme.gold400,
        size: CGFloat = 44,
        action: @escaping () -> Void
    ) {
        self.icon = icon
        self.label = label
        self.isActive = isActive
        self.activeColor = activeColor
        self.size = size
        self.action = action
    }

    public var body: some View {
        Button {
            tapCount += 1
            action()
        } label: {
            GlassCircleLabel(icon: icon, size: size, isActive: isActive, activeColor: activeColor)
        }
        .buttonStyle(.pressable(scale: 0.9))
        .sensoryFeedback(.impact(weight: .medium), trigger: tapCount)
        .accessibilityLabel(label)
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }
}

/// The glass circle itself, also used as the label of a `Menu`.
/// The glass is only a picture (not `.interactive()`): touches belong to the button or menu around it,
/// so the glass can never swallow a tap. Press feedback comes from `.pressable`.
public struct GlassCircleLabel: View {
    public let icon: String
    public var size: CGFloat = 44
    public var isActive: Bool = false
    public var activeColor: Color = LuxuryTheme.gold400

    public init(icon: String, size: CGFloat = 44, isActive: Bool = false, activeColor: Color = LuxuryTheme.gold400) {
        self.icon = icon
        self.size = size
        self.isActive = isActive
        self.activeColor = activeColor
    }

    public var body: some View {
        Image(systemName: icon)
            .font(.system(size: size * 0.38, weight: .bold))
            .foregroundStyle(isActive ? activeColor : .white)
            .contentTransition(.symbolEffect(.replace))
            .frame(width: size, height: size)
            .glassEffect(isActive ? .regular.tint(activeColor.opacity(0.28)) : .regular, in: .circle)
            .contentShape(Circle())
            .animation(.spring(response: 0.3, dampingFraction: 0.75), value: isActive)
    }
}

// MARK: - AirPlay button
/// Sends videos and sound to a TV or speaker over AirPlay; the picker turns gold while a route is active.
/// The whole canvas goes to the TV through Screen Mirroring in Control Center.
public struct AirPlayPickerButton: View {
    public var size: CGFloat = 44

    public init(size: CGFloat = 44) {
        self.size = size
    }

    public var body: some View {
        AirPlayRoutePickerRepresentable(tintColor: .white, activeTintColor: UIColor(LuxuryTheme.gold400))
            .frame(width: size - 14, height: size - 14)
            .frame(width: size, height: size)
            .glassEffect(.regular, in: .circle)
            .accessibilityLabel("AirPlay na televízor")
    }
}

/// Whether a TV or speaker is in reach for AirPlay, so the button shows only when it can do something.
/// Detection costs battery, so it runs only while the canvas is open.
@MainActor
@Observable
final class AirPlayRoutes {
    private(set) var areAvailable = false
    @ObservationIgnored private let detector = AVRouteDetector()
    @ObservationIgnored private var observer: (any NSObjectProtocol)?

    func start() {
        detector.isRouteDetectionEnabled = true
        observer = NotificationCenter.default.addObserver(
            forName: .AVRouteDetectorMultipleRoutesDetectedDidChange, object: detector, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.update() }
        }
        update()
    }

    func stop() {
        detector.isRouteDetectionEnabled = false
        if let observer { NotificationCenter.default.removeObserver(observer) }
        observer = nil
    }

    private func update() {
        areAvailable = detector.multipleRoutesDetected
    }
}

// MARK: - Live status
/// Small pill under the title: live with the partner / offline / refreshing. The canvas shows it only then,
/// never while you work alone and all is well. Tapping it reconnects (offline) or refreshes the routine from
/// the server (live), so a separate refresh button is not needed.
public struct RealtimeStatusPill: View {
    public var isConnected: Bool
    public var isSyncing: Bool = false
    /// Who else has the routine open right now.
    public var partnerName: String? = nil
    public var onTap: () -> Void

    public init(isConnected: Bool, isSyncing: Bool = false, partnerName: String? = nil, onTap: @escaping () -> Void) {
        self.isConnected = isConnected
        self.isSyncing = isSyncing
        self.partnerName = partnerName
        self.onTap = onTap
    }

    public var body: some View {
        Button(action: onTap) {
            HStack(spacing: 6) {
                if isSyncing {
                    ProgressView()
                        .controlSize(.mini)
                        .tint(statusColor)
                } else {
                    Image(systemName: "circle.fill")
                        .font(.system(size: 7))
                        .foregroundStyle(statusColor)
                        .symbolEffect(.pulse, options: .repeating, isActive: isConnected)
                }
                Text(statusText)
                    .font(.system(.caption2, design: .rounded).weight(.bold))
                    .foregroundStyle(.white.opacity(0.92))
                    .contentTransition(.opacity)
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 28)
            .glassEffect(.regular, in: .capsule)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: statusText)
        .sensoryFeedback(.selection, trigger: isConnected)
        .accessibilityLabel(statusText)
        .accessibilityHint(isConnected ? "Načíta najnovšiu verziu zostavy" : "Skúsi sa znova pripojiť")
    }

    private var statusColor: Color {
        if isSyncing { return LuxuryTheme.gold400 }
        return isConnected ? Color.syncEmerald : Color.orange
    }

    private var statusText: String {
        if isSyncing { return String(localized: "Obnovujem…") }
        guard isConnected else { return String(localized: "Offline · ťukni") }
        return partnerName.map { String(localized: "Naživo · \($0)") } ?? String(localized: "Naživo")
    }
}
