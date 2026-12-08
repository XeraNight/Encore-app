import SwiftUI

// MARK: - Profil → Tipy
/// Short how-tos, and the guided tours once more.
struct TipsView: View {
    @Environment(TourGuide.self) private var guide: TourGuide?
    @Environment(\.dismiss) private var dismiss

    private struct Tip: Identifiable {
        let icon: String
        let title: String
        /// What to do, in this order; shown numbered above the text.
        var steps: [String] = []
        let text: String
        var id: String { title }
    }

    private var tips: [Tip] {
        [
            Tip(icon: "square.and.pencil", title: String(localized: "POVEDZ A ULOŽ"),
                text: String(localized: "Po tréningu na Domove napíš alebo nahovor, čo povedal tréner. Všetko nájdeš v Denníku.")),
            Tip(icon: "calendar", title: String(localized: "REFLEXIA PO TRÉNINGU"),
                text: String(localized: "V Kalendári ťukni na Zapísať reflexiu. Stačí 20 sekúnd a dá sa aj diktovať.")),
            Tip(icon: "target", title: String(localized: "TOP 3 PO LEKCII"),
                text: String(localized: "Po lekcii si zapíš tri hlavné korekcie trénera. Ostanú na Domove, kým ich nezvládneš.")),
            Tip(icon: "square.grid.2x2.fill", title: String(localized: "ZOSTAVA NA PARKETE"),
                text: String(localized: "Otvor zostavu a pridaj figúry. Potiahnutím ich presunieš na miesto.")),
            Tip(icon: "trophy.fill", title: String(localized: "SÚŤAŽE Z KSIS"),
                steps: [
                    String(localized: "V Profile otvor Súťaže a body, napíš priezvisko alebo číslo z preukazu a ťukni Hľadať v KSIS. Pri svojom mene potom ťukni Som to ja."),
                    String(localized: "Ťukni Načítať páry a výsledky. Pri novom páre potvrď súhlas partnera alebo partnerky a daj Uložiť."),
                    String(localized: "Ak sa objaví Čítať ďalej, ťukni naň a dočítajú sa zvyšné krížiky. Neskôr všetko obnovíš šípkou vpravo hore."),
                    String(localized: "Budúce súťaže: v Kalendári otvor Súťaže z KSIS, načítaj kalendár, vyber súťaž a daj Pridať. Na jej karte potom ťukni Idem."),
                ],
                text: String(localized: "Máš v KSIS aj iné priezvisko? Pri páre ťukni na ⋯ a Iné priezvisko v KSIS, potom znova obnov.")),
            Tip(icon: "qrcode", title: String(localized: "PRIATELIA CEZ QR"),
                text: String(localized: "Ukáž svoj členský lístok. Kto ho naskenuje v Encore, pridá si ťa.")),
        ]
    }

    var body: some View {
        ZStack {
            EllegancePageBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(tips) { tip in
                        HStack(alignment: .top, spacing: 14) {
                            Image(systemName: tip.icon)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color.gold400)
                                .frame(width: 36, height: 36)
                                .background(Color.gold500.opacity(0.14), in: Circle())
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 6) {
                                Text(tip.title)
                                    .font(.system(.caption, design: .rounded).weight(.black))
                                    .tracking(1.1)
                                    .foregroundStyle(Color.gold400)
                                ForEach(Array(tip.steps.enumerated()), id: \.offset) { index, step in
                                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                                        Image(systemName: "\(index + 1).circle")
                                            .foregroundStyle(Color.gold400)
                                        Text(step)
                                            .foregroundStyle(Color.white.opacity(0.85))
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                    .font(.subheadline)
                                }
                                Text(tip.text)
                                    .font(.subheadline)
                                    .foregroundStyle(Color.white.opacity(0.85))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .homeCard()
                        .accessibilityElement(children: .combine)
                    }

                    Button {
                        guide?.replay()
                        dismiss()
                    } label: {
                        Label("Spustiť sprievodcu znova", systemImage: "play.fill")
                            .frame(maxWidth: .infinity, minHeight: 46)
                    }
                    .buttonStyle(.encorePrimary(compact: true))
                    .padding(.top, 8)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 120)
            }
            .softTopEdge()
        }
        .navigationTitle("Tipy")
        .navigationBarTitleDisplayMode(.inline)
    }
}
