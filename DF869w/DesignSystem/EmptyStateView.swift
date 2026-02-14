//
//  EmptyStateView.swift
//  DF869w
//

import SwiftUI

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    let buttonTitle: String?
    let buttonAction: (() -> Void)?

    init(
        icon: String = "doc.viewfinder",
        title: String,
        message: String,
        buttonTitle: String? = "Scan document",
        buttonAction: (() -> Void)? = nil
    ) {
        self.icon = icon
        self.title = title
        self.message = message
        self.buttonTitle = buttonTitle
        self.buttonAction = buttonAction
    }

    var body: some View {
        VStack(spacing: Theme.Spacing.lg) {
            Image(systemName: icon)
                .font(.system(size: 56))
                .foregroundStyle(Theme.Colors.accentMuted)
                .accessibilityHidden(true)

            VStack(spacing: Theme.Spacing.xs) {
                Text(title)
                    .font(Theme.Typography.title2)
                    .foregroundStyle(Theme.Colors.primaryText)
                    .multilineTextAlignment(.center)

                Text(message)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.secondaryText)
                    .multilineTextAlignment(.center)
            }

            if let buttonTitle = buttonTitle, let buttonAction = buttonAction {
                PrimaryButton(buttonTitle, icon: "doc.viewfinder", action: buttonAction)
                    .padding(.horizontal, Theme.Spacing.xl)
            }
        }
        .padding(Theme.Spacing.xl)
    }
}

#Preview {
    EmptyStateView(
        title: "No documents yet",
        message: "Scan your first document to get started.",
        buttonTitle: "Scan document",
        buttonAction: {}
    )
}
