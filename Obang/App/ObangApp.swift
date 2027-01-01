import SwiftUI
import ObangKit

@main
struct ObangApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var model = AppModel()
    @StateObject private var store = Store()
    @StateObject private var speaker = Speaker()

    var body: some Scene {
        WindowGroup {
            entry
                .environmentObject(model)
                .environmentObject(store)
                .environmentObject(speaker)
                .tint(Palette.ink)
                .preferredColorScheme(.light)
                .onAppear { Telemetry.noteActive() }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { Telemetry.noteActive() }
                    if phase == .active && store.phase != .loading && store.phase != .purchasing {
                        Task { await store.refresh() }
                    }
                }
        }
    }

    @ViewBuilder private var entry: some View {
        #if DEBUG
        if let screen = Demo.screen, Demo.stepScreens.contains(screen) {
            DemoStep(screen: screen)
        } else {
            RootView()
        }
        #else
        RootView()
        #endif
    }
}

/// One screen at a time: name → seal → first lesson → offer → reminder → map.
struct RootView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ZStack {
            Palette.paper.ignoresSafeArea()
            content
                .transition(.opacity)
        }
    }

    @ViewBuilder private var content: some View {
        switch model.screen {
        case .name:
            NameEntryView()
        case .seal:
            SealScreen()
        case .lesson(let day):
            LessonView(plan: .day(day)).id("day-\(day)")
        case .practice:
            LessonView(plan: .practice).id("practice")
        case .pack(let id):
            LessonView(plan: .pack(id)).id("pack-\(id)")
        case .paywall(let context):
            PaywallView(context: context)
        case .reminder:
            ReminderTimeView()
        case .map:
            MapView()
        }
    }
}
