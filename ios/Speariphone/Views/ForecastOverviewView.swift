//
//  ForecastOverviewView.swift
//  Speariphone
//

import SwiftUI

struct ForecastOverviewView: View {
    @EnvironmentObject var conditions: ConditionsStore

    var rankedSites: [(DiveSite, SiteConditions)] {
        DiveSites.all
            .compactMap { s in conditions.conditions(for: s).map { (s, $0) } }
            .sorted { $0.1.divingScore > $1.1.divingScore }
    }

    var bestWindows: [BestWindow] {
        var out: [BestWindow] = []
        for site in DiveSites.all.prefix(33) {
            let hours = conditions.forecast(for: site)
            guard let peak = hours.max(by: { $0.divingScore < $1.divingScore }) else { continue }
            out.append(BestWindow(site: site, hour: peak))
        }
        return out.sorted { $0.hour.divingScore > $1.hour.divingScore }.prefix(8).map { $0 }
    }

    struct BestWindow: Identifiable {
        var id: String { site.id + hour.time.description }
        let site: DiveSite
        let hour: ForecastHour
    }

    var body: some View {
        ZStack {
            Theme.backgroundGradient.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    bestNowSection
                    bestWindowSection
                    Color.clear.frame(height: 40)
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
            }
            .refreshable { await conditions.refreshAll(force: true) }
        }
        .navigationTitle("Forecast")
        .navigationBarTitleDisplayMode(.large)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("WHERE TO GO, WHEN TO GO")
                .font(Theme.label()).tracking(3)
                .foregroundStyle(Theme.brandTeal)
            Text("Your next dive window")
                .font(Theme.display(28))
                .foregroundStyle(Theme.textPrimary)
            Text("We rank every one of the 33 sites by live ocean data and predicted fish activity.")
                .font(Theme.body(14))
                .foregroundStyle(Theme.textSecondary)
        }
    }

    private var bestNowSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .foregroundStyle(Theme.brandTeal)
                Text("FIRING RIGHT NOW")
                    .font(Theme.label(11)).tracking(2.5)
                    .foregroundStyle(Theme.textSecondary)
            }
            ForEach(rankedSites.prefix(5), id: \.0.id) { pair in
                NavigationLink(value: pair.0) {
                    SiteRowCard(site: pair.0)
                }
                .buttonStyle(.plain)
            }
        }
        .navigationDestination(for: DiveSite.self) { site in
            SiteDetailView(site: site)
        }
    }

    private var bestWindowSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "clock.badge.checkmark.fill")
                    .foregroundStyle(Theme.brandTeal)
                Text("BEST WINDOW THIS WEEK")
                    .font(Theme.label(11)).tracking(2.5)
                    .foregroundStyle(Theme.textSecondary)
            }
            ForEach(bestWindows) { w in
                NavigationLink(value: w.site) {
                    windowRow(w)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func quality(for score: Double) -> DiveQuality {
        switch score {
        case 0.80...: return .epic
        case 0.60..<0.80: return .good
        case 0.40..<0.60: return .fair
        case 0.20..<0.40: return .poor
        default: return .blownOut
        }
    }

    private func windowRow(_ w: BestWindow) -> some View {
        HStack(spacing: 14) {
            VStack(alignment: .center, spacing: 2) {
                Text(w.hour.time, format: .dateTime.weekday(.abbreviated))
                    .font(Theme.label(10)).tracking(1.5)
                    .foregroundStyle(Theme.textTertiary)
                Text(w.hour.time, format: .dateTime.hour())
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
            }
            .frame(width: 60)

            VStack(alignment: .leading, spacing: 4) {
                Text(w.site.name)
                    .font(Theme.title(15))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                Text(w.site.region.rawValue.uppercased())
                    .font(Theme.label(10)).tracking(1.5)
                    .foregroundStyle(Theme.textTertiary)
            }

            Spacer()

            VStack(spacing: 2) {
                Text("\(Int((w.hour.divingScore * 100).rounded()))")
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                Text("SCORE")
                    .font(Theme.label(9)).tracking(1.5)
                    .foregroundStyle(.white.opacity(0.9))
            }
            .padding(.horizontal, 10).padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Theme.qualityGradient(quality(for: w.hour.divingScore)))
            )
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Theme.cardGradient)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Theme.cardStroke, lineWidth: 1)
        )
    }
}
