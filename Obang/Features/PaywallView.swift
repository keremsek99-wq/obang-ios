import SwiftUI
import ObangKit

/// The one offer: pay once, keep everything. The price is the App Store's own; "Not now" always works.
struct PaywallView: View {
    let context: PaywallContext

    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var store: Store

    private var learned: Int { model.progress.learnedCount }

    private var title: String {
        switch context {
        case .afterFirst: return L.t("You just read Korean.", "Acabas de leer coreano.")
        case .afterSecond: return L.t("Five shapes down.", "Cinco formas listas.")
        case .gate: return L.t("Day \(model.progress.currentDay) is in the full path.", "El día \(model.progress.currentDay) está en la ruta completa.")
        case .map: return L.t("Unlock the rest.", "Desbloquea el resto.")
        }
    }

    /// Learned letters first, then the ones still to come.
    private var letters: [Character] {
        let mine = model.progress.learned.compactMap(\.first)
        let rest = Hangul.all.map(\.char).filter { !mine.contains($0) }
        return mine + rest
    }

    private var lastWord: String {
        Course.lesson(day: max(model.progress.completedLessons, 1))?.words.last?.hangul ?? "한글"
    }

    var body: some View {
        ScrollView {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                Button {
                    model.dismissPaywall(context)
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Palette.ink)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .padding(.leading, -12)
                .accessibilityLabel(L.t("Close", "Cerrar"))
                Spacer()
                MiniSeal(hangul: lastWord)
            }
            .padding(.top, 4)

            Text(title)
                .font(Face.ui(36))
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 6)

            Text(L.t("\(learned) of 40 letters are yours.", "\(learned) de 40 letras son tuyas."))
                .font(Face.ui(17, weight: 500))
                .foregroundStyle(Palette.gray)
                .padding(.top, 8)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 10), spacing: 5) {
                ForEach(letters, id: \.self) { letter in
                    smallTile(letter)
                }
            }
            .padding(.top, 16)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(L.t("\(learned) letters learned, \(40 - learned) still to learn",
                                    "\(learned) letras aprendidas, faltan \(40 - learned)"))

            Text(L.t("Unlock all 40 letters, plus", "Desbloquea las 40 letras, y además"))
                .font(Face.ui(17))
                .foregroundStyle(Palette.ink)
                .padding(.top, 18)

            VStack(alignment: .leading, spacing: 8) {
                check(L.t("Final consonants (batchim)", "Consonantes finales (batchim)"))
                check(L.t("Writing, stroke by stroke", "Escritura, trazo a trazo"))
                check(L.t("Reading packs: signs, menus, names", "Lecturas: letreros, menús, nombres"))
            }
            .padding(.top, 10)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 16)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .bottom, spacing: 0) {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 10) {
                MascotView(mouth: .flat, size: 46)
                Text(L.t("Pay once.\nKeep it.", "Paga una vez.\nEs tuyo."))
                    .font(Face.ui(20))
                    .foregroundStyle(Palette.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .layoutPriority(1)
                Spacer()
                OneTimeStamp()
            }

            Button {
                Telemetry.record(.buyTapped)
                Task { await store.buy() }
            } label: {
                if store.phase == .purchasing || store.phase == .loading {
                    ProgressView().tint(Palette.paper)
                } else if let price = store.displayPrice {
                    Text(L.t("Unlock everything · \(price)", "Desbloquear todo · \(price)"))
                } else {
                    Text(L.t("Unlock everything", "Desbloquear todo"))
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(!store.canBuy)
            .opacity(store.canBuy || store.phase == .loading || store.phase == .purchasing ? 1 : 0.45)
            .padding(.top, 16)

            Text(status)
                .font(Face.ui(13, weight: 500))
                .foregroundStyle(Palette.gray)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
                .padding(.top, 6)

            HStack(spacing: 28) {
                Button(L.t("Restore purchase", "Restaurar compra")) {
                    Task { await store.restore() }
                }
                .buttonStyle(LinkButtonStyle())
                .disabled(store.restoring)
                Button(context == .gate ? L.t("Back to the map", "Volver al mapa") : L.t("Not now", "Ahora no")) {
                    model.dismissPaywall(context)
                }
                .buttonStyle(LinkButtonStyle())
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 24)
        .padding(.top, 8)
        .padding(.bottom, 4)
        .background(Palette.paper)
        }
        .onAppear {
            store.beginOffer()
            if store.hasFull {
                model.afterPurchase(context)
            } else {
                Telemetry.record(.paywallShown(Telemetry.source(context)))
            }
        }
        .onChange(of: store.hasFull) { _, owned in
            if owned { model.afterPurchase(context) }
        }
    }

    private var status: String {
        switch store.phase {
        case .failed(let message): return message
        case .pending: return L.t("Waiting for approval.", "Esperando aprobación.")
        case .unavailable: return L.t("The App Store is not reachable right now.", "No se puede conectar con el App Store ahora.")
        default: return L.t("One-time purchase. No subscription.", "Compra única. Sin suscripción.")
        }
    }

    private func check(_ text: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark")
                .font(.system(size: 13, weight: .heavy))
                .foregroundStyle(Palette.ink)
                .accessibilityHidden(true)
            Text(text)
                .font(Face.ui(15, weight: 500))
                .foregroundStyle(Palette.ink)
        }
    }

    private func smallTile(_ letter: Character) -> some View {
        let mine = model.progress.isLearned(letter)
        let family = Hangul.jamo(letter)?.family ?? .vowel
        let plain = family == .s || family == .vowel
        return RoundedRectangle(cornerRadius: 7, style: .continuous)
            .fill(mine ? Palette.fill(family) : Palette.paper)
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(mine ? (plain ? Palette.ink : Color.clear) : Palette.faint, lineWidth: 1.5)
            )
            .overlay(
                Text(String(letter))
                    .font(Face.korean(13))
                    .foregroundStyle(mine ? Palette.on(family) : Palette.gray)
            )
            .aspectRatio(1, contentMode: .fit)
    }
}
