import SwiftUI

extension View {
    /// Reports where this control is on screen, so the guide can point at it.
    func tourTarget(_ target: TourTarget) -> some View {
        modifier(TourTargetReporter(target: target))
    }
}

private struct TourTargetReporter: ViewModifier {
    @Environment(TourGuide.self) private var guide: TourGuide?
    let target: TourTarget
    @State private var frame: CGRect?
    @State private var isShown = false

    func body(content: Content) -> some View {
        content
            // A tab keeps the place where it was left, so the control being explained is brought into view.
            .background { ScrollIntoView(isExplained: guide?.step?.target == target) }
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: {
                frame = $0
                if isShown { guide?.frames[target] = $0 }
            }
            // Under a pushed screen or on another tab there is nothing to point at, until it is back.
            .onAppear {
                isShown = true
                if let frame { guide?.frames[target] = frame }
            }
            .onDisappear {
                isShown = false
                guide?.frames[target] = nil
            }
    }
}

/// Moves the scroll view around the control, whichever screen it is on, until the control is in the middle.
/// Nothing moves when the control is already in full view or is not in a scroll view at all.
private struct ScrollIntoView: UIViewRepresentable {
    let isExplained: Bool

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {
        guard isExplained else { return }
        let animated = !context.environment.accessibilityReduceMotion
        // After this layout pass: only then does the view know its place.
        Task { @MainActor in
            var above = view.superview
            while let current = above, !(current is UIScrollView) { above = current.superview }
            guard let scroll = above as? UIScrollView else { return }
            let control = view.convert(view.bounds, to: scroll)
            let insets = scroll.adjustedContentInset
            guard !scroll.bounds.inset(by: insets).contains(control) else { return }
            let top = -insets.top
            let bottom = max(scroll.contentSize.height + insets.bottom - scroll.bounds.height, top)
            let middle = control.midY - (scroll.bounds.height + insets.top - insets.bottom) / 2
            scroll.setContentOffset(CGPoint(x: scroll.contentOffset.x, y: min(max(middle, top), bottom)), animated: animated)
        }
    }
}

/// The screen dimmed, the control being explained cut out and ringed in gold, and a short card beside it.
struct SpotlightOverlay: View {
    /// The canvas has an overlay of its own; each shows only its steps.
    var isOnCanvas = false
    @Environment(TourGuide.self) private var guide: TourGuide?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            if let guide, let step = guide.step, step.isOnCanvas == isOnCanvas {
                let hole = place(step.target, of: guide, in: proxy)?.insetBy(dx: -8, dy: -8)
                let passage = place(step.tappable, of: guide, in: proxy)?.insetBy(dx: -6, dy: -6)
                ZStack {
                    Cutout(hole: hole ?? .zero)
                        .fill(Color.black.opacity(0.74), style: FillStyle(eoFill: true))
                        // Taps reach only the passage; the rest of the screen waits for the card.
                        .contentShape(Cutout(hole: passage ?? .zero), eoFill: true)
                        .onTapGesture {}
                        .accessibilityHidden(true)
                    if let hole {
                        GoldRing()
                            .frame(width: hole.width, height: hole.height)
                            .position(x: hole.midX, y: hole.midY)
                            .allowsHitTesting(false)
                    }
                    card(step, of: guide, beside: hole, height: proxy.size.height)
                }
                .transition(.opacity)
            }
        }
        .ignoresSafeArea()
        .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.86), value: guide?.index)
        .animation(.easeOut(duration: 0.25), value: guide?.step == nil)
        .sensoryFeedback(.selection, trigger: guide?.index)
    }

    /// The control's frame in the overlay; nil when it is out of sight (the card then stands alone).
    private func place(_ target: TourTarget?, of guide: TourGuide, in proxy: GeometryProxy) -> CGRect? {
        guard let target, let frame = guide.frames[target] else { return nil }
        let origin = proxy.frame(in: .global).origin
        let local = frame.offsetBy(dx: -origin.x, dy: -origin.y)
        let visible = local.intersection(CGRect(origin: .zero, size: proxy.size))
        return visible.height >= local.height * 0.8 ? local : nil
    }

    private func card(_ step: TourStep, of guide: TourGuide, beside hole: CGRect?, height: CGFloat) -> some View {
        let below = hole.map { $0.midY < height / 2 } ?? true
        let isTour = guide.steps.count > 1
        return VStack(alignment: .leading, spacing: 8) {
            if isTour || step.waitsForTap {
                HStack {
                    if isTour {
                        Text("\(guide.index + 1) z \(guide.steps.count)")
                            .font(.system(.caption, design: .rounded).weight(.black))
                            .foregroundStyle(Color.gold700)
                    }
                    Spacer()
                    Button("Preskočiť") { guide.skip() }
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color.encoreBurgundy)
                        .frame(minHeight: 32)
                }
            }
            Text(step.title)
                .font(.system(.headline, design: .rounded).weight(.heavy))
            Text(step.text)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
            if !step.waitsForTap {
                Button { guide.next() } label: {
                    Text(guide.index + 1 < guide.steps.count ? String(localized: "Ďalej") : String(localized: "Hotovo"))
                        .frame(maxWidth: .infinity, minHeight: 40)
                }
                .buttonStyle(.encorePrimary(compact: true))
                .padding(.top, 4)
            }
        }
        .foregroundStyle(Color.obsidian900)
        .padding(16)
        .background(Color.gold300, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.35), radius: 18, y: 8)
        .frame(maxWidth: 420)
        .accessibilityElement(children: .contain)
        // While nothing outside the card can be tapped, VoiceOver stays in the card too.
        .accessibilityAddTraits(step.tappable == nil ? .isModal : [])
        .onAppear { AccessibilityNotification.Announcement("\(step.title). \(step.text)").post() }
        .id(guide.index)
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: hole == nil ? .center : below ? .top : .bottom)
        .padding(.top, below ? (hole.map { $0.maxY + 14 } ?? 0) : 0)
        .padding(.bottom, below ? 0 : (hole.map { height - $0.minY + 14 } ?? 0))
    }
}

/// The whole screen with a rounded hole; filled even-odd, the hole stays clear.
private struct Cutout: Shape {
    var hole: CGRect

    var animatableData: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<CGFloat, CGFloat>> {
        get { AnimatablePair(AnimatablePair(hole.minX, hole.minY), AnimatablePair(hole.width, hole.height)) }
        set { hole = CGRect(x: newValue.first.first, y: newValue.first.second, width: newValue.second.first, height: newValue.second.second) }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path(rect)
        if !hole.isEmpty {
            path.addRoundedRect(in: hole, cornerSize: CGSize(width: 22, height: 22), style: .continuous)
        }
        return path
    }
}

private struct GoldRing: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isPulsing = false

    var body: some View {
        RoundedRectangle(cornerRadius: 22, style: .continuous)
            .strokeBorder(Color.gold400, lineWidth: 2)
            .overlay {
                if !reduceMotion {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(Color.gold400, lineWidth: 2)
                        .scaleEffect(isPulsing ? 1.07 : 1)
                        .opacity(isPulsing ? 0 : 0.9)
                }
            }
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeOut(duration: 1.4).repeatForever(autoreverses: false)) { isPulsing = true }
            }
    }
}
