//
//  WhyNowCard.swift
//  Speariphone
//
//  Decomposes the fish probability and dive score into their contributing
//  components so the diver understands *why* the app made its call.
//

import SwiftUI

struct WhyNowCard: View {
    let site: DiveSite
    let conditions: SiteConditions?
    let forecastHour: ForecastHour?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.md) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Theme.Palette.brandTeal)
                Text("WHY NOW")
                    .font(Theme.Type.label(11)).tracking(2.5)
                    .foregroundStyle(Theme.Palette.textSecondary)
                Spacer()
                if let c = conditions {
                    Text("\(c.fishProbabilityPct)%")
                        .font(Theme.Type.numeric(18))
                        .foregroundStyle(Theme.Palette.brandTeal)
                }
            }

            if let c = conditions {
                VStack(spacing: 8) {
                    row("Water temp",
                        value: String(format: "%.0f°F", c.waterTempF),
                        weight: tempWeight(c.waterTempF))
                    row("Visibility",
                        value: "\(c.visibilityFt) ft",
                        weight: min(1, Double(c.visibilityFt) / Double(max(1, site.averageVisibilityFt))))
                    row("Swell + wind",
                        value: String(format: "%.1f ft · %.0f mph", c.swellHeightFt, c.windSpeedMph),
                        weight: max(0, 1 - (c.swellHeightFt / 8) - (c.windSpeedMph / 25)))
                    row("Time of day",
                        value: timeOfDayLabel(Date()),
                        weight: timeOfDayWeight(Date()))
                    row("Seasonality",
                        value: currentMonthShort(),
                        weight: seasonWeight())
                }
            } else {
                VStack(spacing: 8) {
                    ForEach(0..<4, id: \.self) { _ in
                        SkeletonBar(height: 28, corner: 10)
                    }
                }
            }
        }
        .padding(Theme.Space.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    private func row(_ label: String, value: String, weight: Double) -> some View {
        let w = max(0, min(1, weight))
        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label)
                    .font(Theme.Type.label(11)).tracking(1.5)
                    .foregroundStyle(Theme.Palette.textTertiary)
                Spacer()
                Text(value)
                    .font(Theme.Type.mono(12))
                    .foregroundStyle(Theme.Palette.textPrimary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.white.opacity(0.06))
                        .frame(height: 4)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(gradientFor(weight: w))
                        .frame(width: max(6, geo.size.width * w), height: 4)
                }
            }
            .frame(height: 4)
        }
    }

    private func gradientFor(weight: Double) -> LinearGradient {
        let color: Color = {
            switch weight {
            case 0.80...: return Theme.Palette.qualityEpic
            case 0.55..<0.80: return Theme.Palette.qualityGood
            case 0.35..<0.55: return Theme.Palette.qualityFair
            case 0.15..<0.35: return Theme.Palette.qualityPoor
            default: return Theme.Palette.qualityBlown
            }
        }()
        return LinearGradient(colors: [color, color.opacity(0.5)],
                              startPoint: .leading, endPoint: .trailing)
    }

    private func tempWeight(_ f: Double) -> Double {
        let (tMin, tMax, tPeak): (Double, Double, Double) = {
            switch site.region {
            case .northCoast, .sanFrancisco:
                return (48, 60, 54)
            case .centralCoast, .bigSur:
                return (50, 62, 57)
            case .southCentral, .losAngeles:
                return (56, 70, 64)
            case .orangeCounty, .sanDiego, .channelIslands:
                return (58, 72, 66)
            }
        }()
        if f < tMin || f > tMax { return 0.2 }
        let half = (tMax - tMin) / 2
        return max(0.2, 1 - abs(f - tPeak) / half)
    }

    private func timeOfDayLabel(_ date: Date) -> String {
        let h = Calendar.current.component(.hour, from: date)
        switch h {
        case 5...7, 17...19: return "Golden hour"
        case 8...9, 16, 20: return "Good light"
        case 10...15: return "Midday"
        default: return "Low light"
        }
    }

    private func timeOfDayWeight(_ date: Date) -> Double {
        let h = Calendar.current.component(.hour, from: date)
        switch h {
        case 5, 6, 7, 17, 18, 19: return 1.0
        case 4, 8, 9, 16, 20: return 0.8
        case 10, 11, 15: return 0.65
        case 12, 13, 14: return 0.55
        default: return 0.45
        }
    }

    private func currentMonthShort() -> String {
        let m = Calendar.current.component(.month, from: Date())
        return DateFormatter().shortMonthSymbols[m - 1]
    }

    private func seasonWeight() -> Double {
        let m = Calendar.current.component(.month, from: Date())
        return site.bestSeason.map(\.rawValue).contains(m) ? 1.0 : 0.55
    }
}
