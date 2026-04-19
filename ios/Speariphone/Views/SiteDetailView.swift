//
//  SiteDetailView.swift
//  Speariphone
//
//  The deep-dive on a single site. Parallax hero, bespoke dive-score gauge,
//  live wave visualizer tinted to quality, score decomposition, forecast
//  chart, tide chart, map snippet, species and hazards.
//

import SwiftUI
import MapKit

struct SiteDetailView: View {
    @EnvironmentObject var conditions: ConditionsStore
    @EnvironmentObject var favorites: FavoritesStore
    let site: DiveSite

    @State private var scrollY: CGFloat = 0

    private var current: SiteConditions? { conditions.conditions(for: site) }
    private var forecast: [ForecastHour] { conditions.forecast(for: site) }
    private var tides: [TideEvent] { conditions.tides(for: site) }
    private var isLoading: Bool { conditions.isLoading(site) && current == nil }
    private var quality: DiveQuality { current?.quality ?? .fair }

    var body: some View {
        ZStack {
            Theme.backgroundGradient.ignoresSafeArea()

            // Ambient mood tint driven by quality color.
            RadialGradient(
                colors: [Theme.qualityColor(quality).opacity(0.18), .clear],
                center: .top, startRadius: 20, endRadius: 520)
                .ignoresSafeArea()
                .allowsHitTesting(false)

            ScrollView {
                // Scroll tracker (for parallax)
                GeometryReader { proxy in
                    Color.clear.preference(
                        key: ScrollOffsetKey.self,
                        value: proxy.frame(in: .named("detailScroll")).minY)
                }
                .frame(height: 0)

                VStack(spacing: Theme.Space.xl) {
                    parallaxHero
                    gaugeSection
                    conditionsGrid
                    sourcesSection
                    WhyNowCard(site: site,
                               conditions: current,
                               forecastHour: forecast.first)
                    forecastSection
                    tideSectionView
                    camerasSection
                    mapSection
                    speciesSection
                    hazardsSection
                    aboutSection
                    Color.clear.frame(height: Theme.Space.huge)
                }
                .padding(.horizontal, Theme.Space.lg)
            }
            .coordinateSpace(name: "detailScroll")
            .onPreferenceChange(ScrollOffsetKey.self) { scrollY = $0 }
            .refreshable {
                Haptics.soft()
                await conditions.refresh(site: site, force: true)
                Haptics.success()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 0) {
                    Text(site.shortName)
                        .font(Theme.Type.headline(16))
                        .foregroundStyle(Theme.Palette.textPrimary)
                    Text(site.region.rawValue.uppercased())
                        .font(Theme.Type.label(9)).tracking(2)
                        .foregroundStyle(Theme.Palette.textTertiary)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Haptics.impact()
                    favorites.toggle(site)
                } label: {
                    Image(systemName: favorites.isFavorite(site) ? "heart.fill" : "heart")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(
                            favorites.isFavorite(site)
                            ? Theme.Palette.coral
                            : Theme.Palette.textSecondary)
                        .symbolEffect(.bounce, value: favorites.isFavorite(site))
                }
            }
        }
        .task {
            await conditions.refresh(site: site)
        }
    }

    // MARK: - Parallax hero

    private var parallaxHero: some View {
        let stretch = max(0, scrollY)
        let push = min(0, scrollY) * 0.35
        let heroColor = Theme.qualityColor(quality)
        return ZStack(alignment: .bottomLeading) {
            // Backing gradient
            RoundedRectangle(cornerRadius: Theme.Radius.xl, style: .continuous)
                .fill(Theme.heroGradient)

            // Quality wash
            RoundedRectangle(cornerRadius: Theme.Radius.xl, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [heroColor.opacity(0.35), .clear],
                        startPoint: .topLeading, endPoint: .bottomTrailing))

            // Live wave visualizer at the bottom of the hero.
            WaveVisualizer(
                swellHeightFt: current?.swellHeightFt ?? 3,
                periodSec: current?.swellPeriodSec ?? 10,
                tint: heroColor)
                .frame(height: 130)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.xl,
                                            style: .continuous))
                .opacity(0.9)

            // Caustics overlay
            AnimatedWaves()
                .opacity(0.35)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.xl,
                                            style: .continuous))

            // Edge stroke
            RoundedRectangle(cornerRadius: Theme.Radius.xl, style: .continuous)
                .stroke(Theme.Palette.strokeMedium, lineWidth: 1)

            // Content
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    heroTag(text: site.region.rawValue.uppercased(),
                            color: Color(hex: site.region.color))
                    heroTag(text: site.difficulty.rawValue.uppercased(),
                            symbol: site.difficulty.symbol,
                            color: Theme.Palette.brandTeal)
                    heroTag(text: site.entryType.rawValue.uppercased(),
                            color: Theme.Palette.textSecondary)
                }
                Text(site.name)
                    .font(Theme.Type.display(28))
                    .foregroundStyle(Theme.Palette.textPrimary)
                    .lineLimit(2)
                    .shadow(color: .black.opacity(0.5), radius: 8, y: 2)
                Text(site.summary)
                    .font(Theme.Type.body(14))
                    .foregroundStyle(Theme.Palette.textSecondary)
                    .lineLimit(3)
            }
            .padding(Theme.Space.xl)
        }
        .frame(height: 230 + stretch)
        .offset(y: -stretch + push)
        .scaleEffect(x: 1 + stretch / 1000, y: 1 + stretch / 600,
                     anchor: .top)
        .shadow(color: heroColor.opacity(0.35), radius: 28, y: 14)
    }

    private func heroTag(text: String,
                         symbol: String? = nil,
                         color: Color) -> some View {
        HStack(spacing: 5) {
            if let s = symbol {
                Image(systemName: s).font(.system(size: 10, weight: .bold))
            }
            Text(text)
        }
        .font(Theme.Type.label(10)).tracking(2)
        .padding(.horizontal, 10).padding(.vertical, 5)
        .background(Capsule().fill(color.opacity(0.22)))
        .overlay(Capsule().stroke(color.opacity(0.7), lineWidth: 1))
        .foregroundStyle(.white)
    }

    // MARK: - Gauge section

    private var gaugeSection: some View {
        VStack(spacing: Theme.Space.md) {
            DiveScoreGauge(
                score: current?.divingScore ?? 0,
                quality: quality,
                size: 220,
                loading: isLoading)

            if let updated = current?.updated {
                Text("Updated \(relativeTime(updated))")
                    .font(Theme.Type.label(10)).tracking(2)
                    .foregroundStyle(Theme.Palette.textTertiary)
            }

            Text(quality.description)
                .font(Theme.Type.body(15))
                .foregroundStyle(Theme.Palette.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Theme.Space.lg)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Theme.Space.lg)
        .glassCard(radius: Theme.Radius.xl, raised: true)
    }

    // MARK: - Conditions grid

    private var conditionsGrid: some View {
        let c = current
        let cols = [
            GridItem(.flexible(), spacing: Theme.Space.md),
            GridItem(.flexible(), spacing: Theme.Space.md)
        ]
        return LazyVGrid(columns: cols, spacing: Theme.Space.md) {
            metricTile(icon: "eye.fill", label: "Visibility",
                       value: c.map { Double($0.visibilityFt) },
                       format: { "\(Int($0))" },
                       unit: "ft",
                       tint: Theme.Palette.brandTeal)
            metricTile(icon: "thermometer.medium", label: "Water Temp",
                       value: c.map { $0.waterTempF },
                       format: { String(format: "%.0f", $0) },
                       unit: "°F",
                       tint: Theme.Palette.brandAqua)
            metricTile(icon: "water.waves", label: "Swell",
                       value: c.map { $0.swellHeightFt },
                       format: { String(format: "%.1f", $0) },
                       unit: "ft",
                       tint: Theme.Palette.brandTeal)
            metricTile(icon: "timer", label: "Period",
                       value: c.map { $0.swellPeriodSec },
                       format: { String(format: "%.0f", $0) },
                       unit: "s",
                       tint: Theme.Palette.brandGlow)
            metricTile(icon: "wind", label: "Wind",
                       value: c.map { $0.windSpeedMph },
                       format: { String(format: "%.0f", $0) },
                       unit: "mph",
                       tint: Theme.Palette.sunset)
            metricTile(icon: "cloud.sun.fill", label: "Air",
                       value: c.map { $0.airTempF },
                       format: { String(format: "%.0f", $0) },
                       unit: "°F",
                       tint: Theme.Palette.brandGlow)
        }
    }

    private func metricTile(icon: String,
                            label: String,
                            value: Double?,
                            format: @escaping (Double) -> String,
                            unit: String,
                            tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(tint)
                Text(label.uppercased())
                    .font(Theme.Type.label(10)).tracking(1.8)
                    .foregroundStyle(Theme.Palette.textTertiary)
            }
            if let v = value {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    CountUpText(value: v,
                                format: format,
                                font: Theme.Type.numeric(28),
                                color: Theme.Palette.textPrimary)
                    Text(unit)
                        .font(Theme.Type.label(11)).tracking(1)
                        .foregroundStyle(Theme.Palette.textSecondary)
                        .padding(.bottom, 2)
                }
            } else {
                SkeletonBar(width: 70, height: 28, corner: 8)
                    .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Space.lg)
        .glassCard(radius: Theme.Radius.lg)
    }

    // MARK: - Forecast

    private var forecastSection: some View {
        VStack(alignment: .leading, spacing: Theme.Space.md) {
            sectionHeader("7-DAY FORECAST",
                          icon: "chart.xyaxis.line",
                          trailing: bestWindowLabel())
            if forecast.isEmpty {
                SkeletonBar(height: 180, corner: 18)
            } else {
                ForecastChart(hours: forecast)
                    .frame(height: 180)
                    .padding(Theme.Space.md)
                    .glassCard(radius: Theme.Radius.lg)
            }
        }
    }

    private func bestWindowLabel() -> String? {
        guard !forecast.isEmpty else { return nil }
        let future = forecast.filter { $0.time > Date() }.prefix(72)
        guard let best = future.max(by: { $0.divingScore < $1.divingScore }) else { return nil }
        let df = DateFormatter()
        df.dateFormat = "EEE h a"
        return "Peak \(df.string(from: best.time))"
    }

    // MARK: - Tide

    private var tideSectionView: some View {
        VStack(alignment: .leading, spacing: Theme.Space.md) {
            sectionHeader("TIDES · 72 HR",
                          icon: "arrow.up.arrow.down.circle.fill",
                          trailing: nextTideLabel())
            if tides.isEmpty {
                SkeletonBar(height: 120, corner: 18)
            } else {
                TideChart(events: tides)
                    .frame(height: 120)
                    .padding(Theme.Space.md)
                    .glassCard(radius: Theme.Radius.lg)
            }
        }
    }

    private func nextTideLabel() -> String? {
        guard let next = tides.first(where: { $0.time > Date() }) else { return nil }
        let df = DateFormatter()
        df.dateFormat = "h:mm a"
        let kind = next.type == .high ? "HIGH" : "LOW"
        return "\(kind) \(df.string(from: next.time))"
    }

    // MARK: - Map

    private var mapSection: some View {
        VStack(alignment: .leading, spacing: Theme.Space.md) {
            sectionHeader("LOCATION", icon: "mappin.and.ellipse")
            ZStack(alignment: .topTrailing) {
                Map(initialPosition: .region(
                    MKCoordinateRegion(
                        center: site.coordinate,
                        span: MKCoordinateSpan(latitudeDelta: 0.14,
                                               longitudeDelta: 0.14))
                )) {
                    Annotation(site.shortName, coordinate: site.coordinate) {
                        SiteMapPin(site: site, quality: quality, isSelected: true)
                    }
                }
                .mapStyle(.hybrid(elevation: .realistic))
                .frame(height: 200)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg,
                                            style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.Radius.lg,
                                     style: .continuous)
                        .stroke(Theme.Palette.strokeMedium, lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.35), radius: 14, y: 6)

                coordinateBadge
                    .padding(Theme.Space.md)
            }

            Button {
                Haptics.tap()
                openInMaps()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.up.right.square.fill")
                    Text("Open in Apple Maps")
                }
                .font(Theme.Type.label(12)).tracking(1.5)
                .padding(.horizontal, Theme.Space.lg)
                .padding(.vertical, Theme.Space.md)
                .background(Capsule().fill(Theme.Palette.glassFillRaised))
                .overlay(Capsule().stroke(Theme.Palette.brandTeal.opacity(0.55),
                                          lineWidth: 1))
                .foregroundStyle(Theme.Palette.brandTeal)
            }
            .buttonStyle(.plain)
        }
    }

    private var coordinateBadge: some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(String(format: "%.4f°N", site.latitude))
            Text(String(format: "%.4f°W", abs(site.longitude)))
        }
        .font(Theme.Type.mono(10, weight: .semibold))
        .foregroundStyle(Theme.Palette.textPrimary)
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(
            Capsule().fill(Theme.Palette.deepOcean.opacity(0.85))
        )
        .overlay(Capsule().stroke(Theme.Palette.strokeMedium, lineWidth: 1))
    }

    private func openInMaps() {
        let placemark = MKPlacemark(coordinate: site.coordinate)
        let item = MKMapItem(placemark: placemark)
        item.name = site.name
        item.openInMaps(launchOptions: [MKLaunchOptionsMapTypeKey: MKMapType.hybrid.rawValue])
    }

    // MARK: - Species

    private var speciesSection: some View {
        VStack(alignment: .leading, spacing: Theme.Space.md) {
            sectionHeader("TARGET SPECIES", icon: "fish.fill",
                          tint: Theme.Palette.brandTeal)
            FlowLayout(spacing: 8) {
                ForEach(site.targetSpecies, id: \.self) { sp in
                    HStack(spacing: 6) {
                        Image(systemName: "fish.fill")
                            .font(.system(size: 10, weight: .bold))
                        Text(sp)
                            .font(Theme.Type.label(11))
                    }
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(Capsule().fill(Theme.Palette.brandTeal.opacity(0.12)))
                    .overlay(Capsule().stroke(Theme.Palette.brandTeal.opacity(0.45),
                                              lineWidth: 1))
                    .foregroundStyle(Theme.Palette.brandTeal)
                }
            }
            .padding(Theme.Space.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard(radius: Theme.Radius.lg)
        }
    }

    // MARK: - Hazards

    private var hazardsSection: some View {
        VStack(alignment: .leading, spacing: Theme.Space.md) {
            sectionHeader("KNOWN HAZARDS",
                          icon: "exclamationmark.triangle.fill",
                          tint: Theme.Palette.coral)
            FlowLayout(spacing: 8) {
                ForEach(site.hazards, id: \.self) { hz in
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 10, weight: .bold))
                        Text(hz)
                            .font(Theme.Type.label(11))
                    }
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(Capsule().fill(Theme.Palette.coral.opacity(0.12)))
                    .overlay(Capsule().stroke(Theme.Palette.coral.opacity(0.45),
                                              lineWidth: 1))
                    .foregroundStyle(Theme.Palette.coral)
                }
            }
            .padding(Theme.Space.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard(radius: Theme.Radius.lg)
        }
    }

    // MARK: - About

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: Theme.Space.md) {
            sectionHeader("SITE INFO", icon: "info.circle.fill")
            VStack(alignment: .leading, spacing: Theme.Space.md) {
                infoRow("Max Depth", value: "\(site.maxDepthFt) ft")
                infoRow("Avg Visibility", value: "\(site.averageVisibilityFt) ft")
                infoRow("Best Season",
                        value: site.bestSeason.map(\.short).joined(separator: ", "))
                infoRow("Entry", value: site.entryType.rawValue)
            }
            .padding(Theme.Space.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard(radius: Theme.Radius.lg)
        }
    }

    private func infoRow(_ label: String, value: String) -> some View {
        HStack {
            Text(label.uppercased())
                .font(Theme.Type.label(11)).tracking(1.8)
                .foregroundStyle(Theme.Palette.textTertiary)
            Spacer()
            Text(value)
                .font(Theme.Type.body(14))
                .foregroundStyle(Theme.Palette.textPrimary)
        }
    }

    // MARK: - Data sources

    private var sourcesSection: some View {
        VStack(alignment: .leading, spacing: Theme.Space.md) {
            sectionHeader("DATA SOURCES", icon: "antenna.radiowaves.left.and.right")
            VStack(alignment: .leading, spacing: 10) {
                if let c = current {
                    sourceRow(label: "Visibility",
                              source: c.visibilitySource,
                              confidence: c.visibilityConfidence,
                              detail: c.visibilityDetail)
                    sourceRow(label: "Swell", source: c.swellSource)
                    sourceRow(label: "Wind",  source: c.windSource)
                    sourceRow(label: "Water Temp", source: c.waterTempSource)
                    sourceRow(label: "Chlorophyll", source: c.chlorophyllSource,
                              detail: pierAgeLine(c))
                    if let upw = c.upwellingIndex {
                        sourceRow(label: "Upwelling",
                                  source: .erddapUpwelling,
                                  detail: String(format: "index %.0f", upw))
                    }
                } else {
                    Text("Loading real-time sources…")
                        .font(Theme.Type.body(13))
                        .foregroundStyle(Theme.Palette.textSecondary)
                }
            }
            .padding(Theme.Space.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard(radius: Theme.Radius.lg)
        }
    }

    private func pierAgeLine(_ c: SiteConditions) -> String? {
        guard let chl = c.pierChlorophyllUgL else { return nil }
        let chlStr = String(format: "%.1f", chl)
        if let age = c.pierChlorophyllAgeHours {
            let ageLabel = age < 72
                ? "\(Int(age.rounded()))h ago"
                : "\(Int((age / 24).rounded()))d ago"
            return "pier chl \(chlStr) mg/m³ · \(ageLabel)"
        }
        return "pier chl \(chlStr) mg/m³"
    }

    private func sourceRow(label: String,
                           source: DataSource,
                           confidence: DataConfidence? = nil,
                           detail: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 8) {
                Text(label.uppercased())
                    .font(Theme.Type.label(10)).tracking(1.8)
                    .foregroundStyle(Theme.Palette.textTertiary)
                    .frame(width: 96, alignment: .leading)
                Text(source.rawValue)
                    .font(Theme.Type.label(11)).tracking(0.8)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Capsule().fill(confidenceColor(confidence ?? .medium).opacity(0.18)))
                    .overlay(Capsule().stroke(confidenceColor(confidence ?? .medium).opacity(0.6),
                                              lineWidth: 1))
                    .foregroundStyle(confidenceColor(confidence ?? .medium))
                if let conf = confidence {
                    Text(conf.rawValue.uppercased())
                        .font(Theme.Type.label(9)).tracking(1.5)
                        .foregroundStyle(Theme.Palette.textTertiary)
                }
                Spacer(minLength: 0)
            }
            if let d = detail, !d.isEmpty {
                Text(d)
                    .font(Theme.Type.body(12))
                    .foregroundStyle(Theme.Palette.textSecondary)
                    .padding(.leading, 104)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func confidenceColor(_ c: DataConfidence) -> Color {
        switch c {
        case .high:    return Theme.Palette.brandTeal
        case .medium:  return Theme.Palette.brandGlow
        case .low:     return Theme.Palette.sunset
        case .unknown: return Theme.Palette.textTertiary
        }
    }

    // MARK: - Cameras

    private var camerasSection: some View {
        Group {
            if !site.cameras.isEmpty {
                VStack(alignment: .leading, spacing: Theme.Space.md) {
                    sectionHeader("LIVE CAMERAS", icon: "video.fill")
                    VStack(spacing: 8) {
                        ForEach(site.cameras) { cam in
                            Button {
                                if let url = URL(string: cam.url) {
                                    Haptics.tap()
                                    UIApplication.shared.open(url)
                                }
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: "video.fill")
                                        .foregroundStyle(Theme.Palette.brandTeal)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(cam.name)
                                            .font(Theme.Type.body(14))
                                            .foregroundStyle(Theme.Palette.textPrimary)
                                        if let p = cam.provider {
                                            Text(p)
                                                .font(Theme.Type.label(10)).tracking(1.2)
                                                .foregroundStyle(Theme.Palette.textTertiary)
                                        }
                                    }
                                    Spacer()
                                    Image(systemName: "arrow.up.right.square")
                                        .foregroundStyle(Theme.Palette.textSecondary)
                                }
                                .padding(Theme.Space.md)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Theme.Palette.glassFillRaised,
                                            in: RoundedRectangle(cornerRadius: Theme.Radius.md,
                                                                 style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(Theme.Space.lg)
                    .glassCard(radius: Theme.Radius.lg)
                }
            }
        }
    }

    // MARK: - Helpers

    private func sectionHeader(_ title: String,
                               icon: String,
                               tint: Color = Theme.Palette.brandTeal,
                               trailing: String? = nil) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(tint)
            Text(title)
                .font(Theme.Type.label(11)).tracking(2.5)
                .foregroundStyle(Theme.Palette.textSecondary)
            Spacer()
            if let t = trailing {
                Text(t)
                    .font(Theme.Type.label(10)).tracking(1.5)
                    .foregroundStyle(Theme.Palette.textTertiary)
            }
        }
    }

    private func relativeTime(_ date: Date) -> String {
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .short
        return f.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - Preference key for scroll offset

private struct ScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}
