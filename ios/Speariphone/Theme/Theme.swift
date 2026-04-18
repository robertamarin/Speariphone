//
//  Theme.swift
//  Speariphone
//
//  The entire visual language of the app, expressed as tokens.
//  Anywhere a view reaches for a magic number, it should come from here.
//

import SwiftUI
import UIKit

enum Theme {

    // MARK: - Palette (role-based, not color-based)
    enum Palette {
        // Surfaces
        static let abyss      = Color(hex: "#02060E")   // deepest dark
        static let deepOcean  = Color(hex: "#040B18")
        static let midOcean   = Color(hex: "#0A1628")
        static let surface    = Color(hex: "#0F2137")
        static let surfaceRaised = Color(hex: "#132A44")

        // Text
        static let textPrimary   = Color.white
        static let textSecondary = Color(hex: "#A0B5CC")
        static let textTertiary  = Color(hex: "#5E7792")
        static let textMuted     = Color(hex: "#3D5270")

        // Brand / accent
        static let brandTeal    = Color(hex: "#22D3EE")
        static let brandAqua    = Color(hex: "#06B6D4")
        static let brandGlow    = Color(hex: "#7DD3FC")
        static let brandDeep    = Color(hex: "#0E7490")

        // Semantic accents (quality)
        static let qualityEpic    = Color(hex: "#34D399")
        static let qualityGood    = Color(hex: "#A3E635")
        static let qualityFair    = Color(hex: "#FBBF24")
        static let qualityPoor    = Color(hex: "#FB923C")
        static let qualityBlown   = Color(hex: "#F87171")

        // Warning / highlight
        static let coral        = Color(hex: "#FB7185")
        static let sunset       = Color(hex: "#F59E0B")

        // Strokes
        static let strokeSoft   = Color.white.opacity(0.06)
        static let strokeMedium = Color.white.opacity(0.10)
        static let strokeStrong = Color.white.opacity(0.18)

        // Glass fills
        static let glassFill    = Color.white.opacity(0.04)
        static let glassFillRaised = Color.white.opacity(0.08)
    }

    // MARK: - Back-compat aliases (used by older files)
    static let oceanDeep    = Palette.deepOcean
    static let oceanMid     = Palette.midOcean
    static let oceanSurface = Palette.surface
    static let brandTeal    = Palette.brandTeal
    static let brandAqua    = Palette.brandAqua
    static let brandGlow    = Palette.brandGlow
    static let coralAccent  = Palette.coral
    static let accent       = Palette.brandTeal
    static let textPrimary  = Palette.textPrimary
    static let textSecondary = Palette.textSecondary
    static let textTertiary = Palette.textTertiary
    static let cardStroke   = Palette.strokeSoft
    static let cardFill     = Palette.glassFill

    // MARK: - Spacing scale (4-base)
    enum Space {
        static let xxs: CGFloat = 2
        static let xs:  CGFloat = 4
        static let sm:  CGFloat = 8
        static let md:  CGFloat = 12
        static let lg:  CGFloat = 16
        static let xl:  CGFloat = 20
        static let xxl: CGFloat = 24
        static let xxxl: CGFloat = 32
        static let huge: CGFloat = 48
    }

    // MARK: - Radii
    enum Radius {
        static let xs:  CGFloat = 8
        static let sm:  CGFloat = 12
        static let md:  CGFloat = 16
        static let lg:  CGFloat = 22
        static let xl:  CGFloat = 28
        static let xxl: CGFloat = 36
        static let pill: CGFloat = 999
    }

    // MARK: - Shadows / elevation
    enum Elevation {
        static func low() -> some View {
            Color.clear.shadow(color: Color.black.opacity(0.25), radius: 10, y: 4)
        }
    }

    // MARK: - Motion
    enum Motion {
        static let quick: Animation      = .spring(response: 0.24, dampingFraction: 0.85)
        static let standard: Animation   = .spring(response: 0.42, dampingFraction: 0.82)
        static let expressive: Animation = .spring(response: 0.55, dampingFraction: 0.72)
        static let gentle: Animation     = .easeInOut(duration: 0.4)
        static let reveal: Animation     = .easeOut(duration: 0.9)
    }

    // MARK: - Typography
    enum Type {
        static func display(_ size: CGFloat = 34) -> Font {
            .system(size: size, weight: .heavy, design: .rounded)
        }
        static func title(_ size: CGFloat = 22) -> Font {
            .system(size: size, weight: .bold, design: .rounded)
        }
        static func headline(_ size: CGFloat = 16) -> Font {
            .system(size: size, weight: .semibold, design: .rounded)
        }
        static func body(_ size: CGFloat = 15) -> Font {
            .system(size: size, weight: .regular, design: .default)
        }
        static func mono(_ size: CGFloat = 13, weight: Font.Weight = .semibold) -> Font {
            .system(size: size, weight: weight, design: .monospaced)
        }
        static func label(_ size: CGFloat = 11) -> Font {
            .system(size: size, weight: .bold, design: .rounded)
        }
        static func numeric(_ size: CGFloat = 32, weight: Font.Weight = .heavy) -> Font {
            .system(size: size, weight: weight, design: .rounded)
        }
    }

    // MARK: - Back-compat typography shortcuts
    static func display(_ size: CGFloat = 34) -> Font { Type.display(size) }
    static func title(_ size: CGFloat = 22) -> Font { Type.title(size) }
    static func body(_ size: CGFloat = 15) -> Font { Type.body(size) }
    static func mono(_ size: CGFloat = 13) -> Font { Type.mono(size) }
    static func label(_ size: CGFloat = 11) -> Font { Type.label(size) }

    // MARK: - Gradients
    static let backgroundGradient = LinearGradient(
        colors: [Palette.abyss, Palette.deepOcean, Palette.midOcean],
        startPoint: .top, endPoint: .bottom)

    static let heroGradient = LinearGradient(
        colors: [Color(hex: "#0D2C49"), Color(hex: "#051A2E"), Color(hex: "#010910")],
        startPoint: .topLeading, endPoint: .bottomTrailing)

    static let cardGradient = LinearGradient(
        colors: [Color.white.opacity(0.075), Color.white.opacity(0.02)],
        startPoint: .topLeading, endPoint: .bottomTrailing)

    static let raisedCardGradient = LinearGradient(
        colors: [Color.white.opacity(0.11), Color.white.opacity(0.03)],
        startPoint: .topLeading, endPoint: .bottomTrailing)

    static let accentGradient = LinearGradient(
        colors: [Palette.brandTeal, Palette.brandAqua],
        startPoint: .topLeading, endPoint: .bottomTrailing)

    static let abyssGlow = RadialGradient(
        colors: [Palette.brandTeal.opacity(0.18), .clear],
        center: .topLeading, startRadius: 10, endRadius: 420)

    static func qualityColor(_ q: DiveQuality) -> Color {
        switch q {
        case .epic:     return Palette.qualityEpic
        case .good:     return Palette.qualityGood
        case .fair:     return Palette.qualityFair
        case .poor:     return Palette.qualityPoor
        case .blownOut: return Palette.qualityBlown
        }
    }

    static func qualityGradient(_ quality: DiveQuality) -> LinearGradient {
        let base = qualityColor(quality)
        return LinearGradient(
            colors: [base, base.opacity(0.55)],
            startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static func qualityGlow(_ quality: DiveQuality) -> RadialGradient {
        RadialGradient(
            colors: [qualityColor(quality).opacity(0.5), .clear],
            center: .center, startRadius: 4, endRadius: 80)
    }

    // MARK: - Global UIKit appearance
    static func configureGlobalAppearance() {
        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithTransparentBackground()
        navAppearance.backgroundColor = .clear
        navAppearance.titleTextAttributes = [
            .foregroundColor: UIColor.white,
            .font: UIFont.systemFont(ofSize: 16, weight: .semibold),
        ]
        navAppearance.largeTitleTextAttributes = [
            .foregroundColor: UIColor.white,
            .font: UIFont.systemFont(ofSize: 34, weight: .heavy),
        ]
        UINavigationBar.appearance().standardAppearance = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance
        UINavigationBar.appearance().compactAppearance = navAppearance
        UINavigationBar.appearance().tintColor = UIColor(Palette.brandTeal)

        // We draw our own tab bar, but keep UITabBar appearance clean in case
        // any subsystem still uses it.
        let tabAppearance = UITabBarAppearance()
        tabAppearance.configureWithTransparentBackground()
        tabAppearance.backgroundColor = .clear
        UITabBar.appearance().standardAppearance = tabAppearance
        UITabBar.appearance().scrollEdgeAppearance = tabAppearance

        UIScrollView.appearance().keyboardDismissMode = .interactive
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

// MARK: - View helpers

extension View {
    /// Apply the app's glass card treatment with configurable corner radius.
    func glassCard(radius: CGFloat = Theme.Radius.lg,
                   raised: Bool = false) -> some View {
        self
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(raised ? Theme.raisedCardGradient : Theme.cardGradient)
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(Theme.Palette.strokeSoft, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.35), radius: raised ? 22 : 14, y: raised ? 10 : 6)
    }
}
