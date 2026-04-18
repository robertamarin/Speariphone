//
//  DiveScoreGauge.swift
//  Speariphone
//
//  Bespoke "dive computer" style gauge. A ring of ticks, a gradient arc
//  that fills to the score, a breathing halo sized to the quality, and
//  a numeric core that counts up on reveal.
//

import SwiftUI

struct DiveScoreGauge: View {
    let score: Double            // 0...1
    let quality: DiveQuality
    var size: CGFloat = 220
    var loading: Bool = false

    @State private var animatedScore: Double = 0
    @State private var breathe: Bool = false

    private let totalTicks = 48
    // 280° sweep (ring opens downward)
    private let startAngle: Double = 130
    private let endAngle: Double = 50
    private var sweep: Double { 360 - (endAngle - startAngle + 360).truncatingRemainder(dividingBy: 360) }
    // The arc we draw from 0 -> score covers this sweep in degrees.
    private var activeSweep: Double { 280 }

    var body: some View {
        ZStack {
            // Outer breathing halo
            Circle()
                .fill(Theme.qualityGlow(quality))
                .frame(width: size * 1.35, height: size * 1.35)
                .scaleEffect(breathe ? 1.06 : 0.94)
                .opacity(breathe ? 0.9 : 0.6)
                .blur(radius: 18)
                .animation(
                    .easeInOut(duration: 2.6).repeatForever(autoreverses: true),
                    value: breathe)
                .onAppear { breathe = true }

            // Tick ring (fixed lamps)
            TickRing(count: totalTicks, sweep: activeSweep)
                .stroke(Color.white.opacity(0.08),
                        style: StrokeStyle(lineWidth: 2, lineCap: .round))
                .frame(width: size, height: size)

            // Active ticks that reflect the score
            TickRing(count: totalTicks,
                     sweep: activeSweep,
                     active: Int((Double(totalTicks) * animatedScore).rounded()))
                .stroke(Theme.qualityColor(quality),
                        style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                .frame(width: size, height: size)
                .shadow(color: Theme.qualityColor(quality).opacity(0.7),
                        radius: 6, y: 0)

            // Smooth arc behind the digits
            Circle()
                .trim(from: 0, to: CGFloat(animatedScore) * 280.0/360.0)
                .stroke(Theme.qualityGradient(quality),
                        style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .rotationEffect(.degrees(130))
                .frame(width: size - 26, height: size - 26)
                .opacity(0.15)

            // Core
            VStack(spacing: 2) {
                Text("DIVE SCORE")
                    .font(Theme.Type.label(9))
                    .tracking(3)
                    .foregroundStyle(Theme.Palette.textTertiary)

                if loading {
                    SkeletonBar(width: 80, height: 44, corner: 10)
                        .padding(.vertical, 6)
                } else {
                    CountUpText(
                        value: animatedScore * 100,
                        font: Theme.Type.numeric(size * 0.33),
                        color: Theme.Palette.textPrimary
                    )
                }

                Text(quality.rawValue.uppercased())
                    .font(Theme.Type.label(10))
                    .tracking(3)
                    .foregroundStyle(Theme.qualityColor(quality))
            }
        }
        .frame(width: size, height: size)
        .onAppear {
            animatedScore = 0
            withAnimation(.easeOut(duration: 1.2)) {
                animatedScore = score
            }
        }
        .onChange(of: score) { _, newValue in
            withAnimation(.easeOut(duration: 0.9)) {
                animatedScore = newValue
            }
        }
    }
}

/// A shape that draws `count` tick marks distributed across the given sweep.
/// If `active` is set, only the first `active` ticks are drawn.
private struct TickRing: Shape {
    let count: Int
    let sweep: Double
    var active: Int? = nil

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let cx = rect.midX
        let cy = rect.midY
        let outer = min(rect.width, rect.height) / 2
        let inner = outer - 10

        let limit = min(active ?? count, count)
        // Start at the bottom-left, sweep clockwise.
        let startDeg: Double = 130
        for i in 0..<limit {
            let t = Double(i) / Double(count - 1)
            let deg = startDeg + t * sweep
            let rad = deg * .pi / 180
            let p1 = CGPoint(x: cx + cos(rad) * inner, y: cy + sin(rad) * inner)
            let p2 = CGPoint(x: cx + cos(rad) * outer, y: cy + sin(rad) * outer)
            p.move(to: p1)
            p.addLine(to: p2)
        }
        return p
    }
}
