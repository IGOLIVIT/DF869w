//
//  SectionHeader.swift
//  DF869w
//

import SwiftUI

struct SectionHeader: View {
    let title: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        HStack {
            Text(title)
                .font(Theme.Typography.title3)
                .foregroundStyle(Theme.Colors.primaryText)

            Spacer()

            if let actionTitle = actionTitle, let action = action {
                Button(action: action) {
                    Text(actionTitle)
                        .font(Theme.Typography.subheadline.weight(.medium))
                        .foregroundStyle(Theme.Colors.accent)
                }
                .accessibilityLabel(actionTitle)
            }
        }
        .padding(.horizontal, Theme.Spacing.xxs)
    }
}
