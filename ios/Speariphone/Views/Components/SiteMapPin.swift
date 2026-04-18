//
//  SiteMapPin.swift
//  Speariphone
//
//  Custom map annotation: pulsing halo sized to quality, inner quality
//  dot, selected-state name capsule.
//

import SwiftUI

struct SiteMapPin: View {
    let site: DiveSite
    let quality: DiveQuality?
    var isSelected: Bool = false
    @State private var pulse: Bool = false

    private var color: Color {
        if let q = quality { return Theme.qualityColor(q) }
        return Color(hex: site.region.color)
    }

    var body: some View {
        ZStack {
            // Pulse halo
            Circle()
                .stroke(color.opacity(0.7), lineWidth: 1.5)
                .scaleEffect(pulse ? 2.0 : 1.0)
                .opacity(pulse ? 0.0 : 0.7)
                .frame(width: 22, height: 22)
                .animation(
                    .easeOut(duration: 2.2).repeatForever(autoreverses: false),
                    value: pulse)

            // Outer glow
            Circle()
                .fill(color.opacity(0.35))
                .frame(width: isSelected ? 44 : 34,
                       height: isSelected ? 44 : 34)
                .blur(radius: 8)

            // Core dot
            Circle()
                .fill(color)
                .frame(width: isSelected ? 22 : 16,
                       height: isSelected ? 22 : 16)
                .overlay(
                    Circle()
                        .stroke(.white.opacity(0.9), lineWidth: 2)
                )
                .shadow(color: .black.opacity(0.55), radius: 4, y: 1)
                .animation(Theme.Motion.standard, value: isSelected)

            // Selected label
            if isSelected {
                Text(site.shortName.uppercased())
                    .font(Theme.Type.label(10))
                    .tracking(1.5)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        Capsule().fill(Theme.Palette.midOcean.opacity(0.95))
                    )
                    .overlay(
                        Capsule().stroke(color.opacity(0.8), lineWidth: 1)
                    )
                    .offset(y: -30)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .onAppear { pulse = true }
    }
}
