#!/bin/bash
set -eu
# Runs in a throwaway checkout only. The actual app sources in Git stay intact.
test "$GITHUB_ACTIONS" = true
cp .github/simulator/PreviewApp.swift Come_Talk/App/Come_TalkApp.swift
cat >> Come_Talk/Scene3D/Growth/IslandGrowthCoordinator.swift <<'SWIFT'

extension IslandGrowthCoordinator {
    static func previewIsland() -> IslandGrowthCoordinator {
        let value = IslandGrowthCoordinator()
        value.committedSessionCount = 1
        value.displayBlocks = IslandLayoutBuilder.blocks(forSessionCount: 1)
        value.xp = 530
        return value
    }
}
SWIFT
cat >> Come_Talk/UI/Screens/Tasks/TasksViewModel.swift <<'SWIFT'

extension TasksViewModel {
    static func previewTasks() -> TasksViewModel {
        let value = TasksViewModel()
        value.isLoading = false
        value.definitions = [
            TaskDefinition(preview: "心情打卡", metric: .checkin, index: 0),
            TaskDefinition(preview: "完成一次對話統整", metric: .summary, index: 1)
        ]
        return value
    }

    func previewMood(_ mood: MascotMood) {
        todayCheckinMood = mood
    }
}
SWIFT
cat >> Come_Talk/Cloud/Models/TaskModels.swift <<'SWIFT'

extension TaskDefinition {
    init(preview title: String, metric: TaskMetric, index: Int) {
        self.title = title
        self.metric = metric
        id = "preview-\(index)"
        type = .daily
        rewardXP = 10
        isActive = true
        order = index
        goal = 1
    }
}
SWIFT
# Keep the existing button and selected-state rendering, with an in-memory tap.
python3 - <<'PY'
from pathlib import Path
p = Path('Come_Talk/UI/Screens/Tasks/TasksView.swift')
s = p.read_text()
start = s.index('            guard let userId', s.index('private func moodButton'))
end = s.index('        } label:', start)
p.write_text(s[:start] + '            viewModel.previewMood(mood)\n' + s[end:])
PY

# Preview-only sample summaries. The production week still comes from Firestore.
cat >> Come_Talk/UI/Screens/History/HistoryViewModel.swift <<'SWIFT'

extension HistoryViewModel {
    static func previewHistory() -> HistoryViewModel {
        let value = HistoryViewModel()
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let moods: [MascotMood?] = [.normal, nil, .sad, .angry, nil, .happy, nil]
        value.weekMoods = moods.enumerated().compactMap { index, mood in
            guard let date = calendar.date(byAdding: .day, value: index - 6, to: today) else { return nil }
            return DayMood(date: date, mood: mood, hasSession: mood != nil || index == 1)
        }
        value.previewFilter(nil)
        return value
    }

    func previewFilter(_ filter: MascotMood?) {
        moodFilter = filter
        sessions = weekMoods.reversed().compactMap { day in
            guard day.hasSession, filter == nil || day.mood == filter else { return nil }
            return ChatHistorySession(savedAt: day.date, summary: "離線示範統整", mood: day.mood)
        }
    }
}
SWIFT
python3 - <<'PY'
from pathlib import Path
p = Path('Come_Talk/UI/Screens/History/HistoryView.swift')
s = p.read_text().replace('var viewModel = HistoryViewModel()', 'var viewModel = HistoryViewModel.previewHistory()')
old = 'guard let userId = session.userId else { return }\n            Task { await viewModel.setMoodFilter(mood, userId: userId) }'
assert old in s
p.write_text(s.replace(old, 'viewModel.previewFilter(mood)'))
PY
