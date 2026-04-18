//
//  TideChart.swift
//  Speariphone
//

import SwiftUI
import Charts

struct TideChart: View {
    let events: [TideEvent]

    private var interpolated: [TidePoint] {
        guard events.count >= 2 else { return [] }
        // Cosine interpolation between successive high/low events.
        var out: [TidePoint] = []
        for i in 0..<(events.count - 1) {
            let a = events[i], b = events[i + 1]
            let steps = 24
            for s in 0...steps {
                let t = Double(s) / Double(steps)
                let eased = (1 - cos(t * .pi)) / 2
                let h = a.heightFt + (b.heightFt - a.heightFt) * eased
                let time = a.time.addingTimeInterval(
                    b.time.timeIntervalSince(a.time) * t)
                out.append(.init(time: time, height: h))
            }
        }
        return out
    }

    struct TidePoint: Identifiable {
        var id: Date { time }
        let time: Date
        let height: Double
    }

    var body: some View {
        if interpolated.isEmpty {
            HStack {
                Image(systemName: "icloud.slash")
                Text("Tide predictions unavailable")
                    .font(Theme.label(11)).tracking(1.5)
            }
            .foregroundStyle(Theme.textTertiary)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            Chart {
                ForEach(interpolated) { p in
                    AreaMark(
                        x: .value("Time", p.time),
                        y: .value("Tide", p.height)
                    )
                    .foregroundStyle(
                        LinearGradient(colors: [Theme.brandAqua.opacity(0.55),
                                                Theme.brandAqua.opacity(0.05)],
                                       startPoint: .top, endPoint: .bottom)
                    )
                    LineMark(
                        x: .value("Time", p.time),
                        y: .value("Tide", p.height)
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(Theme.brandTeal)
                }

                RuleMark(x: .value("Now", Date()))
                    .foregroundStyle(Theme.coralAccent.opacity(0.9))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [3, 3]))

                ForEach(events) { e in
                    PointMark(
                        x: .value("Time", e.time),
                        y: .value("Tide", e.heightFt)
                    )
                    .foregroundStyle(e.type == .high ? Theme.brandTeal : Theme.brandAqua.opacity(0.7))
                    .symbolSize(40)
                    .annotation(position: .top, alignment: .center, spacing: 2) {
                        Text(e.type == .high ? "H" : "L")
                            .font(Theme.label(9)).tracking(0.5)
                            .foregroundStyle(Theme.textTertiary)
                    }
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .hour, count: 12)) { _ in
                    AxisGridLine().foregroundStyle(Color.white.opacity(0.06))
                    AxisValueLabel(format: .dateTime.hour())
                        .foregroundStyle(Theme.textTertiary)
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading) { _ in
                    AxisGridLine().foregroundStyle(Color.white.opacity(0.06))
                    AxisValueLabel().foregroundStyle(Theme.textTertiary)
                }
            }
        }
    }
}
