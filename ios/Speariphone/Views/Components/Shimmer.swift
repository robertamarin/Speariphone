//
//  Shimmer.swift
//  Speariphone
//

import SwiftUI

/// A loading-state shimmer modifier. Use as `.shimmering(active: isLoading)`.
struct ShimmerModifier: ViewModifier {
    var active: Bool
    @State private var phase: CGFloat = -1

    func body(content: Content) -> some View {
        content
            .overlay(
                GeometryReader { geo in
                    if active {
                        let w = geo.size.width
                        LinearGradient(
                            stops: [
                                .init(color: .clear, location: 0),
                                .init(color: Color.white.opacity(0.22), location: 0.5),
                                .init(color: .clear, location: 1),
                            ],
                            startPoint: .leading, endPoint: .trailing)
                        .frame(width: w * 0.6)
                        .offset(x: phase * w * 1.2)
                        .blendMode(.plusLighter)
                        .onAppear {
                            withAnimation(
                                .linear(duration: 1.4).repeatForever(autoreverses: false)) {
                                phase = 1.2
                            }
                        }
                    }
                }
                .allowsHitTesting(false)
                .clipped()
            )
    }
}

extension View {
    func shimmering(active: Bool = true) -> some View {
        modifier(ShimmerModifier(active: active))
    }
}

/// A placeholder rectangle used inside skeletons.
struct SkeletonBar: View {
    var width: CGFloat? = nil
    var height: CGFloat = 14
    var corner: CGFloat = 6

    var body: some View {
        RoundedRectangle(cornerRadius: corner, style: .continuous)
            .fill(Color.white.opacity(0.07))
            .frame(width: width, height: height)
            .shimmering(active: true)
    }
}
