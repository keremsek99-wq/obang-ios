import SwiftUI
import ObangKit

/// Home: all 40 letters on one page. Solid letters are learned, pale ones are low on ink, the rest wait.
struct MapView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var store: Store
    @State private var letter: Jamo?
    @State private var showSettings = false

    private var progress: LearnerProgress { model.progress }
    private var lowOnInk: Int { model.lowOnInkCount }

    private var mascotLine: String {
        if lowOnInk == 1 { return L.t("One letter is low on ink.") }
        if lowOnInk > 1 { return L.t("{0} letters are low on ink.", lowOnInk) }
        if progress.nextDay == nil { return L.t("All 40. Filed and stamped.") }
        return L.t("Everything is in ink.")
    }

    private var buttonTitle: String {
        guard let day = progress.nextDay else { return L.t("Practice · 2 min") }
        if Course.needsFull(day: day) && !store.hasFull {
            return L.t("Unlock day {0}", day)
        }
        return L.t("Day {0} · 4 min", day)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                Segments(total: Course.days, done: progress.completedLessons)
                    .padding(.top, 14)

                sectionTitle(L.t("19 CONSONANTS · 5 FAMILIES"))
                    .padding(.top, 24)
                HStack(alignment: .top, spacing: 8) {
                    ForEach(Array(Hangul.columns.enumerated()), id: \.offset) { _, column in
                        VStack(spacing: 8) {
                            ForEach(column, id: \.self) { char in
                                tile(char)
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.top, 10)

                sectionTitle(L.t("21 VOWELS"))
                    .padding(.top, 22)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                    ForEach(Hangul.vowelOrder, id: \.self) { char in
                        tile(char)
                    }
                }
                .padding(.top, 10)

                if progress.completedLessons >= Course.freeDays {
                    sectionTitle(L.t("READING PACKS"))
                        .padding(.top, 22)
                    VStack(spacing: 8) {
                        ForEach(Course.packs) { pack in
                            packRow(pack)
                        }
                    }
                    .padding(.top, 10)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 16)
        }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    MascotView(mouth: lowOnInk > 0 ? .flat : .calm, size: 36)
                    Text(mascotLine)
                        .font(Face.ui(15))
                        .foregroundStyle(Palette.ink)
                    Spacer(minLength: 0)
                    if lowOnInk > 0 && progress.nextDay != nil {
                        Button(L.t("Top up")) { model.startPractice() }
                            .buttonStyle(LinkButtonStyle())
                    }
                }
                Button(buttonTitle) { model.startToday(hasFull: store.hasFull) }
                    .buttonStyle(PrimaryButtonStyle())
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 8)
            .background(Palette.paper)
        }
        .sheet(item: $letter) { jamo in
            LetterSheet(jamo: jamo)
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showSettings) {
            SettingsSheet()
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(L.t("DAY {0} OF {1}", progress.currentDay, Course.days))
                    .font(Face.ui(12))
                    .tracking(1.4)
                    .foregroundStyle(Palette.gray)
                Text(L.t("{0} of 40", progress.learnedCount))
                    .font(Face.ui(42))
                    .foregroundStyle(Palette.ink)
                Text(L.t("letters are yours"))
                    .font(Face.ui(15, weight: 500))
                    .foregroundStyle(Palette.gray)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 6) {
                Button {
                    model.showSeal()
                } label: {
                    MiniSeal(hangul: progress.nameHangul ?? "한글")
                }
                .accessibilityLabel(L.t("Your seal"))
                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Palette.ink)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel(L.t("Settings"))
            }
        }
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(Face.ui(12))
            .tracking(1.4)
            .foregroundStyle(Palette.gray)
    }

    private func tile(_ char: Character) -> some View {
        Button {
            guard let jamo = Hangul.jamo(char) else { return }
            if progress.isLearned(char) {
                letter = jamo
            } else if let day = Course.day(of: char), Course.needsFull(day: day), !store.hasFull {
                model.openPaywallFromMap()
            } else {
                letter = jamo
            }
        } label: {
            GeometryReader { geo in
                JamoTile(char: char, look: model.look(of: char, hasFull: store.hasFull), size: geo.size.width)
            }
            .aspectRatio(1, contentMode: .fit)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tileLabel(char))
    }

    private func tileLabel(_ char: Character) -> String {
        let sound = Course.soundLabel(char)
        switch model.look(of: char, hasFull: store.hasFull) {
        case .learned: return L.t("{0}, {1}, learned", char, sound)
        case .fading: return L.t("{0}, {1}, low on ink", char, sound)
        default: return L.t("{0}, not learned yet", char)
        }
    }

    private func packRow(_ pack: ReadingPack) -> some View {
        let finished = progress.finishedPacks.contains(pack.id)
        return Button {
            model.startPack(pack.id, hasFull: store.hasFull)
        } label: {
            HStack(spacing: 12) {
                Text(pack.words.first?.hangul ?? "")
                    .font(Face.korean(20))
                    .foregroundStyle(Palette.ink)
                    .frame(minWidth: 64, alignment: .leading)
                Text(L.t(pack.title))
                    .font(Face.ui(17))
                    .foregroundStyle(Palette.ink)
                Spacer()
                Image(systemName: store.hasFull ? (finished ? "checkmark" : "chevron.right") : "lock.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Palette.ink)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 16)
            .frame(height: 56)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Palette.white))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Palette.ink, lineWidth: 2))
        }
        .buttonStyle(.plain)
    }
}

/// One letter up close: its sound, its note, and writing practice.
struct LetterSheet: View {
    let jamo: Jamo

    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var writing = false
    @State private var round = 0

    private var learned: Bool { model.progress.isLearned(jamo.char) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if writing {
                    TracePad(strokes: Glyph.strokes(jamo.char),
                             order: Array(Glyph.strokes(jamo.char).indices),
                             onDone: {})
                        .id(round)
                        .frame(maxWidth: 260)
                        .frame(maxWidth: .infinity)
                    Button(L.t("Again")) { round += 1 }
                        .buttonStyle(OutlineButtonStyle())
                } else {
                    HStack(alignment: .center, spacing: 18) {
                        JamoTile(char: jamo.char, look: learned ? .learned : .waiting, size: 120)
                        VStack(alignment: .leading, spacing: 6) {
                            Text(Course.soundLabel(jamo.char))
                                .font(Face.ui(34))
                                .foregroundStyle(Palette.ink)
                            if !learned, let day = Course.day(of: jamo.char) {
                                Text(L.t("Comes on day {0}.", day))
                                    .font(Face.ui(15, weight: 500))
                                    .foregroundStyle(Palette.gray)
                            }
                        }
                    }
                    Text(L.t(Hangul.note(jamo.char)))
                        .font(Face.ui(18, weight: 500))
                        .foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    SpeakButton(text: Hangul.spoken(jamo.char), label: Hangul.spokenRoman(jamo.char),
                                background: Palette.tint(jamo.family), foreground: Palette.ink)
                    if learned {
                        Button(store.hasFull ? L.t("Write it") : L.t("Write it · full path")) {
                            if store.hasFull {
                                writing = true
                            } else {
                                dismiss()
                                model.openPaywallFromMap()
                            }
                        }
                        .buttonStyle(OutlineButtonStyle())
                    }
                }
            }
            .padding(24)
        }
        .background(Palette.paper)
    }
}

/// Reminders, the purchase, and the legal links.
struct SettingsSheet: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss

    private let hours = [8, 15, 20]

    var body: some View {
        NavigationStack {
            List {
                Section(L.t("Daily question")) {
                    Picker(L.t("Reminder"), selection: Binding(
                        get: { model.progress.reminderHour ?? -1 },
                        set: { picked in Task { await model.setReminder(hour: picked < 0 ? nil : picked, asked: FunnelNotif.settings) } }
                    )) {
                        Text(L.t("Off")).tag(-1)
                        ForEach(hours, id: \.self) { hour in
                            Text(String(format: "%02d:00", hour)).tag(hour)
                        }
                    }
                }
                Section(L.t("Purchase")) {
                    if store.hasFull {
                        Text(L.t("Everything is unlocked."))
                    } else {
                        Button(L.t("See the full path")) {
                            dismiss()
                            model.openPaywallFromMap()
                        }
                    }
                    Button(L.t("Restore purchase")) {
                        Task { await store.restore() }
                    }
                    .disabled(store.restoring)
                }
                Section(L.t("About")) {
                    Text(L.t("The voice is synthesized, not recorded."))
                    Text(L.t("Your name and progress stay on this iPhone."))
                    Text(L.t("The app sends anonymous usage counts: no name and no identifier."))
                    if let privacy = URL(string: "https://keremsek99-wq.github.io/obang-ios/privacy") {
                        Link(L.t("Privacy"), destination: privacy)
                    }
                    if let terms = URL(string: "https://keremsek99-wq.github.io/obang-ios/terms") {
                        Link(L.t("Terms"), destination: terms)
                    }
                }
                #if DEBUG
                Section("Debug") {
                    Button("Reset progress") {
                        dismiss()
                        model.resetForTesting()
                    }
                }
                #endif
            }
            .navigationTitle(L.t("Settings"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L.t("Done")) { dismiss() }
                }
            }
        }
    }
}
