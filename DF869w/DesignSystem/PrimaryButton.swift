//
//  PrimaryButton.swift
//  DF869w
//

import SwiftUI

struct PrimaryButton: View {
    let title: String
    let icon: String?
    let action: () -> Void
    var style: Style = .primary
    var isLoading: Bool = false

    enum Style {
        case primary
        case secondary
    }

    init(
        _ title: String,
        icon: String? = nil,
        style: Style = .primary,
        isLoading: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.style = style
        self.isLoading = isLoading
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.Spacing.xs) {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: style == .primary ? .white : Theme.Colors.accent))
                        .scaleEffect(0.9)
                } else {
                    if let icon = icon {
                        Image(systemName: icon)
                            .font(.body.weight(.semibold))
                    }
                    Text(title)
                        .font(Theme.Typography.headline)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 44)
            .padding(.horizontal, Theme.Spacing.md)
            .background(backgroundColor)
            .foregroundStyle(foregroundColor)
            .clipShape(RoundedRectangle(cornerRadius: Theme.CornerRadius.small))
        }
        .buttonStyle(.plain)
        .disabled(isLoading)
        .accessibilityLabel(title)
        .accessibilityHint(style == .primary ? "Primary action" : "Secondary action")
    }

    private var backgroundColor: Color {
        switch style {
        case .primary: return Theme.Colors.accent
        case .secondary: return Theme.Colors.secondaryBackground
        }
    }

    private var foregroundColor: Color {
        switch style {
        case .primary: return .white
        case .secondary: return Theme.Colors.accent
        }
    }
}

#Preview {
    VStack(spacing: 16) {
        PrimaryButton("Scan document", icon: "doc.viewfinder", action: {})
        PrimaryButton("Cancel", icon: "xmark", style: .secondary, action: {})
    }
    .padding()
}
