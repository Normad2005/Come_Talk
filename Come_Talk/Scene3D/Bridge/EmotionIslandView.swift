//
//  EmotionIslandView.swift
//  Come_Talk
//
//  情緒動態島核心區域 — SceneKit 3D 空島、蛋、吉祥物。
//

import SwiftUI

/// 情緒動態島 — 首頁中央主視覺（SceneKit）
struct EmotionIslandView: View {
    @Environment(IslandGrowthCoordinator.self) private var islandGrowth
    @Environment(IslandDecorationPlacementStore.self) private var decorationStore

    let isHatched: Bool
    let mascotMood: MascotMood
    /// 首頁不在畫面上時暫停 3D 渲染
    var isPaused: Bool = false

    private var unlockedInventory: IslandDecorationInventory {
        decorationStore.unlockedInventory(
            sessionCount: islandGrowth.scenerySessionCount,
            isHatched: isHatched,
            level: islandGrowth.level
        )
    }

    private var placementCandidates: Set<VoxelCoord> {
        guard decorationStore.selectedKind != nil,
              !islandGrowth.isMergeAnimationActive,
              isHatched else { return [] }
        return decorationStore.validPlacementCoords(in: islandGrowth.displayBlocks)
    }

    var body: some View {
        IslandSceneView(
            isHatched: isHatched,
            mascotMood: mascotMood,
            displayBlocks: islandGrowth.displayBlocks,
            existingBlocks: islandGrowth.existingBlocksForDisplay,
            scenerySessionCount: islandGrowth.scenerySessionCount,
            mergePhase: islandGrowth.mergePhase,
            satelliteBlocks: islandGrowth.satelliteBlocks,
            highlightBlocks: islandGrowth.highlightBlocks,
            isMergeAnimationActive: islandGrowth.isMergeAnimationActive,
            placements: decorationStore.placements,
            placementCandidateBlocks: placementCandidates,
            allowsUserInteraction: true,
            allowsBlockTaps: isHatched && !islandGrowth.isMergeAnimationActive,
            isPaused: isPaused,
            onTapBlock: handleTap(at:),
            onLongPressBlock: handleLongPress(at:)
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .bottom) {
            islandFloatingShadow
        }
    }

    private func handleTap(at coord: VoxelCoord) {
        guard isHatched, !islandGrowth.isMergeAnimationActive else { return }

        if decorationStore.selectedKind != nil {
            decorationStore.placeSelected(
                at: coord,
                blocks: islandGrowth.displayBlocks,
                unlocked: unlockedInventory,
                sessionCount: islandGrowth.scenerySessionCount,
                level: islandGrowth.level
            )
        } else {
            decorationStore.pickUp(at: coord)
        }
    }

    private func handleLongPress(at coord: VoxelCoord) {
        guard isHatched, !islandGrowth.isMergeAnimationActive else { return }
        decorationStore.rotateClockwise(at: coord)
    }

    /// 2D 橢圓投影 — 強化懸浮感（與 3D 場景陰影互補）
    private var islandFloatingShadow: some View {
        Ellipse()
            .fill(Color(light: 0x554582, dark: 0x121029).opacity(0.17))
            .frame(width: 114, height: 14)
            .blur(radius: 7)
            .offset(y: -26)
            .allowsHitTesting(false)
    }
}

#Preview("未孵化") {
    EmotionIslandView(isHatched: false, mascotMood: .normal)
        .environment(IslandGrowthCoordinator())
        .environment(IslandDecorationPlacementStore())
        .frame(height: 360)
        .background(AppTheme.surface)
}

#Preview("已孵化") {
    EmotionIslandView(isHatched: true, mascotMood: .sad)
        .environment(IslandGrowthCoordinator())
        .environment(IslandDecorationPlacementStore())
        .frame(height: 360)
        .background(AppTheme.surface)
}
