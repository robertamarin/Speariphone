//
//  MetricBar.swift
//  Speariphone
//
//  A compact 5-segment sparkline used inside list rows to show at-a-glance
//  next-6-hours trend for a metric.
//

import SwiftUI

struct MetricBar: View {
    let values: [Double]           // any count, 5-12 is typical
    var tint: Color = Theme.Palette.brandTeal
    var height: CGFloat = 18

    var body: some View {
        let vs = values.isEmpty ? [0.3, 0.5, 0.7, 0.6, 0.8] : values
        let maxV = max(vs.max() ?? 1, 0.01)
        HStack(alignment: .bottom, spacing: 2) {
            ForEach(Array(vs.enumerated()), id: \.offset) { idx, v in
                let rel = CGFloat(v / maxV)
                RoundedRectangle(cornerRadius: 1.2, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [tint, tint.opacity(0.4)],
                            startPoint: .top, endPoint: .bottom)
                    )
                    .opacity(0.6 + Double(idx) * 0.04)
                    .frame(width: 3, height: max(2, height * rel))
            }
        }
        .frame(height: height)
    }
}
