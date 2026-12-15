import SwiftUI
import UIKit

// MARK: - Embers on the shared edge
// When Encore shares the screen with another app (Split View on the open iPhone Duo), soft embers glow along the edge
// next to that app, and flare while the divider between the two is dragged: Encore answers its neighbour.
// The whole feature is this file and one `.splitScreenEmbers()` in RootAppView; delete both to remove it.

extension View {
    /// Soft embers along the edge of Encore's window that another app shares the screen with. Nothing on a full screen.
    func splitScreenEmbers() -> some View {
        modifier(SplitScreenEmbers())
    }
}

/// Which sides of Encore's window another app has, and whether the divider is being dragged right now.
private struct SharedSides: Equatable {
    var left = false
    var right = false
    var isResizing = false
}

private struct SplitScreenEmbers: ViewModifier {
    @State private var sides = SharedSides()

    func body(content: Content) -> some View {
        content
            .background(WindowPlacementReader { placement in
                if placement != sides { sides = placement }
            })
            .overlay {
                // Left and right of the screen itself, whatever the reading direction of the text.
                HStack(spacing: 0) {
                    if sides.left { EmberEdge(side: .leading, isFlaring: sides.isResizing).transition(.opacity) }
                    Spacer(minLength: 0)
                    if sides.right { EmberEdge(side: .trailing, isFlaring: sides.isResizing).transition(.opacity) }
                }
                .environment(\.layoutDirection, .leftToRight)
                .ignoresSafeArea()
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .animation(.easeOut(duration: 0.6), value: sides)
            }
    }
}

// MARK: - The glow
/// Gold at the very edge, fading into the velvet within a few points, breathing slowly. It lies over the page margin,
/// so text and buttons stay clear of it.
private struct EmberEdge: View {
    let side: HorizontalEdge
    let isFlaring: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isBreathing = false

    var body: some View {
        LinearGradient(
            colors: [Color.gold400.opacity(0.6), Color.gold500.opacity(0.28), .clear],
            startPoint: side == .leading ? .leading : .trailing,
            endPoint: side == .leading ? .trailing : .leading
        )
        .frame(width: isFlaring && !reduceMotion ? 34 : 20)
        .opacity(isFlaring ? 1 : (isBreathing ? 0.85 : 0.5))
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: isFlaring)
        .onAppear {
            // With Reduce Motion the embers glow without breathing.
            guard !reduceMotion else { isBreathing = true; return }
            withAnimation(.easeInOut(duration: 3.2).repeatForever(autoreverses: true)) { isBreathing = true }
        }
    }
}

// MARK: - Where the window is
/// Reads where Encore's window lies on its screen, taken from the window's own scene (Apple: never the main screen),
/// and reports again whenever the scene changes: Split View starts or ends, the app moves side, the divider moves.
private struct WindowPlacementReader: UIViewRepresentable {
    let onChange: (SharedSides) -> Void

    func makeUIView(context: Context) -> WindowPlacementView {
        let view = WindowPlacementView()
        view.isUserInteractionEnabled = false
        view.onChange = onChange
        return view
    }

    func updateUIView(_ view: WindowPlacementView, context: Context) {
        view.onChange = onChange
    }
}

private final class WindowPlacementView: UIView {
    var onChange: ((SharedSides) -> Void)?
    private var geometryObservation: NSKeyValueObservation?

    override func didMoveToWindow() {
        super.didMoveToWindow()
        geometryObservation = window?.windowScene?.observe(\.effectiveGeometry, options: [.new]) { [weak self] _, _ in
            MainActor.assumeIsolated { self?.report() }
        }
        report()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        report()
    }

    private func report() {
        guard let window, let scene = window.windowScene else { return }
        let screen = scene.screen.coordinateSpace
        // The screen's turned space puts every window at its corner, so the window is placed in the screen's fixed
        // space, which keeps its real place, and only then turned the way the screen is held.
        let fixedSpace = scene.screen.fixedCoordinateSpace
        let frame = fixedSpace.convert(window.convert(window.bounds, to: fixedSpace), to: screen)
        // Another app takes at least a fifth of the screen on its side.
        let minimumGap = screen.bounds.width / 5
        let placement = SharedSides(
            left: frame.minX - screen.bounds.minX > minimumGap,
            right: screen.bounds.maxX - frame.maxX > minimumGap,
            isResizing: scene.effectiveGeometry.isInteractivelyResizing
        )
        // Reported after the current layout pass, never during a SwiftUI update.
        Task { @MainActor [onChange] in onChange?(placement) }
    }
}
