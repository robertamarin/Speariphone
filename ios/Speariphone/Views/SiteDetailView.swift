//
//  SiteDetailView.swift
//  Speariphone
//

import SwiftUI
import MapKit

struct SiteDetailView: View {
    @EnvironmentObject var conditions: ConditionsStore
    @EnvironmentObject var favorites: FavoritesStore
    let site: DiveSite

    var body: some View {
        ZStack {
            Theme.backgroundGradient.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 18) {
                    heroHeader
                    qualitySection
                    conditionsGrid
                    FishProbabilityCard(site: site)
                    forecastChartSection
                    tideSection
                    mapSnippet
                    speciesAndHazards
                    aboutSection
                    Color.clear.frame(height: 32)
                }
                .padding(.horizontal, 16)
            }
            .refreshable { await conditions.refresh(site: site, force: true) }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(site.shortName)
                    .font(Theme.title(16))
                    .foregroundStyle(Theme.textPrimary)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    favorites.toggle(site)
                } label: {
                    Image(systemName: favorites.isFavorite(site) ? "heart.fill" : "heart")
                        .foregroundStyle(favorites.isFavorite(site) ? Theme.coralAccent : Theme.textSecondary)
                }
            }
        }
        .task {
            await conditions.refresh(site: site)
        }
    }

    // MARK: - Hero
    private var heroHeader: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(Theme.heroGradient)
                .frame(height: 190)
                .overlay(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(Theme.cardStroke, lineWidth: 1)
                )
                .overlay(
                    AnimatedWaves()
                        .opacity(0.35)
                        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                )

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    regionTag
                    difficultyTag
                    entryTag
                }
                Text(site.name)
                    .font(Theme.display(30))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(2)
                Text(site.summary)
                    .font(Theme.body(14))
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(3)
            }
            .padding(18)
        }
    }

    private var regionTag: some View {
        Text(site.region.rawValue.uppercased())
            .font(Theme.label(10)).tracking(2)
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background(
                Capsule().fill(Color(hex: site.region.color).opacity(0.3))
            )
            .overlay(Capsule().stroke(Color(hex: site.region.color), lineWidth: 1))
            .foregroundStyle(.white)
    }

    private var difficultyTag: some View {
        HStack(spacing: 4) {
            Image(systemName: site.difficulty.symbol)
            Text(site.difficulty.rawValue.uppercased())
        }
        .font(Theme.label(10)).tracking(1.5)
        .padding(.horizontal, 10).padding(.vertical, 5)
        .background(Capsule().fill(Color.white.opacity(0.08)))
        .overlay(Capsule().stroke(Color.white.opacity(0.15), lineWidth: 1))
        .foregroundStyle(Theme.textPrimary)
    }

    private var entryTag: some View {
        Text(site.entryType.rawValue.uppercased())
            .font(Theme.label(10)).tracking(1.5)
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background(Capsule().fill(Color.white.opacity(0.08)))
            .overlay(Capsule().stroke(Color.white.opacity(0.15), lineWidth: 1))
            .foregroundStyle(Theme.textPrimary)
    }

    // MARK: - Quality
    private var qualitySection: some View {
        let c = conditions.conditions(for: site)
        let q = c?.quality ?? .fair
        return HStack(alignment: .center, spacing: 16) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.1), lineWidth: 8)
                Circle()
                    .trim(from: 0, to: CGFloat(c?.divingScore ?? 0))
                    .stroke(
                        Theme.qualityGradient(q),
                        style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.easeOut(duration: 0.8), value: c?.divingScore)
                VStack(spacing: 2) {
                    Text("\(c?.divingScorePct ?? 0)")
                        .font(.system(size: 30, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                    Text("DIVE SCORE")
                        .font(Theme.label(9)).tracking(2)
                        .foregroundStyle(Theme.textTertiary)
                }
            }
            .frame(width: 108, height: 108)

            VStack(alignment: .leading, spacing: 6) {
                Text(q.rawValue.uppercased())
                    .font(Theme.title(20))
                    .foregroundStyle(Color(hex: q.hex))
                Text(q.description)
                    .font(Theme.body(14))
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(3)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Theme.cardGradient)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Theme.cardStroke, lineWidth: 1)
        )
    }

    // MARK: - Conditions grid
    private var conditionsGrid: some View {
        let c = conditions.conditions(for: site)
        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 12),
                                   GridItem(.flexible(), spacing: 12)],
                         spacing: 12) {
            ConditionTile(icon: "eye.fill", label: "Visibility",
                          value: c.map { "\($0.visibilityFt)" } ?? "—",
                          unit: "ft")
            ConditionTile(icon: "thermometer.medium", label: "Water Temp",
                          value: c.map { String(format: "%.0f", $0.waterTempF) } ?? "—",
                          unit: "°F")
            ConditionTile(icon: "water.waves", label: "Swell",
                          value: c.map { String(format: "%.1f", $0.swellHeightFt) } ?? "—",
                          unit: "ft")
            ConditionTile(icon: "timer", label: "Period",
                          value: c.map { String(format: "%.0f", $0.swellPeriodSec) } ?? "—",
                          unit: "s")
            ConditionTile(icon: "wind", label: "Wind",
                          value: c.map { String(format: "%.0f", $0.windSpeedMph) } ?? "—",
                          unit: "mph")
            ConditionTile(icon: "cloud.sun.fill", label: "Air",
                          value: c.map { String(format: "%.0f", $0.airTempF) } ?? "—",
                          unit: "°F")
        }
    }

    // MARK: - Forecast chart
    private var forecastChartSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("7-DAY FORECAST", icon: "chart.xyaxis.line")
            ForecastChart(hours: conditions.forecast(for: site))
                .frame(height: 180)
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(Theme.cardGradient)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Theme.cardStroke, lineWidth: 1)
                )
        }
    }

    // MARK: - Tides
    private var tideSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("TIDES (72 HR)", icon: "arrow.up.arrow.down.circle.fill")
            TideChart(events: conditions.tides(for: site))
                .frame(height: 120)
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(Theme.cardGradient)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Theme.cardStroke, lineWidth: 1)
                )
        }
    }

    // MARK: - Map
    private var mapSnippet: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("LOCATION", icon: "mappin.and.ellipse")
            Map(initialPosition: .region(
                MKCoordinateRegion(center: site.coordinate,
                                   span: MKCoordinateSpan(latitudeDelta: 0.12, longitudeDelta: 0.12))
            )) {
                Marker(site.shortName, coordinate: site.coordinate)
                    .tint(Color(hex: site.region.color))
            }
            .mapStyle(.hybrid(elevation: .realistic))
            .frame(height: 180)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(Theme.cardStroke, lineWidth: 1)
            )
            Button {
                openInMaps()
            } label: {
                Label("Open in Apple Maps", systemImage: "arrow.up.right.square.fill")
                    .font(Theme.label(12)).tracking(1.5)
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(Capsule().fill(Color.white.opacity(0.08)))
                    .overlay(Capsule().stroke(Theme.brandTeal.opacity(0.5), lineWidth: 1))
                    .foregroundStyle(Theme.brandTeal)
            }
            .buttonStyle(.plain)
        }
    }

    private func openInMaps() {
        let placemark = MKPlacemark(coordinate: site.coordinate)
        let item = MKMapItem(placemark: placemark)
        item.name = site.name
        item.openInMaps(launchOptions: [MKLaunchOptionsMapTypeKey: MKMapType.hybrid.rawValue])
    }

    // MARK: - Species & Hazards
    private var speciesAndHazards: some View {
        VStack(spacing: 14) {
            tagCluster(title: "TARGET SPECIES",
                       icon: "fish.fill",
                       tint: Theme.brandTeal,
                       items: site.targetSpecies)
            tagCluster(title: "KNOWN HAZARDS",
                       icon: "exclamationmark.triangle.fill",
                       tint: Theme.coralAccent,
                       items: site.hazards)
        }
    }

    private func tagCluster(title: String, icon: String, tint: Color, items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader(title, icon: icon)
            FlowLayout(spacing: 8) {
                ForEach(items, id: \.self) { item in
                    Text(item)
                        .font(Theme.label(11)).tracking(0.5)
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(
                            Capsule().fill(tint.opacity(0.1))
                        )
                        .overlay(Capsule().stroke(tint.opacity(0.4), lineWidth: 1))
                        .foregroundStyle(tint)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Theme.cardGradient)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(Theme.cardStroke, lineWidth: 1)
            )
        }
    }

    // MARK: - About
    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("SITE INFO", icon: "info.circle.fill")
            VStack(alignment: .leading, spacing: 12) {
                infoRow("Max Depth", value: "\(site.maxDepthFt) ft")
                infoRow("Avg Visibility", value: "\(site.averageVisibilityFt) ft")
                infoRow("Best Season", value: site.bestSeason.map(\.short).joined(separator: ", "))
                infoRow("Entry", value: site.entryType.rawValue)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Theme.cardGradient)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(Theme.cardStroke, lineWidth: 1)
            )
        }
    }

    private func infoRow(_ label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(Theme.label(11)).tracking(1.5)
                .foregroundStyle(Theme.textTertiary)
            Spacer()
            Text(value)
                .font(Theme.body(14))
                .foregroundStyle(Theme.textPrimary)
        }
    }

    // MARK: - Helpers
    private func sectionHeader(_ title: String, icon: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Theme.brandTeal)
            Text(title)
                .font(Theme.label(11)).tracking(2.5)
                .foregroundStyle(Theme.textSecondary)
            Spacer()
        }
    }
}
