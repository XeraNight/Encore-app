import SwiftUI

// MARK: - Plán editors (BRAND_GUIDELINES §1A)
/// The frame shared by every Plán editor (competition, weekly training, one-off training): velvet background,
/// a close button and title on top, glass sections, the gold save button pinned at the bottom and an optional
/// destructive action with confirmation.
struct PlannerEditorScaffold<Content: View>: View {
    let title: String
    var saveTitle = String(localized: "Uložiť")
    let canSave: Bool
    /// Shown under the dimmed save button: why it cannot be tapped yet.
    var disabledHint: String? = nil
    /// Something was changed: closing asks first and swipe-down is blocked.
    var hasChanges = false
    let onSave: () -> Void
    var delete: PlannerEditorDelete? = nil
    @ViewBuilder let content: Content

    @Environment(\.dismiss) private var dismiss
    @State private var confirmDelete = false
    @State private var confirmDiscard = false
    /// One tap saves once, even when the second tap lands before the sheet is gone.
    @State private var isSaving = false

    var body: some View {
        ZStack {
            EllegancePageBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    content
                    if let delete {
                        Button { confirmDelete = true } label: {
                            Label(delete.buttonTitle, systemImage: "trash")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(Color.latinRed)
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.pressable)
                        .padding(.top, 4)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 24)
                .animation(.spring(response: 0.35, dampingFraction: 0.85), value: canSave)
            }
            .softTopEdge()
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .top, spacing: 0) { header }
            .safeAreaInset(edge: .bottom, spacing: 0) { saveBar }
        }
        .preferredColorScheme(.dark)
        .confirmationDialog(delete?.question ?? "", isPresented: $confirmDelete, titleVisibility: .visible) {
            if let delete {
                ForEach(delete.actions) { action in
                    Button(action.title, role: .destructive) {
                        action.perform()
                        dismiss()
                    }
                }
            }
        } message: {
            if let message = delete?.message { Text(message) }
        }
        .confirmationDialog("Zahodiť zmeny?", isPresented: $confirmDiscard, titleVisibility: .visible) {
            Button("Zahodiť", role: .destructive) { dismiss() }
            Button("Upravovať ďalej", role: .cancel) {}
        }
        .interactiveDismissDisabled(hasChanges)
    }

    private var header: some View {
        ZStack {
            Text(title)
                .font(.system(.headline, design: .rounded).weight(.heavy))
                .foregroundColor(.white)
                .accessibilityAddTraits(.isHeader)
            HStack {
                LiquidGlassCircleButton(icon: "xmark", label: String(localized: "Zrušiť"), size: 40) {
                    if hasChanges { confirmDiscard = true } else { dismiss() }
                }
                Spacer()
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 8)
    }

    private var saveBar: some View {
        VStack(spacing: 6) {
            PrimarySheetButton(title: saveTitle, isLoading: false, isEnabled: canSave) {
                guard !isSaving else { return }
                isSaving = true
                onSave()
            }
                .accessibilityIdentifier("plan.editor.save")
            if !canSave, let disabledHint {
                Text(disabledHint)
                    .font(.footnote)
                    .foregroundColor(Color.textSecondary)
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 8)
    }
}

/// What the destructive button at the bottom of an editor asks and does. More than one action gives a choice
/// (e.g. "Zrušiť len tento termín" / "Zmazať všetky budúce").
struct PlannerEditorDelete {
    struct Action: Identifiable {
        let title: String
        let perform: () -> Void
        var id: String { title }
    }

    let buttonTitle: String
    let question: String
    var message: String? = nil
    let actions: [Action]
}

/// Gold caps header over one glass card of fields.
struct PlannerFormSection<Content: View>: View {
    let title: String
    let systemImage: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HomeSectionHeader(title: title, systemImage: systemImage)
            VStack(alignment: .leading, spacing: 12) {
                content
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .homeCard(cornerRadius: 20)
        }
    }
}

/// One-line text field with an icon; gold edge sweep when it gets focus.
struct PlannerTextField: View {
    let placeholder: String
    @Binding var text: String
    var systemImage: String? = nil

    @FocusState private var isFocused: Bool
    @State private var sweepTrigger = 0

    var body: some View {
        HStack(spacing: 10) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(Color.gold400.opacity(isFocused ? 1 : 0.7))
                    .frame(width: 22)
                    .accessibilityHidden(true)
            }
            TextField("", text: $text, prompt: Text(placeholder).foregroundColor(Color.textPlaceholder))
                .focused($isFocused)
                .font(.body)
                .foregroundColor(.white)
                .submitLabel(.done)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(isFocused ? Color.gold400.opacity(0.45) : Color.white.opacity(0.08), lineWidth: 1)
        )
        .overlay { FieldEdgeSweep(trigger: sweepTrigger) }
        .contentShape(Rectangle())
        .onTapGesture { isFocused = true }
        .onChange(of: isFocused) { _, focused in
            if focused { sweepTrigger += 1 }
        }
        .animation(.easeOut(duration: 0.2), value: isFocused)
    }
}

/// Row of capsules with a gold thumb that slides to the chosen one. On the way the thumb stretches: its front edge
/// runs ahead on a quick spring and its back edge follows on a slower one, so it is long while it moves and settles to
/// the size of the capsule. Each name turns dark exactly where the thumb passes over it, because the dark copy of the
/// row is only visible through the thumb.
struct PlannerChoice<Value: Hashable>: View {
    let options: [(value: Value, title: String)]
    @Binding var selection: Value

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The option the thumb last settled on. It keeps its place while nothing is chosen and tells which way a change travels.
    @State private var rest: Int?

    private var selected: Int? { options.firstIndex { $0.value == selection } }

    var body: some View {
        row(dark: false)
            // The thumb is laid out from the capsules' own bounds in the same pass, so it is there from the first frame.
            .overlayPreferenceValue(CapsuleBounds.self) { bounds in
                GeometryReader { proxy in thumb(bounds, in: proxy) }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .sensoryFeedback(.selection, trigger: selection)
            .onChange(of: selected, initial: true) { _, chosen in
                if let chosen { rest = chosen }
            }
    }

    /// The row of names. The light copy has the capsules and the buttons; the dark copy lies exactly over it (same
    /// layout, so every name is in the same place) and is shown only inside the thumb.
    private func row(dark: Bool) -> some View {
        HStack(spacing: 6) {
            ForEach(Array(options.enumerated()), id: \.offset) { index, option in
                let name = Text(option.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(dark ? Color.obsidian900 : .white.opacity(0.75))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.vertical, 10)
                    .padding(.horizontal, 4)
                    .frame(maxWidth: .infinity, minHeight: 44)
                if dark {
                    name
                } else {
                    Button {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.8)) { selection = option.value }
                    } label: {
                        name
                            .background(Capsule().fill(Color.white.opacity(0.05)))
                            .overlay(Capsule().stroke(Color.white.opacity(0.08), lineWidth: 1))
                    }
                    .buttonStyle(.pressable(scale: 0.94))
                    .accessibilityAddTraits(index == selected ? .isSelected : [])
                    .anchorPreference(key: CapsuleBounds.self, value: .bounds) { [index: $0] }
                }
            }
        }
    }

    /// Gold with the dark names on it, cut to the thumb. The thumb is the overlap of two capsules, one that starts at
    /// the thumb's leading edge and one that ends at its trailing edge. Each edge moves with its own spring, so the
    /// thumb can be longer than a capsule while it travels.
    @ViewBuilder
    private func thumb(_ bounds: [Int: Anchor<CGRect>], in proxy: GeometryProxy) -> some View {
        let shown = selected ?? rest ?? 0
        if let frame = bounds[shown].map({ proxy[$0] }) {
            let movingRight = shown > (rest ?? shown)
            let quick = reduceMotion ? Animation.easeOut(duration: 0.15) : .spring(response: 0.26, dampingFraction: 0.82)
            let slow = reduceMotion ? Animation.easeOut(duration: 0.15) : .spring(response: 0.32, dampingFraction: 0.86)
            // A little room on both sides: a spring that overshoots the last capsule is not cut flat at the row's edge.
            let room: CGFloat = 12
            ZStack(alignment: .topLeading) {
                Color.gold400
                row(dark: true)
                    .frame(width: proxy.size.width)
                    .padding(.leading, room)
            }
            .frame(width: proxy.size.width + 2 * room, height: proxy.size.height, alignment: .topLeading)
            .mask { ThumbEdge(side: .leading, edge: frame.minX + room).animation(movingRight ? slow : quick, value: shown) }
            .mask { ThumbEdge(side: .trailing, edge: frame.maxX + room).animation(movingRight ? quick : slow, value: shown) }
            .offset(x: -room)
            .opacity(selected == nil ? 0 : 1)
            .animation(.easeOut(duration: 0.15), value: selected == nil)
        }
    }
}

/// Where each capsule of a `PlannerChoice` is, by position in the row.
private struct CapsuleBounds: PreferenceKey {
    static var defaultValue: [Int: Anchor<CGRect>] { [:] }
    static func reduce(value: inout [Int: Anchor<CGRect>], nextValue: () -> [Int: Anchor<CGRect>]) {
        value.merge(nextValue()) { $1 }
    }
}

/// A capsule as tall as its row that starts at `edge` and runs far past the other end of the row, so only this edge
/// shapes what is left after cutting with it. Two of them, one per side, cut out one thumb.
private struct ThumbEdge: Shape {
    enum Side { case leading, trailing }

    let side: Side
    var edge: CGFloat

    var animatableData: CGFloat {
        get { edge }
        set { edge = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let reach = rect.width + rect.height
        let box = CGRect(x: side == .leading ? edge : edge - reach, y: rect.minY, width: reach, height: rect.height)
        return Path(roundedRect: box, cornerRadius: rect.height / 2, style: .continuous)
    }
}

/// Icon, title, optional explanation and a gold switch.
struct PlannerToggleRow: View {
    let title: String
    var subtitle: String? = nil
    let systemImage: String
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn.animation(.spring(response: 0.35, dampingFraction: 0.85))) {
            HStack(spacing: 10) {
                Image(systemName: systemImage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(Color.gold400)
                    .frame(width: 22)
                    .symbolEffect(.bounce, value: isOn)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white)
                    if let subtitle {
                        Text(subtitle)
                            .font(.footnote)
                            .foregroundColor(Color.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .tint(Color.gold500)
        .frame(minHeight: 44)
        .sensoryFeedback(.selection, trigger: isOn)
    }
}

/// "V Apple Kalendári" for every Plán editor. Access is asked for when it is switched on, so a refusal shows
/// here (with a way to Settings) instead of the event silently not appearing.
struct PlannerCalendarToggle: View {
    let subtitle: String
    @Binding var isOn: Bool
    @State private var accessDenied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            PlannerToggleRow(title: String(localized: "V Apple Kalendári"), subtitle: subtitle, systemImage: "calendar.badge.plus", isOn: $isOn)
            if accessDenied {
                HStack(spacing: 8) {
                    Text("Encore nemá prístup ku kalendáru.")
                        .font(.footnote)
                        .foregroundColor(Color.latinRed)
                    Spacer(minLength: 8)
                    Button("Nastavenia") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    }
                    .font(.footnote.weight(.bold))
                    .foregroundColor(Color.gold400)
                    .frame(minHeight: 44)
                    .buttonStyle(.pressable)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: accessDenied)
        .onChange(of: isOn) { _, on in
            guard on else { accessDenied = false; return }
            Task {
                guard !(await CalendarExporter.shared.canAddEvents()) else { return }
                isOn = false
                accessDenied = true
            }
        }
    }
}

/// Icon and title on the left, the system date or time picker on the right.
struct PlannerDateRow: View {
    let title: String
    let systemImage: String
    @Binding var date: Date
    var components: DatePickerComponents = .date

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: systemImage)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(Color.gold400)
                .frame(width: 22)
                .accessibilityHidden(true)
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.white)
            Spacer(minLength: 8)
            DatePicker(title, selection: $date, displayedComponents: components)
                .labelsHidden()
                .tint(Color.gold400)
        }
        .frame(minHeight: 44)
    }
}

/// "Dĺžka  −  90 min  +" in steps of 15 minutes.
struct PlannerDurationStepper: View {
    @Binding var minutes: Int
    var range: ClosedRange<Int> = 15...300
    var step = 15

    var body: some View {
        GoldValueStepper(title: String(localized: "Dĺžka"), systemImage: "timer", value: $minutes, range: range, step: step,
                         lessLabel: String(localized: "Kratšie"), moreLabel: String(localized: "Dlhšie"),
                         valueText: { "\($0) min" }, spokenText: { String(localized: "\($0) minút") })
    }
}

/// "Title  −  value  +": the number rolls, a tick on every step, adjustable with VoiceOver.
struct GoldValueStepper: View {
    let title: String
    let systemImage: String
    @Binding var value: Int
    let range: ClosedRange<Int>
    var step = 1
    var lessLabel = String(localized: "Menej")
    var moreLabel = String(localized: "Viac")
    let valueText: (Int) -> String
    var spokenText: ((Int) -> String)? = nil

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: systemImage)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(Color.gold400)
                .frame(width: 22)
                .accessibilityHidden(true)
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.white)
            Spacer(minLength: 8)
            stepButton("minus", label: lessLabel, delta: -step)
            Text(valueText(value))
                .font(.system(.subheadline, design: .rounded).weight(.heavy))
                .foregroundColor(Color.gold300)
                .monospacedDigit()
                .contentTransition(.numericText(value: Double(value)))
                .frame(minWidth: 64)
            stepButton("plus", label: moreLabel, delta: step)
        }
        .frame(minHeight: 44)
        .sensoryFeedback(.selection, trigger: value)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title) \((spokenText ?? valueText)(value))")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: change(by: step)
            case .decrement: change(by: -step)
            @unknown default: break
            }
        }
    }

    private func stepButton(_ systemImage: String, label: String, delta: Int) -> some View {
        Button { change(by: delta) } label: {
            Image(systemName: systemImage)
                .font(.footnote.weight(.bold))
                .foregroundColor(Color.gold400)
                .frame(width: 34, height: 34)
                .background(Color.white.opacity(0.07), in: Circle())
                .overlay(Circle().stroke(Color.white.opacity(0.10), lineWidth: 1))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.pressable(scale: 0.88))
        .accessibilityLabel(label)
    }

    private func change(by delta: Int) {
        let next = min(range.upperBound, max(range.lowerBound, value + delta))
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { value = next }
    }
}

// MARK: - Discipline choices
/// What the dancer picks instead of typing categories.
enum PlannerDisciplineChoice {
    /// Planned competition: stored in `targetCategories`.
    static let competition: [(value: String, title: String)] = [
        ("Štandard", String(localized: "Štandard")), ("Latina", String(localized: "Latina")), ("Obe", String(localized: "Obe")),
    ]

    /// Trainings: stored in `danceCategory`.
    static let training: [(value: String, title: String)] = [
        ("Standard", String(localized: "Štandard")), ("Latin", String(localized: "Latina")), ("Mixed", String(localized: "Obe")),
        ("Free", String(localized: "Voľný")),
    ]

    /// Reads older free-text categories ("Dospelí D ŠTT, Dospelí D LAT") too.
    static func competitionValue(from categories: [String]) -> String {
        let text = categories.joined(separator: " ").lowercased()
        let standard = ["štandard", "standard", "štt", "stt"].contains { text.contains($0) }
        let latin = text.contains("lat")
        switch (standard, latin) {
        case (true, false): return "Štandard"
        case (false, true): return "Latina"
        default: return categories.isEmpty ? "Štandard" : "Obe"
        }
    }

    static func competitionCategories(for value: String) -> [String] {
        value == "Obe" ? ["Štandard", "Latina"] : [value]
    }
}

extension PlannedCompetition {
    /// The categories as shown: the planner's own choices in the app's language, a KSIS name as KSIS writes it.
    var shownCategories: [String] {
        targetCategories.map { stored in PlannerDisciplineChoice.competition.first { $0.value == stored }?.title ?? stored }
    }
}
