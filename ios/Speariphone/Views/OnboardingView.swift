//
//  OnboardingView.swift
//  Speariphone
//
//  A three-page cinematic intro the first time the app opens.
//

import SwiftUI

struct OnboardingView: View {
    @Binding var hasOnboarded: Bool
    @State private var page = 0

    var body: some View {
        ZStack {
            Theme.backgroundGradient.ignoresSafeArea()

            // Ambient background art
            Circle()
                .fill(Theme.Palette.brandTeal.opacity(0.18))
                .frame(width: 520, height: 520)
                .blur(radius: 120)
                .offset(x: -160, y: -260)
            Circle()
                .fill(Theme.Palette.brandAqua.opacity(0.15))
                .frame(width: 440, height: 440)
                .blur(radius: 110)
                .offset(x: 180, y: 240)

            WaveVisualizer(swellHeightFt: 3.2, periodSec: 11)
                .opacity(0.5)
                .frame(height: 240)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .allowsHitTesting(false)

            VStack {
                // Skip
                HStack {
                    Spacer()
                    Button("SKIP") {
                        Haptics.tap()
                        finish()
                    }
                    .font(Theme.Type.label(11)).tracking(2)
                    .foregroundStyle(Theme.Palette.textTertiary)
                    .padding(Theme.Space.xxl)
                }
                Spacer()
            }

            // Pages
            TabView(selection: $page) {
                page1.tag(0)
                page2.tag(1)
                page3.tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .ignoresSafeArea(edges: .bottom)

            // Controls
            VStack {
                Spacer()
                VStack(spacing: Theme.Space.lg) {
                    pageIndicator
                    primaryCTA
                }
                .padding(.horizontal, Theme.Space.xxl)
                .padding(.bottom, Theme.Space.huge)
            }
        }
    }

    private var page1: some View {
        VStack(spacing: Theme.Space.xl) {
            Spacer()
            Image(systemName: "water.waves")
                .font(.system(size: 68, weight: .bold))
                .foregroundStyle(Theme.accentGradient)
                .symbolRenderingMode(.hierarchical)
                .shadow(color: Theme.Palette.brandTeal.opacity(0.6), radius: 20)
            Text("SPEARO")
                .font(Theme.Type.label(12)).tracking(6)
                .foregroundStyle(Theme.Palette.brandTeal)
            Text("Dive the whole California coast")
                .font(Theme.Type.display(34))
                .foregroundStyle(Theme.Palette.textPrimary)
                .multilineTextAlignment(.center)
            Text("33 spearfishing sites, ranked every hour by live ocean data.")
                .font(Theme.Type.body(16))
                .foregroundStyle(Theme.Palette.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Theme.Space.huge)
            Spacer()
            Spacer()
        }
        .padding(.horizontal, Theme.Space.xxl)
    }

    private var page2: some View {
        VStack(spacing: Theme.Space.xl) {
            Spacer()
            DiveScoreGauge(score: 0.82, quality: .epic, size: 200)
            Text("KNOW BEFORE YOU GO")
                .font(Theme.Type.label(12)).tracking(4)
                .foregroundStyle(Theme.Palette.brandTeal)
            Text("A real dive score")
                .font(Theme.Type.display(30))
                .foregroundStyle(Theme.Palette.textPrimary)
            Text("We blend swell, period, wind, visibility, water temp and tide into a single number. Epic to blown out.")
                .font(Theme.Type.body(15))
                .foregroundStyle(Theme.Palette.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Theme.Space.xxl)
            Spacer()
            Spacer()
        }
        .padding(.horizontal, Theme.Space.xxl)
    }

    private var page3: some View {
        VStack(spacing: Theme.Space.xl) {
            Spacer()
            Image(systemName: "fish.fill")
                .font(.system(size: 68, weight: .bold))
                .foregroundStyle(Theme.Palette.brandTeal)
                .shadow(color: Theme.Palette.brandTeal.opacity(0.6), radius: 20)
            Text("FIND THE FISH")
                .font(Theme.Type.label(12)).tracking(6)
                .foregroundStyle(Theme.Palette.brandTeal)
            Text("Probability, not guesswork")
                .font(Theme.Type.display(30))
                .foregroundStyle(Theme.Palette.textPrimary)
                .multilineTextAlignment(.center)
            Text("Our fish probability engine factors water temp, viz, seasonality and time of day for every species at every site.")
                .font(Theme.Type.body(15))
                .foregroundStyle(Theme.Palette.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Theme.Space.xxl)
            Spacer()
            Spacer()
        }
        .padding(.horizontal, Theme.Space.xxl)
    }

    private var pageIndicator: some View {
        HStack(spacing: 8) {
            ForEach(0..<3, id: \.self) { i in
                Capsule()
                    .fill(i == page
                          ? Theme.Palette.brandTeal
                          : Theme.Palette.strokeStrong)
                    .frame(width: i == page ? 22 : 7, height: 7)
                    .animation(Theme.Motion.standard, value: page)
            }
        }
    }

    private var primaryCTA: some View {
        Button {
            Haptics.impact()
            if page < 2 {
                withAnimation(Theme.Motion.standard) { page += 1 }
            } else {
                finish()
            }
        } label: {
            HStack {
                Text(page < 2 ? "Continue" : "Start diving")
                    .font(Theme.Type.headline(17))
                Image(systemName: page < 2 ? "arrow.right" : "water.waves")
                    .font(.system(size: 15, weight: .bold))
            }
            .foregroundStyle(Theme.Palette.deepOcean)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                Capsule().fill(Theme.accentGradient)
            )
            .shadow(color: Theme.Palette.brandTeal.opacity(0.5),
                    radius: 18, y: 8)
        }
        .buttonStyle(.plain)
    }

    private func finish() {
        Haptics.success()
        withAnimation(Theme.Motion.expressive) {
            hasOnboarded = true
        }
    }
}
