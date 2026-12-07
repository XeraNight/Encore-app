import SwiftUI

// MARK: - About you
/// What the question about the dancer holds, fixed when it opens: saving one part must not make the other disappear.
struct AboutYouAsks: Identifiable, Equatable {
    let id = UUID()
    let year: Bool
    let gender: Bool
}

/// Asked of an account that is missing something about the dancer: the birth year (Apple, Google, accounts from before)
/// and how to address them, unless KSIS already tells. "Neskôr" leaves the wording neutral and keeps the account hidden
/// from the name search until the year is given.
struct AboutYouSheet: View {
    let asks: AboutYouAsks
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var profileStore = UserProfileStore.shared
    @State private var year: Int?
    @State private var parentConsent = false
    @State private var gender: Gender?
    @State private var isSaving = false
    @State private var errorText: String?

    private var isComplete: Bool {
        (!asks.year || BirthYear.isComplete(year, parentConsent: parentConsent)) && (!asks.gender || gender != nil)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                EllegancePageBackground()
                VStack(alignment: .leading, spacing: 18) {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 18) {
                            if asks.year {
                                Text("Podľa veku nastavíme, kto ťa môže v Encore nájsť. Ukladáme iba rok a zmeniť sa nedá.")
                                    .font(.subheadline)
                                    .foregroundColor(.white.opacity(0.8))
                                    .fixedSize(horizontal: false, vertical: true)
                                BirthYearField(year: $year, parentConsent: $parentConsent)
                                    .padding(14)
                                    .homeCard(cornerRadius: 18)
                            }
                            if asks.gender {
                                GenderField(selection: $gender)
                                    .padding(14)
                                    .homeCard(cornerRadius: 18)
                            }
                            if let errorText {
                                Text(errorText)
                                    .font(.footnote.weight(.medium))
                                    .foregroundColor(.latinRed)
                            }
                        }
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    PrimarySheetButton(title: String(localized: "Uložiť"), isLoading: isSaving, isEnabled: isComplete, action: save)
                }
                .padding(20)
            }
            .navigationTitle("O tebe")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Neskôr") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .preferredColorScheme(.dark)
    }

    private func save() {
        isSaving = true
        Task {
            defer { isSaving = false }
            // The gender first: it is kept on the phone and cannot fail; the year needs the network.
            if asks.gender, let gender { profileStore.setGender(gender) }
            do {
                if asks.year, let year { try await profileStore.setBirthYear(year) }
                dismiss()
            } catch {
                errorText = String(localized: "Rok sa nepodarilo uložiť. Skontroluj pripojenie a skús to znova.")
            }
        }
    }
}
