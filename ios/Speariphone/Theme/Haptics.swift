//
//  Haptics.swift
//  Speariphone
//
//  A small vocabulary of feedback so every tap feels intentional.
//

import UIKit

enum Haptics {
    static func select() {
        UISelectionFeedbackGenerator().selectionChanged()
    }
    static func tap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: 0.75)
    }
    static func tick() {
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 0.6)
    }
    static func soft() {
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
    }
    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }
    static func impact() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
}
