//
//  HomeView.swift
//  Come_Talk
//
//  前端：首頁主畫面 — 標題、成長卡、情緒島、裝飾物欄。
//

import SwiftUI

/// 首頁 — 心理健康 App 的情緒動態島入口
struct HomeView: View {
    /// 是否為目前顯示的分頁；看不到時暫停 3D 島嶼與背景動畫
    var isActive: Bool = true
    /// 首頁與任務頁共用的任務資料（今日小目標用）
    var tasksViewModel: TasksViewModel
    /// 切換分頁（今日小目標、吉祥物對話泡泡）
    var onSelectTab: (AppTab) -> Void = { _ in }

    @Environment(SessionManager.self) private var session
    @Environment(IslandGrowthCoordinator.self) private var islandGrowth
    @Environment(IslandDecorationPlacementStore.self) private var decorationStore
    @Environment(\.colorScheme) private var colorScheme

    @State private var viewModel = HomeViewModel()
    #if DEBUG
    @State private var showTestSheet = false
    #endif

    private var isHatched: Bool {
        islandGrowth.isHatched || islandGrowth.pendingMerge != nil
    }

    private var growthProgress: IslandGrowthProgress {
        islandGrowth.growthProgress
    }

    private var isNight: Bool {
        viewModel.timeOfDay == .night || colorScheme == .dark
    }

    private var decorationInventory: IslandDecorationInventory {
        let unlocked = decorationStore.unlockedInventory(
            sessionCount: islandGrowth.scenerySessionCount,
            isHatched: isHatched,
            level: islandGrowth.level
        )
        return decorationStore.remainingInventory(unlocked: unlocked)
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        @Bindable var decorationStore = decorationStore

        ZStack {
            LinearGradient(
                colors: isNight
                    ? [Color(hex: 0x171932), Color(hex: 0x393865), Color(hex: 0x201E37)]
                    : [Color(hex: 0xDFE9FF), Color(hex: 0xDCE1FB), Color(hex: 0xEAE7FA)],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()
            .overlay {
                GeometryReader { proxy in
                    let height = proxy.size.height * 0.50
                    let diameter = min(48, proxy.size.width * 0.12, height * 0.18)
                    ZStack(alignment: .topLeading) {
                        Image(isNight ? "IslandSkyNight" : "IslandSkyDay")
                            .resizable()
                            .frame(width: proxy.size.width, height: height)
                            .mask(LinearGradient(
                                colors: [.clear, .black, .black, .black, .clear],
                                startPoint: .top, endPoint: .bottom
                            ))

                        // 天空隨版面伸展，日月則固定等寬高，避免在長螢幕上變形。
                        Image(isNight ? "IslandCrescent" : "IslandSun")
                            .resizable()
                            .interpolation(.none)
                            .scaledToFit()
                            .frame(width: diameter, height: diameter)
                            .shadow(color: Color(hex: 0xFFE59B).opacity(isNight ? 0.16 : 0.44),
                                    radius: diameter * 0.24)
                            .position(x: proxy.size.width * 0.20, y: height * 0.21)
                    }
                    .frame(width: proxy.size.width, height: height)
                    .offset(y: proxy.size.height * 0.21)
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }

            if isHatched && isActive {
                WeatherOverlayView(weather: viewModel.weather, timeOfDay: isNight ? .night : .day)
            }

            VStack(spacing: AppSpacing.m + 2) {
                headerRow
                    .environment(\.colorScheme, isNight ? .dark : .light)

                levelCard
                    .tutorialTarget(.homeLevel)
                    #if DEBUG
                    .onLongPressGesture {
                        showTestSheet = true
                    }
                    #endif

                EmotionIslandView(
                    isHatched: isHatched,
                    mascotMood: viewModel.mascotMood,
                    isPaused: !isActive
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .tutorialTarget(.homeIsland)
                .overlay(alignment: .topTrailing) {
                    if decorationStore.selectedKind == nil {
                        mascotBubble
                            .padding(.top, AppSpacing.s)
                            .transition(.opacity.combined(with: .scale(scale: 0.8, anchor: .bottomLeading)))
                    }
                }

                if decorationStore.selectedKind == nil {
                    todayStrip
                        .tutorialTarget(.homeToday)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                }

                if isHatched {
                    HomeDecorationInventoryBar(
                        inventory: decorationInventory,
                        selectedKind: $decorationStore.selectedKind,
                        isActive: isActive
                    )
                    .tutorialTarget(.homeDecorations)
                }
            }
            .padding(.horizontal, AppSpacing.page)
            .padding(.top, AppSpacing.s)
            .padding(.bottom, AppSpacing.s)
            .animation(AppMotion.standard, value: decorationStore.selectedKind)
        }
        #if DEBUG
        .sheet(isPresented: $showTestSheet) {
            testSheetContent
        }
        #endif
        .task {
            await viewModel.loadHomeProfile(userId: session.userId)
        }
        .onAppear {
            islandGrowth.playMergeAnimationIfNeeded()
            viewModel.mascotMood = islandGrowth.mascotMood
        }
        .onChange(of: isActive) { _, active in
            guard active else { return }
            islandGrowth.playMergeAnimationIfNeeded()
            // 聊完回來時更新連續天數
            Task { await viewModel.loadHomeProfile(userId: session.userId) }
        }
        .onChange(of: islandGrowth.mascotMood) { _, mood in
            viewModel.mascotMood = mood
        }
        .onChange(of: isHatched) { _, hatched in
            if !hatched {
                decorationStore.clearSelection()
            }
        }
        .onChange(of: islandGrowth.isMergeAnimationActive) { _, active in
            if active {
                decorationStore.clearSelection()
            }
        }
    }

    // MARK: - 標題列

    private var headerRow: some View {
        HStack(alignment: .bottom, spacing: AppSpacing.m) {
            VStack(alignment: .leading, spacing: 2) {
                Text(viewModel.greeting)
                    .font(AppFont.subheadline)
                    .foregroundStyle(IslandStyle.muted)
                Text(viewModel.islandTitle)
                    .font(AppFont.largeTitle)
                    .foregroundStyle(IslandStyle.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
            }

            Spacer(minLength: AppSpacing.s)

            HStack(spacing: 6) {
                Image(systemName: "flame.fill")
                    .foregroundStyle(Color(hex: 0xFB923C))
                Text("\(viewModel.streakDays) 天")
                    .font(AppFont.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(IslandStyle.ink)
            }
            .padding(.horizontal, 14)
            .frame(height: 36)
            .islandCard(radius: 18)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("連續 \(viewModel.streakDays) 天")
        }
    }

    // MARK: - 等級卡

    private var levelCard: some View {
        HStack(spacing: 12) {
            Image("IslandSprout")
                .resizable().scaledToFit()
                .frame(width: 48, height: 48)
                .accessibilityHidden(true)
            VStack(spacing: 6) {
                HStack {
                    Text("小島等級 \(growthProgress.level)").font(.subheadline.bold())
                    Spacer(minLength: 4)
                    Text("再 \(growthProgress.xpToNextLevel) XP 升級")
                        .foregroundStyle(IslandStyle.violet)
                }
                HStack(spacing: 2) {
                    ForEach(0..<10, id: \.self) { index in
                        GeometryReader { proxy in
                            let fill = min(1, max(0, growthProgress.fraction * 10 - Double(index)))
                            IslandStyle.lilac.overlay(alignment: .leading) {
                                IslandStyle.violet.frame(width: proxy.size.width * CGFloat(fill))
                            }
                        }
                    }
                }
                .frame(height: 8)
                .clipShape(RoundedRectangle(cornerRadius: 2))
                HStack {
                    Text("完成任務或統整對話可獲得 XP")
                        .foregroundStyle(IslandStyle.muted)
                    Spacer(minLength: 4)
                    Text("\(Int(growthProgress.fraction * 100))%")
                        .foregroundStyle(IslandStyle.violet)
                }
            }
            .font(.caption)
            .foregroundStyle(IslandStyle.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .islandCard()
        .accessibilityElement(children: .combine)
    }

    // MARK: - 吉祥物對話泡泡

    private var mascotBubble: some View {
        Button { onSelectTab(.chat) } label: {
            Text(bubbleText)
                .font(AppFont.footnote.weight(.medium))
                .foregroundStyle(IslandStyle.ink)
                .padding(.horizontal, AppSpacing.m)
                .padding(.vertical, AppSpacing.s)
                .background {
                    UnevenRoundedRectangle(topLeadingRadius: 16, bottomLeadingRadius: 4, bottomTrailingRadius: 16, topTrailingRadius: 16, style: .continuous)
                        .fill(IslandStyle.paper.opacity(0.94))
                }
                .frame(minHeight: AppSpacing.minTouch)
        }
        .buttonStyle(PressableButtonStyle(scale: 0.94))
        .accessibilityHint("前往聊天")
    }

    private var bubbleText: String {
        if !isHatched { return "陪我聊聊，我就會孵化喔" }
        return isNight ? "睡前想聊聊嗎？" : "今天過得怎麼樣？"
    }

    // MARK: - 今日小目標

    private var todayStrip: some View {
        let completion = tasksViewModel.dailyCompletion
        return HStack(spacing: AppSpacing.s) {
            todayTile(title: "心情打卡",
                      detail: tasksViewModel.hasCheckedInToday ? "已打卡" : "去打卡",
                      highlight: !tasksViewModel.hasCheckedInToday,
                      tab: .tasks) {
                Image((tasksViewModel.todayCheckinMood ?? .normal).ariaArtwork)
                    .resizable().scaledToFit()
                    .frame(width: 28, height: 28)
                    .accessibilityHidden(true)
            }
            todayTile(title: "每日任務",
                      detail: completion.total > 0 ? "\(completion.done) / \(completion.total) 完成" : "載入中",
                      highlight: false,
                      tab: .tasks) {
                ProgressRing(progress: Double(completion.done) / Double(max(completion.total, 1)), lineWidth: 4)
                    .frame(width: 26, height: 26)
            }
            todayTile(title: "上次統整",
                      detail: viewModel.lastSummaryText,
                      highlight: false,
                      tab: .history) {
                Image(systemName: "clock.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(IslandStyle.violet)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(IslandStyle.lilac))
            }
        }
    }

    private func todayTile<Icon: View>(
        title: String,
        detail: String,
        highlight: Bool,
        tab: AppTab,
        @ViewBuilder icon: () -> Icon
    ) -> some View {
        Button { onSelectTab(tab) } label: {
            VStack(alignment: .leading, spacing: AppSpacing.s) {
                icon()
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(AppFont.subheadline.weight(.semibold))
                        .foregroundStyle(IslandStyle.ink)
                    Text(detail)
                        .font(.caption.weight(highlight ? .semibold : .regular))
                        .foregroundStyle(highlight ? IslandStyle.violet : IslandStyle.muted)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(AppSpacing.m)
            .islandCard()
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle(scale: 0.96))
        .accessibilityElement(children: .combine)
    }

    #if DEBUG
    private var testSheetContent: some View {
        NavigationStack {
            VStack {
                HomeTestControlPanel(
                    isHatched: Binding(
                        get: { isHatched },
                        set: { _ in }
                    ),
                    weather: $viewModel.weather,
                    mascotMood: $viewModel.mascotMood,
                    timeOfDay: $viewModel.timeOfDay,
                    onSimulateIslandGrowth: {
                        islandGrowth.debugSimulateExpansion()
                    }
                )
                .padding()

                Spacer()
            }
            .navigationTitle("狀態預覽")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { showTestSheet = false }
                }
            }
        }
        .presentationDetents([.medium])
    }
    #endif
}

#Preview("首頁 — 未孵化") {
    HomeView(tasksViewModel: TasksViewModel())
        .environment(SessionManager())
        .environment(IslandGrowthCoordinator())
        .environment(IslandDecorationPlacementStore())
}

#Preview("首頁 — 已孵化雨天") {
    struct PreviewHatched: View {
        var body: some View {
            HomeView(tasksViewModel: TasksViewModel())
                .environment(SessionManager())
                .environment(IslandGrowthCoordinator())
                .environment(IslandDecorationPlacementStore())
        }
    }
    return PreviewHatched()
}
