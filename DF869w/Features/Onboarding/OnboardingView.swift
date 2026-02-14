//
//  OnboardingView.swift
//  DF869w
//

import SwiftUI

struct OnboardingView: View {
    var onComplete: () -> Void
    @State private var page: Int = 0

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $page) {
                welcomePage.tag(0)
                featuresPage.tag(1)
                permissionsPage.tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.easeInOut(duration: 0.25), value: page)

            pageIndicator
            PrimaryButton(
                page == 2 ? "Get started" : "Continue",
                icon: page == 2 ? "checkmark" : "arrow.right",
                action: {
                    if page < 2 { page += 1 } else { onComplete() }
                }
            )
            .padding(.horizontal, Theme.Spacing.lg)
            .padding(.bottom, Theme.Spacing.xl)
        }
        .background(Theme.Colors.primaryBackground)
    }

    private var welcomePage: some View {
        VStack(spacing: Theme.Spacing.lg) {
            Spacer()
            Image(systemName: "doc.viewfinder")
                .font(.system(size: 72))
                .foregroundStyle(Theme.Colors.accent)
            Text("DocLoom")
                .font(Theme.Typography.largeTitle)
                .foregroundStyle(Theme.Colors.primaryText)
            Text("Scan. Search. Organize.")
                .font(Theme.Typography.title2)
                .foregroundStyle(Theme.Colors.secondaryText)
            Text("Studio-grade scan quality. Everything on device.")
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.Colors.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            Spacer()
        }
    }

    private var featuresPage: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
            Spacer()
            Text("Features")
                .font(Theme.Typography.title)
                .foregroundStyle(Theme.Colors.primaryText)
            FeatureRow(icon: "crop", title: "Auto crop", subtitle: "Edge detection and perspective correction")
            FeatureRow(icon: "text.magnifyingglass", title: "OCR search", subtitle: "Find text inside your documents")
            FeatureRow(icon: "doc.fill", title: "Export PDF", subtitle: "Clean, shareable PDFs")
            Spacer()
        }
        .padding(Theme.Spacing.lg)
    }

    private var permissionsPage: some View {
        VStack(spacing: Theme.Spacing.lg) {
            Spacer()
            Image(systemName: "lock.shield")
                .font(.system(size: 56))
                .foregroundStyle(Theme.Colors.accentMuted)
            Text("Privacy first")
                .font(Theme.Typography.title)
                .foregroundStyle(Theme.Colors.primaryText)
            Text("We only ask for camera access when you scan. All processing happens on your device—nothing is sent to the cloud.")
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.Colors.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            Spacer()
        }
    }

    private var pageIndicator: some View {
        HStack(spacing: Theme.Spacing.xs) {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .fill(i == page ? Theme.Colors.accent : Theme.Colors.divider)
                    .frame(width: 8, height: 8)
            }
        }
        .padding(.bottom, Theme.Spacing.lg)
    }
}

struct FeatureRow: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.md) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(Theme.Colors.accent)
                .frame(width: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.primaryText)
                Text(subtitle)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.secondaryText)
            }
            Spacer()
        }
        .padding(Theme.Spacing.sm)
        .background(Theme.Colors.cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: Theme.CornerRadius.small))
    }
}
