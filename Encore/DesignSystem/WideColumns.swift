import SwiftUI

// MARK: - Wide columns
/// A page's two parts side by side on a wide screen (the open iPhone Duo), one under the other on a phone, instead of
/// one column stretched across the whole width. Apple's advice for the open Duo: two even columns.
/// One layout switches its arrangement, so the views inside stay the same when the phone folds or unfolds: text being
/// typed, focus and scroll position survive.
struct WideColumns<Leading: View, Trailing: View>: View {
    var spacing: CGFloat = 18
    @ViewBuilder var leading: Leading
    @ViewBuilder var trailing: Trailing

    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        let layout = sizeClass == .regular
            ? AnyLayout(HStackLayout(alignment: .top, spacing: 24))
            : AnyLayout(VStackLayout(spacing: spacing))
        layout {
            VStack(spacing: spacing) { leading }
                .frame(maxWidth: .infinity, alignment: .top)
            VStack(spacing: spacing) { trailing }
                .frame(maxWidth: .infinity, alignment: .top)
        }
    }
}
