//
//  FishProbabilityCard.swift
//  Speariphone
//

import SwiftUI

struct FishProbabilityCard: View {
    @EnvironmentObject var conditions: ConditionsStore
    let site: DiveSite

    var body: some View {
        let c = conditions.conditions(for: site)
        let p = c?.fishProbability ?? 0
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "fish.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Theme.brandTeal)
                Text("FISH PROBABILITY")
                    .font(Theme.label(11)).tracking(2.5)
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                Text("\(Int((p * 100).rounded()))%")
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.brandTeal)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 7)
                        .fill(Color.white.opacity(0.08))
                    RoundedRectangle(cornerRadius: 7)
                        .fill(Theme.accentGradient)
                        .frame(width: max(14, geo.size.width * p))
                        .shadow(color: Theme.brandTeal.opacity(0.5),
                                radius: 8, y: 0)
                }
            }
            .frame(height: 12)

            Text(verdict(for: p))
                .font(Theme.body(13))
                .foregroundStyle(Theme.textSecondary)

            Divider().background(Color.white.opacity(0.08))

            Text("TARGET SPECIES AT THIS SITE")
                .font(Theme.label(10)).tracking(2)
                .foregroundStyle(Theme.textTertiary)
            FlowLayout(spacing: 8) {
                ForEach(site.targetSpecies, id: \.self) { sp in
                    HStack(spacing: 6) {
                        Image(systemName: "fish.fill")
                            .font(.system(size: 10, weight: .bold))
                        Text(sp)
                            .font(Theme.label(11))
                    }
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(Capsule().fill(Theme.brandTeal.opacity(0.1)))
                    .overlay(Capsule().stroke(Theme.brandTeal.opacity(0.35), lineWidth: 1))
                    .foregroundStyle(Theme.brandTeal)
                }
            }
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

    private func verdict(for p: Double) -> String {
        switch p {
        case 0.80...: return "Prime window. Get out now."
        case 0.60..<0.80: return "Solid odds - worth the drive."
        case 0.40..<0.60: return "Middling. Bring patience."
        case 0.20..<0.40: return "Slow day likely."
        default: return "Poor probability for this site."
        }
    }
}
