//
//  CountUpText.swift
//  Speariphone
//
//  Animated numeric display that ticks from 0 to a target value.
//

import SwiftUI

struct CountUpText: View {
    let value: Double
    var format: (Double) -> String = { String(Int($0.rounded())) }
    var duration: Double = 0.9
    var font: Font = Theme.Type.numeric(48)
    var color: Color = Theme.Palette.textPrimary

    @State private var displayed: Double = 0

    var body: some View {
        Text(format(displayed))
            .font(font)
            .foregroundStyle(color)
            .contentTransition(.numericText(countsDown: false))
            .monospacedDigit()
            .onAppear {
                displayed = 0
                withAnimation(.easeOut(duration: duration)) {
                    displayed = value
                }
            }
            .onChange(of: value) { _, newValue in
                withAnimation(.easeOut(duration: duration)) {
                    displayed = newValue
                }
            }
    }
}
