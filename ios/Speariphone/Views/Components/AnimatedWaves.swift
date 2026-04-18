//
//  AnimatedWaves.swift
//  Speariphone
//
//  Subtle animated caustics for hero headers.
//

import SwiftUI

struct AnimatedWaves: View {
    @State private var phase: CGFloat = 0

    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                let w = size.width, h = size.height
                for i in 0..<3 {
                    var path = Path()
                    let offset = CGFloat(i) * 30
                    let phase = CGFloat(t).truncatingRemainder(dividingBy: 10) + CGFloat(i)
                    path.move(to: CGPoint(x: 0, y: h * 0.55 + offset))
                    for x in stride(from: 0, through: w, by: 6) {
                        let rel = x / w
                        let y = h * 0.55 + offset
                              + sin(rel * .pi * 3 + phase) * 12
                              + sin(rel * .pi * 7 + phase * 1.4) * 5
                        path.addLine(to: CGPoint(x: x, y: y))
                    }
                    path.addLine(to: CGPoint(x: w, y: h))
                    path.addLine(to: CGPoint(x: 0, y: h))
                    path.closeSubpath()
                    let opacity = 0.05 + Double(i) * 0.04
                    ctx.fill(path, with: .color(Color(hex: "#22d3ee").opacity(opacity)))
                }
            }
        }
    }
}
