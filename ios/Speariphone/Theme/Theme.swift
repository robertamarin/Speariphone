//
//  Theme.swift
//  Speariphone
//

import SwiftUI
import UIKit

enum Theme {
    // MARK: - Palette
    static let oceanDeep   = Color(hex: "#040b18")
    static let oceanMid    = Color(hex: "#0a1628")
    static let oceanSurface = Color(hex: "#0f2137")
    static let brandTeal   = Color(hex: "#22d3ee")
    static let brandAqua   = Color(hex: "#06b6d4")
    static let brandGlow   = Color(hex: "#7dd3fc")
    static let coralAccent = Color(hex: "#fb7185")
    static let accent      = Color(hex: "#22d3ee")

    static let textPrimary   = Color.white
    static let textSecondary = Color(hex: "#94a3b8")
    static let textTertiary  = Color(hex: "#64748b")

    static let cardStroke    = Color.white.opacity(0.08)
    static let cardFill      = Color.white.opacity(0.04)

    // MARK: - Gradients
    static let backgroundGradient = LinearGradient(
        colors: [oceanDeep, oceanMid, Color(hex: "#081a2e")],
        startPoint: .top, endPoint: .bottom)

    static let heroGradient = LinearGradient(
        colors: [Color(hex: "#0b2a44"), Color(hex: "#052238"), Color(hex: "#010914")],
        startPoint: .topLeading, endPoint: .bottomTrailing)

    static let cardGradient = LinearGradient(
        colors: [Color.white.opacity(0.06), Color.white.opacity(0.015)],
        startPoint: .topLeading, endPoint: .bottomTrailing)

    static let accentGradient = LinearGradient(
        colors: [brandTeal, brandAqua],
        startPoint: .topLeading, endPoint: .bottomTrailing)

    static func qualityGradient(_ quality: DiveQuality) -> LinearGradient {
        let base = Color(hex: quality.hex)
        return LinearGradient(
            colors: [base.opacity(0.95), base.opacity(0.55)],
            startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    // MARK: - Typography
    static func display(_ size: CGFloat = 34) -> Font {
        .system(size: size, weight: .heavy, design: .rounded)
    }
    static func title(_ size: CGFloat = 22) -> Font {
        .system(size: size, weight: .bold, design: .rounded)
    }
    static func body(_ size: CGFloat = 15) -> Font {
        .system(size: size, weight: .regular, design: .default)
    }
    static func mono(_ size: CGFloat = 13) -> Font {
        .system(size: size, weight: .semibold, design: .monospaced)
    }
    static func label(_ size: CGFloat = 11) -> Font {
        .system(size: size, weight: .bold, design: .rounded)
    }

    // MARK: - Global appearance
    static func configureGlobalAppearance() {
        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithTransparentBackground()
        navAppearance.backgroundColor = UIColor(oceanMid.opacity(0.85))
        navAppearance.titleTextAttributes = [.foregroundColor: UIColor.white]
        navAppearance.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        UINavigationBar.appearance().standardAppearance = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance
        UINavigationBar.appearance().compactAppearance = navAppearance
        UINavigationBar.appearance().tintColor = UIColor(brandTeal)

        let tabAppearance = UITabBarAppearance()
        tabAppearance.configureWithTransparentBackground()
        tabAppearance.backgroundColor = UIColor(oceanDeep.opacity(0.92))
        UITabBar.appearance().standardAppearance = tabAppearance
        UITabBar.appearance().scrollEdgeAppearance = tabAppearance
        UITabBar.appearance().tintColor = UIColor(brandTeal)
        UITabBar.appearance().unselectedItemTintColor = UIColor(textSecondary)
    }
}

// MARK: - Color(hex:)
extension Color {
    init(hex: String) {
        let s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        let r, g, b, a: Double
        switch s.count {
        case 8:
            a = Double((v & 0xFF000000) >> 24) / 255
            r = Double((v & 0x00FF0000) >> 16) / 255
            g = Double((v & 0x0000FF00) >> 8) / 255
            b = Double(v & 0x000000FF) / 255
        case 6:
            a = 1
            r = Double((v & 0xFF0000) >> 16) / 255
            g = Double((v & 0x00FF00) >> 8) / 255
            b = Double(v & 0x0000FF) / 255
        default:
            r = 1; g = 1; b = 1; a = 1
        }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }
}
