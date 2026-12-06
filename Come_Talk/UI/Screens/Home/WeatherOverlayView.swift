//
//  WeatherOverlayView.swift
//  Come_Talk
//
//  前端元件：孵化後依 weather 疊加的天氣視覺效果。
//

import SwiftUI

/// 天氣覆蓋層 — 僅在 isHatched == true 時顯示於島嶼上方
struct WeatherOverlayView: View {
    let weather: WeatherType
    let timeOfDay: TimeOfDay

    var body: some View {
        ZStack {
            switch weather {
            case .rainy:
                RainOverlayView()
                // 雨天額外暗色漸層覆蓋
                LinearGradient(
                    colors: [
                        Color.black.opacity(timeOfDay == .night ? 0.35 : 0.12),
                        Color(hex: 0x9FC6FF).opacity(0.15)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .allowsHitTesting(false)

            case .cloudy:
                CloudOverlayView()
                Color.black.opacity(timeOfDay == .night ? 0.2 : 0.06)
                    .allowsHitTesting(false)

            case .sunny:
                // 光暈跟著天空中的太陽，不再從螢幕右上角打光。
                EmptyView()
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .animation(.easeInOut(duration: 0.8), value: weather)
    }
}

// MARK: - 雨滴動畫

/// 簡易雨滴粒子效果
private struct RainOverlayView: View {
    private let dropCount = 50

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                for index in 0..<dropCount {
                    let seed = CGFloat(index)
                    let x = (seed * 37).truncatingRemainder(dividingBy: size.width)
                    let speed = 120 + (index % 5) * 30
                    let y = CGFloat(
                        (time * Double(speed) + Double(seed * 20))
                            .truncatingRemainder(dividingBy: Double(size.height + 40))
                    ) - 20

                    var path = Path()
                    path.move(to: CGPoint(x: x, y: y))
                    path.addLine(to: CGPoint(x: x - 2, y: y + 12))

                    context.stroke(
                        path,
                        with: .color(.white.opacity(0.35)),
                        lineWidth: 1.2
                    )
                }
            }
        }
    }
}

// MARK: - 雲層

/// 半透明雲朵飄動
private struct CloudOverlayView: View {
    @State private var drift: CGFloat = 0

    var body: some View {
        ZStack {
            cloudBlob(offset: CGSize(width: -60 + drift, height: -180), scale: 1.2)
            cloudBlob(offset: CGSize(width: 80 - drift * 0.5, height: -100), scale: 0.9)
            cloudBlob(offset: CGSize(width: -20 + drift * 0.3, height: 60), scale: 1.0)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 8).repeatForever(autoreverses: true)) {
                drift = 30
            }
        }
    }

    private func cloudBlob(offset: CGSize, scale: CGFloat) -> some View {
        ZStack {
            Circle().fill(.white.opacity(0.35)).frame(width: 80 * scale, height: 80 * scale)
            Circle().fill(.white.opacity(0.3)).frame(width: 60 * scale, height: 60 * scale)
                .offset(x: 40 * scale, y: 10)
            Circle().fill(.white.opacity(0.28)).frame(width: 70 * scale, height: 70 * scale)
                .offset(x: -35 * scale, y: 15)
        }
        .blur(radius: 8)
        .offset(offset)
    }
}

#Preview {
    ZStack {
        Color.blue
        WeatherOverlayView(weather: .rainy, timeOfDay: .day)
    }
}
