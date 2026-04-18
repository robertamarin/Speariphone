//
//  WaveVisualizer.swift
//  Speariphone
//
//  Live water surface: three overlapping sine waves whose amplitude,
//  frequency and speed reflect the current swell height and period.
//

import SwiftUI

struct WaveVisualizer: View {
    let swellHeightFt: Double   // scales amplitude
    let periodSec: Double       // scales wavelength / speed
    var tint: Color = Theme.Palette.brandTeal

    var body: some View {
        TimelineView(.animation) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                let w = size.width
                let h = size.height

                // Amplitude normalized, capped so huge swell doesn't blow past the box.
                let amp = min(22, 2 + swellHeightFt * 3.4)
                // Wavelength scales with period; shorter period = choppier.
                let waveLen = max(140, periodSec * 22)
                let speed = 0.35 + (20.0 / max(4, periodSec))

                for layer in 0..<3 {
                    var path = Path()
                    let layerOffset = CGFloat(layer) * 8
                    let phase = t * speed + Double(layer) * 0.9
                    let baseY = h * 0.58 + layerOffset

                    path.move(to: CGPoint(x: 0, y: baseY))
                    for x in stride(from: CGFloat(0), through: w, by: 4) {
                        let rel = Double(x) / waveLen
                        let y = baseY
                              + sin(rel * .pi * 2 + phase) * amp
                              + sin(rel * .pi * 4.3 + phase * 1.3) * (amp * 0.25)
                        path.addLine(to: CGPoint(x: x, y: y))
                    }
                    path.addLine(to: CGPoint(x: w, y: h))
                    path.addLine(to: CGPoint(x: 0, y: h))
                    path.closeSubpath()

                    let stops: [Gradient.Stop] = [
                        .init(color: tint.opacity(0.22 - Double(layer) * 0.05), location: 0),
                        .init(color: tint.opacity(0.0), location: 1),
                    ]
                    let grad = Gradient(stops: stops)
                    context.fill(path,
                                 with: .linearGradient(grad,
                                                       startPoint: .init(x: w/2, y: baseY),
                                                       endPoint: .init(x: w/2, y: h)))

                    // Crest highlight
                    var line = Path()
                    line.move(to: CGPoint(x: 0, y: baseY))
                    for x in stride(from: CGFloat(0), through: w, by: 4) {
                        let rel = Double(x) / waveLen
                        let y = baseY
                              + sin(rel * .pi * 2 + phase) * amp
                              + sin(rel * .pi * 4.3 + phase * 1.3) * (amp * 0.25)
                        line.addLine(to: CGPoint(x: x, y: y))
                    }
                    context.stroke(line,
                                   with: .color(tint.opacity(0.35 - Double(layer) * 0.1)),
                                   lineWidth: 1.1)
                }
            }
        }
    }
}
