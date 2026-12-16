import SwiftUI

// MARK: - Wide page
enum WidePage {
    /// From this width a page is wide. The open iPhone Duo gives a page about 830 points held sideways and about 630
    /// held upright, a large iPhone about 400: only the first holds two columns or a row of tiles that read well.
    static let minimumWidth: CGFloat = 720
}

// MARK: - Wide columns
/// A page's two parts side by side where the page is wide (the open iPhone Duo held sideways), one under the other
/// where it is narrow (a phone, the open Duo held upright, a half in Split View), instead of one column stretched
/// across the whole width or two squeezed ones. The width the page really gets decides, not the screen or how it is
/// held: Apple's advice for the iPhone Duo.
/// One layout switches its arrangement, so the views inside stay the same when the phone folds, unfolds or turns: text
/// being typed, focus and scroll position survive.
struct WideColumns<Leading: View, Trailing: View>: View {
    var alignment: HorizontalAlignment = .center
    var spacing: CGFloat = 18
    @ViewBuilder var leading: Leading
    @ViewBuilder var trailing: Trailing

    var body: some View {
        ColumnsLayout(spacing: spacing) {
            VStack(alignment: alignment, spacing: spacing) { leading }
                .frame(maxWidth: .infinity, alignment: Alignment(horizontal: alignment, vertical: .top))
            VStack(alignment: alignment, spacing: spacing) { trailing }
                .frame(maxWidth: .infinity, alignment: Alignment(horizontal: alignment, vertical: .top))
        }
    }
}

/// Even columns side by side on a wide page (`WidePage.minimumWidth`), one under the other on a narrower one.
private struct ColumnsLayout: Layout {
    /// Between the parts one under the other.
    let spacing: CGFloat
    /// Between the columns side by side.
    private let gap: CGFloat = 24

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let width = proposal.width else {
            // Asked for its own size: the parts one under the other at theirs.
            let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
            return CGSize(width: sizes.map(\.width).max() ?? 0, height: stackedHeight(sizes.map(\.height)))
        }
        if isWide(proposal) {
            let column = columnWidth(width, count: subviews.count)
            let heights = subviews.map { $0.sizeThatFits(ProposedViewSize(width: column, height: nil)).height }
            return CGSize(width: width, height: heights.max() ?? 0)
        }
        let heights = subviews.map { $0.sizeThatFits(ProposedViewSize(width: width, height: nil)).height }
        return CGSize(width: width, height: stackedHeight(heights))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        if isWide(proposal) {
            let column = columnWidth(bounds.width, count: subviews.count)
            for (index, subview) in subviews.enumerated() {
                let x = bounds.minX + CGFloat(index) * (column + gap)
                subview.place(at: CGPoint(x: x, y: bounds.minY), anchor: .topLeading,
                              proposal: ProposedViewSize(width: column, height: nil))
            }
        } else {
            var y = bounds.minY
            for subview in subviews {
                let height = subview.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil)).height
                subview.place(at: CGPoint(x: bounds.minX, y: y), anchor: .topLeading,
                              proposal: ProposedViewSize(width: bounds.width, height: height))
                y += height + spacing
            }
        }
    }

    /// Decided by the width offered, the same way while measuring and placing.
    private func isWide(_ proposal: ProposedViewSize) -> Bool {
        (proposal.width ?? 0) >= WidePage.minimumWidth
    }

    private func columnWidth(_ width: CGFloat, count: Int) -> CGFloat {
        (width - gap * CGFloat(max(count - 1, 0))) / CGFloat(max(count, 1))
    }

    private func stackedHeight(_ heights: [CGFloat]) -> CGFloat {
        heights.reduce(0, +) + spacing * CGFloat(max(heights.count - 1, 0))
    }
}

// MARK: - Wide grid
/// Cards in even columns, as many as the width holds with each card at least `minimumWidth` wide: more on the open
/// iPhone Duo held sideways than held upright, a phone's count on a phone, so a card keeps a card size instead of
/// stretching across the screen or being squeezed.
struct WideGrid<Content: View>: View {
    /// The default fits one card on a row of a phone and in the open Duo held upright, two when it is held sideways.
    /// A minimum must stay below 335 points, the width of the smallest iPhone's page, so a card never sticks out.
    var minimumWidth: CGFloat = 320
    var spacing: CGFloat = 14
    var rowSpacing: CGFloat?
    @ViewBuilder var content: Content

    var body: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: minimumWidth), spacing: spacing, alignment: .top)],
            spacing: rowSpacing ?? spacing
        ) { content }
    }
}

// MARK: - Button row width
extension View {
    /// A row of buttons that share its width (filters, a section switch) keeps a comfortable size on a wide screen and
    /// stands at the start of the row instead of stretching across it. A phone is narrower than the limit: no change.
    func buttonRowWidth() -> some View {
        frame(maxWidth: 480)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Readable width
extension View {
    /// A page of one column (a form, a list of settings) keeps a width that reads well and stands in the middle of a
    /// wide screen, so a switch stays next to its label. A phone is narrower than the limit: no change.
    func readableWidth() -> some View {
        frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
    }
}
