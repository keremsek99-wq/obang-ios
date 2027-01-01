import SwiftUI
import ObangKit

/// Asked once, after the first lesson: when tomorrow? The system permission prompt follows the learner's own choice.
struct ReminderTimeView: View {
    @EnvironmentObject private var model: AppModel
    @State private var hour = 20
    @State private var working = false

    private struct Choice {
        let hour: Int
        let name: String
        let time: String
    }

    private let choices: [Choice] = [
        Choice(hour: 8, name: L.t("Morning", "Mañana"), time: L.t("8 am", "8:00")),
        Choice(hour: 15, name: L.t("Afternoon", "Tarde"), time: L.t("3 pm", "15:00")),
        Choice(hour: 20, name: L.t("Evening", "Noche"), time: L.t("8 pm", "20:00"))
    ]

    private var sample: String { model.progress.reminderWord()?.hangul ?? "커피" }

    var body: some View {
        ScrollView {
        VStack(alignment: .leading, spacing: 0) {
            MascotView(mouth: .calm, size: 120)
                .padding(.leading, -8)
                .padding(.top, 24)

            Text(L.t("Same time tomorrow?", "¿Mañana a la misma hora?"))
                .font(Face.ui(42))
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 18)

            Text(L.t("I send one small question a day. Nothing else.", "Envío una pregunta pequeña al día. Nada más."))
                .font(Face.ui(17, weight: 500))
                .foregroundStyle(Palette.gray)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 10)

            HStack(spacing: 12) {
                MascotView(mouth: .calm, size: 40)
                VStack(alignment: .leading, spacing: 4) {
                    Text(L.t("Obang · tomorrow", "Obang · mañana"))
                        .font(Face.ui(13))
                        .foregroundStyle(Palette.gray)
                    Text(L.t("Can you read this? \(sample)", "¿Puedes leer esto? \(sample)"))
                        .font(Face.ui(17))
                        .foregroundStyle(Palette.ink)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Palette.white))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Palette.ink, lineWidth: 2))
            .padding(.top, 24)
            .accessibilityElement(children: .combine)

            HStack(spacing: 8) {
                ForEach(choices, id: \.hour) { choice in
                    let selected = choice.hour == hour
                    Button {
                        hour = choice.hour
                    } label: {
                        VStack(spacing: 4) {
                            Text(choice.name)
                                .font(Face.ui(16))
                            Text(choice.time)
                                .font(Face.ui(13, weight: 500))
                                .opacity(0.75)
                        }
                        .foregroundStyle(selected ? Palette.paper : Palette.ink)
                        .frame(maxWidth: .infinity)
                        .frame(height: 76)
                        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(selected ? Palette.ink : Color.clear))
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Palette.ink, lineWidth: 2))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(.top, 24)

        }
        .padding(.horizontal, 24)
        .padding(.bottom, 16)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 0) {
                Button(L.t("Remind me", "Recuérdamelo")) { choose(hour) }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(working)
                Button(L.t("No reminders", "Sin recordatorios")) { choose(nil) }
                    .buttonStyle(LinkButtonStyle())
                    .frame(maxWidth: .infinity)
                    .disabled(working)
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 4)
            .background(Palette.paper)
        }
    }

    private func choose(_ picked: Int?) {
        working = true
        Task {
            await model.setReminder(hour: picked)
            model.finishReminder()
        }
    }
}
