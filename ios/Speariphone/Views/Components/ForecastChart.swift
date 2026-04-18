//
//  ForecastChart.swift
//  Speariphone
//

import SwiftUI
import Charts

struct ForecastChart: View {
    let hours: [ForecastHour]
    @State private var metric: Metric = .diveScore

    enum Metric: String, CaseIterable, Identifiable {
        case diveScore = "Dive"
        case swell = "Swell"
        case wind = "Wind"
        case viz = "Viz"
        var id: String { rawValue }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Picker("Metric", selection: $metric) {
                ForEach(Metric.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)

            if hours.isEmpty {
                emptyChart
            } else {
                chart
            }
        }
    }

    private var emptyChart: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.03))
            Text("Loading forecast…")
                .font(Theme.label(11)).tracking(1.5)
                .foregroundStyle(Theme.textTertiary)
        }
    }

    private var chart: some View {
        Chart {
            ForEach(hours.prefix(168)) { h in
                AreaMark(
                    x: .value("Time", h.time),
                    y: .value(metric.rawValue, value(for: h))
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(
                    LinearGradient(colors: [Theme.brandTeal.opacity(0.55),
                                            Theme.brandTeal.opacity(0.02)],
                                   startPoint: .top, endPoint: .bottom)
                )
                LineMark(
                    x: .value("Time", h.time),
                    y: .value(metric.rawValue, value(for: h))
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(Theme.brandTeal)
                .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
            }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day)) { v in
                AxisGridLine().foregroundStyle(Color.white.opacity(0.06))
                AxisValueLabel(format: .dateTime.weekday(.short))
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

    private func value(for h: ForecastHour) -> Double {
        switch metric {
        case .diveScore: return h.divingScore * 100
        case .swell:     return h.swellHeightFt
        case .wind:      return h.windSpeedMph
        case .viz:       return Double(h.visibilityFt)
        }
    }
}
