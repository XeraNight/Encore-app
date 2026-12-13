import SwiftUI

extension View {
    /// Comes up when `shown` turns true: from small and see-through to full size, each one a moment after the one
    /// before it (`order` times `step` seconds). A `bouncy` one starts smaller and overshoots a little, so the eye lands
    /// on it first. Going away is instant, so a view that is hidden again never shrinks on the way out. Nothing moves
    /// with Reduce Motion: the view is simply there.
    func popsIn(_ shown: Bool, order: Int, step: Double = 0.015, bouncy: Bool = false) -> some View {
        modifier(PopsIn(shown: shown, order: order, step: step, bouncy: bouncy))
    }
}

private struct PopsIn: ViewModifier {
    let shown: Bool
    let order: Int
    let step: Double
    let bouncy: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let visible = shown || reduceMotion
        let animation = bouncy ? Animation.spring(response: 0.4, dampingFraction: 0.5) : Animation.easeOut(duration: 0.3)
        content
            .scaleEffect(visible ? 1 : (bouncy ? 0.2 : 0.85))
            .opacity(visible ? 1 : 0)
            .animation(reduceMotion || !shown ? nil : animation.delay(Double(order) * step), value: shown)
    }
}
