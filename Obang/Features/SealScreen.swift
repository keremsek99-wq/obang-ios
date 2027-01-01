import SwiftUI
import ObangKit

/// The seal: the learner's name in Hangul, block by block, with the letters it is made of.
struct SealScreen: View {
    @EnvironmentObject private var model: AppModel
    @State private var shareImage: Image?
    @State private var pressed = false

    private var hangul: String { model.progress.nameHangul ?? "" }
    private var blocks: [Character] { Array(hangul) }
    private var learned: Int { model.progress.learnedCount }

    var body: some View {
        ScrollView {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                MascotView(mouth: .happy, size: 40)
                Text(L.t("Stamped. It's official.", "Sellado. Es oficial."))
                    .font(Face.ui(16))
                    .foregroundStyle(Palette.ink)
                Spacer()
                Button(L.t("Edit", "Editar")) { model.editName() }
                    .buttonStyle(LinkButtonStyle())
            }
            .padding(.top, 12)

            HStack(alignment: .center, spacing: 18) {
                SealCard(hangul: hangul, width: 186)
                    .rotationEffect(.degrees(-2))
                    .scaleEffect(pressed ? 1 : 1.12)
                    .opacity(pressed ? 1 : 0)
                    .shadow(color: Palette.red.opacity(0.35), radius: 14, x: 0, y: 16)

                VStack(alignment: .leading, spacing: blocks.count > 3 ? 10 : 22) {
                    ForEach(Array(blocks.prefix(5).enumerated()), id: \.offset) { _, block in
                        breakdown(block)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.top, 10)

            Text(L.t("\(learned) of 40 letters are already yours.", "\(learned) de 40 letras ya son tuyas."))
                .font(Face.ui(18))
                .foregroundStyle(Palette.ink)
                .padding(.top, 26)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().strokeBorder(Palette.ink, lineWidth: 2)
                    Capsule().fill(Palette.ink)
                        .frame(width: max(12, geo.size.width * CGFloat(learned) / 40))
                }
            }
            .frame(height: 12)
            .padding(.top, 10)
            .accessibilityHidden(true)

            Text(L.t("Closest Korean spelling. Tap Edit and type it the way it sounds to adjust it.",
                     "La grafía coreana más cercana. Toca Editar y escríbelo como suena para ajustarla."))
                .font(Face.ui(13, weight: 500))
                .foregroundStyle(Palette.gray)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)

        }
        .padding(.horizontal, 24)
        .padding(.bottom, 16)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 10) {
                Button(model.progress.completedLessons == 0
                       ? L.t("Learn to read it", "Aprende a leerlo")
                       : L.t("Back to the map", "Volver al mapa")) {
                    model.leaveSeal()
                }
                .buttonStyle(PrimaryButtonStyle())

                if let shareImage {
                    ShareLink(item: shareImage,
                              preview: SharePreview(L.t("My name in Korean", "Mi nombre en coreano"), image: shareImage)) {
                        Text(L.t("Share my seal", "Compartir mi sello"))
                    }
                    .buttonStyle(OutlineButtonStyle())
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 12)
            .background(Palette.paper)
        }
        .onAppear {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.62)) { pressed = true }
            if shareImage == nil { shareImage = makeShareImage() }
        }
    }

    private func breakdown(_ block: Character) -> some View {
        let letters = Syllable.decompose(block)?.letters ?? []
        let small = blocks.count > 3
        return VStack(alignment: .leading, spacing: 6) {
            Text(Syllable.roman(of: block))
                .font(Face.ui(small ? 20 : 26))
                .foregroundStyle(Palette.ink)
            HStack(spacing: 6) {
                ForEach(Array(letters.enumerated()), id: \.offset) { _, letter in
                    JamoTile(char: letter, look: .learned, size: small ? 36 : 44)
                }
            }
        }
    }

    @MainActor private func makeShareImage() -> Image? {
        let card = VStack(spacing: 18) {
            SealCard(hangul: hangul, width: 170)
            Text(model.progress.name ?? "")
                .font(Face.ui(26))
                .foregroundStyle(Palette.ink)
            Text(L.t("My name in Korean · Obang", "Mi nombre en coreano · Obang"))
                .font(Face.ui(13, weight: 500))
                .foregroundStyle(Palette.gray)
        }
        .padding(36)
        .frame(width: 360)
        .background(Palette.paper)
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3
        guard let image = renderer.uiImage else { return nil }
        return Image(uiImage: image)
    }
}
