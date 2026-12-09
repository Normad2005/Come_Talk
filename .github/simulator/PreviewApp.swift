#if DEBUG && targetEnvironment(simulator)
import SwiftUI
import FirebaseCore

// This entry point is used only in the disposable preview build, after the
// unmodified app has been built. No real account or Firebase project is used.
@main
struct SimulatorPreviewApp: App {
    init() {
        let options = FirebaseOptions(googleAppID: "1:123456789012:ios:0123456789abcdef", gcmSenderID: "123456789012")
        options.projectID = "demo-come-talk-offline"
        options.apiKey = "AIza" + String(repeating: "0", count: 35)
        FirebaseApp.configure(options: options)
    }

    var body: some Scene {
        WindowGroup { PreviewTabs() }
    }
}

private struct PreviewTabs: View {
    @State private var session = SessionManager()
    @State private var appearance = AppearanceManager()
    @State private var island = IslandGrowthCoordinator.previewIsland()
    @State private var decorations = IslandDecorationPlacementStore()
    @State private var tasks = TasksViewModel.previewTasks()
    @State private var tab: AppTab = {
        switch ProcessInfo.processInfo.environment["PREVIEW_SCREEN"] {
        case "history", "history-night": return .history
        case "tasks": return .tasks
        case "chat": return .chat
        default: return .home
        }
    }()
    @State private var draft = ""
    @State private var showOffline = false

    var body: some View {
        Group {
            switch tab {
            case .home:
                HomeView(tasksViewModel: tasks) { tab = $0 }
            case .tasks:
                TasksView(onStartChat: { tab = .chat }, viewModel: tasks)
            case .chat:
                VStack(spacing: 0) {
                    ChatTopBarView(canSummarize: false, onShowHelpResources: { showOffline = true }) {
                        tab = .home
                    }
                    ChatWelcomeView { draft = $0 }
                    ChatInputBarView(text: $draft, onVoiceTapped: { showOffline = true },
                                     onSendTapped: { showOffline = true })
                        .padding()
                }
                .background(IslandStyle.canvas.ignoresSafeArea())
            case .history:
                HistoryView()
            case .profile:
                ProfileView(onReplayTutorial: { showOffline = true })
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if tab != .chat { TabBarView(selectedTab: $tab) }
        }
        .environment(session)
        .environment(appearance)
        .environment(island)
        .environment(decorations)
        .preferredColorScheme(["night", "history-night"].contains(ProcessInfo.processInfo.environment["PREVIEW_SCREEN"] ?? "") ? .dark : appearance.preferredColorScheme)
        .alert("離線介面預覽", isPresented: $showOffline) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text("此版本只供查看畫面，不提供帳號、雲端服務或訊息傳送。")
        }
    }
}
#endif
