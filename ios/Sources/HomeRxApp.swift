import SwiftUI
import CoreSpotlight

@main
struct HomeRxApp: App {
    @StateObject private var state = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(state)
                .dynamicTypeSize(state.dynamicType)
                .tint(Theme.blue)
                .onAppear {
                    state.indexSpotlight()
                    // Launch arguments used only by the CI screenshot step (-tab N, -open id).
                    let d = UserDefaults.standard
                    if d.object(forKey: "tab") != nil { state.tab = d.integer(forKey: "tab") }
                    if let id = d.string(forKey: "open") { state.open(id: id) }
                }
                .onContinueUserActivity(CSSearchableItemActionType) { activity in
                    if let id = activity.userInfo?[CSSearchableItemActivityIdentifier] as? String {
                        state.open(id: id)
                    }
                }
        }
    }
}

struct RootView: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        TabView(selection: $state.tab) {
            FindView()
                .tabItem { Label(state.t("navFind"), systemImage: "magnifyingglass") }
                .tag(0)
            CabinetView()
                .tabItem { Label(state.t("navCab"), systemImage: "cross.case") }
                .badge(state.seriousCount)
                .tag(1)
            FromHomeView()
                .tabItem { Label(state.t("navHome"), systemImage: "globe.asia.australia") }
                .tag(2)
            LearnView()
                .tabItem { Label(state.t("navLearn"), systemImage: "book") }
                .tag(3)
            HelpView()
                .tabItem { Label(state.t("navHelp"), systemImage: "phone.arrow.up.right") }
                .tag(4)
        }
        .sheet(item: $state.openEntry) { e in
            DetailView(entry: e)
                .environmentObject(state)
                .dynamicTypeSize(state.dynamicType)
        }
        .fullScreenCover(isPresented: Binding(get: { !state.acceptedNotice }, set: { _ in })) {
            NoticeView()
                .environmentObject(state)
                .dynamicTypeSize(state.dynamicType)
        }
    }
}
