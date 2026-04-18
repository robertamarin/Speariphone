//
//  GlassTabBar.swift
//  Speariphone
//
//  Custom tab bar: a floating glass capsule with a glowing pill that slides
//  under the selected tab. Haptic tick on change.
//

import SwiftUI

struct GlassTabBar<Selection: Hashable>: View {
    @Binding var selection: Selection
    let items: [TabItem]

    struct TabItem: Identifiable {
        let id: Selection
        let title: String
        let systemImage: String
    }

    @Namespace private var ns

    var body: some View {
        HStack(spacing: 0) {
            ForEach(items) { item in
                let isSelected = item.id == selection
                Button {
                    if !isSelected {
                        Haptics.select()
                        withAnimation(Theme.Motion.standard) {
                            selection = item.id
                        }
                    }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: item.systemImage)
                            .font(.system(size: 18, weight: isSelected ? .bold : .semibold))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(isSelected
                                             ? Theme.Palette.textPrimary
                                             : Theme.Palette.textTertiary)
                            .scaleEffect(isSelected ? 1.05 : 1.0)
                        Text(item.title)
                            .font(Theme.Type.label(10))
                            .tracking(1)
                            .foregroundStyle(isSelected
                                             ? Theme.Palette.textPrimary
                                             : Theme.Palette.textTertiary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .contentShape(Rectangle())
                    .background {
                        if isSelected {
                            Capsule()
                                .fill(Theme.Palette.glassFillRaised)
                                .overlay(
                                    Capsule()
                                        .stroke(Theme.Palette.brandTeal.opacity(0.55),
                                                lineWidth: 1)
                                )
                                .shadow(color: Theme.Palette.brandTeal.opacity(0.4),
                                        radius: 14, y: 0)
                                .matchedGeometryEffect(id: "pill", in: ns)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(
            ZStack {
                // Translucent base
                Capsule()
                    .fill(.ultraThinMaterial)
                    .environment(\.colorScheme, .dark)
                // Tint overlay for ocean feel
                Capsule()
                    .fill(Theme.Palette.midOcean.opacity(0.55))
                // Edge highlight
                Capsule()
                    .stroke(Theme.Palette.strokeMedium, lineWidth: 1)
            }
        )
        .shadow(color: .black.opacity(0.5), radius: 22, y: 8)
        .padding(.horizontal, 18)
        .padding(.bottom, 6)
    }
}
