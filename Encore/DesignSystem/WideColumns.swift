import SwiftUI

// MARK: - Wide columns
/// A page's two parts side by side on a wide screen (the open iPhone Duo), one under the other on a phone, instead of
/// one column stretched across the whole width. Apple's advice for the open Duo: two even columns.
/// One layout switches its arrangement, so the views inside stay the same when the phone folds or unfolds: text being
/// typed, focus and scroll position survive.
struct WideColumns<Leading: View, Trailing: View>: View {
    var alignment: HorizontalAlignment = .center
    var spacing: CGFloat = 18
    @ViewBuilder var leading: Leading
    @ViewBuilder var trailing: Trailing

    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        let layout = sizeClass == .regular
            ? AnyLayout(HStackLayout(alignment: .top, spacing: 24))
            : AnyLayout(VStackLayout(alignment: alignment, spacing: spacing))
        layout {
            VStack(alignment: alignment, spacing: spacing) { leading }
                .frame(maxWidth: .infinity, alignment: Alignment(horizontal: alignment, vertical: .top))
            VStack(alignment: alignment, spacing: spacing) { trailing }
                .frame(maxWidth: .infinity, alignment: Alignment(horizontal: alignment, vertical: .top))
        }
    }
}

// MARK: - Wide grid
/// Cards in even columns: `phone` columns on a phone, `wide` on a wide screen (the open iPhone Duo), so cards keep a
/// card size instead of stretching across the screen.
struct WideGrid<Content: View>: View {
    var phone = 1
    var wide = 2
    var spacing: CGFloat = 14
    var rowSpacing: CGFloat?
    @ViewBuilder var content: Content

    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        let count = sizeClass == .regular ? wide : phone
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: spacing, alignment: .top), count: count),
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
