import SwiftUI
import ObangKit

/// The only question the app asks before teaching: the learner's name.
struct NameEntryView: View {
    @EnvironmentObject private var model: AppModel
    @State private var name = ""
    @State private var failed = false
    @FocusState private var focused: Bool

    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                MascotView(mouth: .calm, size: 46)
                Text("Obang")
                    .font(Face.ui(22))
                    .foregroundStyle(Palette.ink)
            }
            .padding(.top, 20)

            Text(L.t("Your name,\nin Korean.", "Tu nombre,\nen coreano."))
                .font(Face.ui(46))
                .foregroundStyle(Palette.ink)
                .lineSpacing(-4)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 28)

            Text(L.t("Type it. Stamp it. Learn to read it.", "Escríbelo. Séllalo. Aprende a leerlo."))
                .font(Face.ui(17, weight: 500))
                .foregroundStyle(Palette.gray)
                .padding(.top, 10)

            Text(L.t("YOUR NAME", "TU NOMBRE"))
                .font(Face.ui(12))
                .tracking(1.4)
                .foregroundStyle(Palette.gray)
                .padding(.top, 30)

            TextField("Sofia", text: $name)
                .font(Face.ui(24))
                .foregroundStyle(Palette.ink)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .textContentType(.givenName)
                .submitLabel(.done)
                .focused($focused)
                .onSubmit(submit)
                .padding(.horizontal, 18)
                .frame(height: 62)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Palette.white))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Palette.ink, lineWidth: 2))
                .padding(.top, 8)
                .accessibilityLabel(L.t("Your name", "Tu nombre"))

            Button(L.t("Make my seal", "Hacer mi sello"), action: submit)
                .buttonStyle(PrimaryButtonStyle())
                .disabled(trimmed.isEmpty)
                .opacity(trimmed.isEmpty ? 0.45 : 1)
                .padding(.top, 12)

            Text(failed
                 ? L.t("Use letters, for example Sofia.", "Usa letras, por ejemplo Sofia.")
                 : L.t("No account. No paperwork.", "Sin cuenta. Sin papeleo."))
                .font(Face.ui(14, weight: 500))
                .foregroundStyle(failed ? Palette.red : Palette.gray)
                .frame(maxWidth: .infinity)
                .padding(.top, 12)

            Spacer(minLength: 12)

            Text(L.t("FIVE SHAPES. EVERY CONSONANT.", "CINCO FORMAS. TODAS LAS CONSONANTES."))
                .font(Face.ui(12))
                .tracking(1.4)
                .foregroundStyle(Palette.gray)
                .padding(.bottom, 12)
        }
        .padding(.horizontal, 24)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            HStack(spacing: 0) {
                ForEach(Hangul.roots, id: \.self) { root in
                    let family = Hangul.jamo(root)?.family ?? .g
                    Text(String(root))
                        .font(Face.korean(34))
                        .foregroundStyle(Palette.on(family))
                        .frame(maxWidth: .infinity)
                        .frame(height: 84)
                        .background(Palette.fill(family))
                }
            }
            .overlay(alignment: .top) { Rectangle().fill(Palette.ink).frame(height: 2) }
            .background(Palette.ink.ignoresSafeArea(edges: .bottom))
            .accessibilityHidden(true)
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .onAppear { name = model.progress.name ?? "" }
    }

    private func submit() {
        guard !trimmed.isEmpty else { return }
        focused = false
        failed = !model.submitName(trimmed)
    }
}
