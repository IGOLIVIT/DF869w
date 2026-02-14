//
//  Theme.swift
//  DF869w
//
//  DocLoom design tokens — single source for colors and layout.
//

import SwiftUI

enum Theme {
    // MARK: - Spacing (pt)
    enum Spacing {
        static let xxs: CGFloat = 4
        static let xs: CGFloat = 8
        static let sm: CGFloat = 12
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
    }

    // MARK: - Corner radius
    enum CornerRadius {
        static let small: CGFloat = 12
        static let medium: CGFloat = 16
        static let large: CGFloat = 24
    }

    // MARK: - Typography
    enum Typography {
        static let largeTitle = Font.largeTitle.weight(.bold)
        static let title = Font.title.weight(.semibold)
        static let title2 = Font.title2.weight(.semibold)
        static let title3 = Font.title3.weight(.medium)
        static let headline = Font.headline
        static let body = Font.body
        static let callout = Font.callout
        static let subheadline = Font.subheadline
        static let footnote = Font.footnote
        static let caption = Font.caption
    }

    // MARK: - Semantic colors (from Assets)
    enum Colors {
        static let primaryBackground = Color("PrimaryBackground")
        static let secondaryBackground = Color("SecondaryBackground")
        static let cardSurface = Color("CardSurface")
        static let primaryText = Color("PrimaryText")
        static let secondaryText = Color("SecondaryText")
        static let accent = Color("Accent")
        static let accentMuted = Color("AccentMuted")
        static let divider = Color("Divider")
        static let success = Color("Success")
        static let warning = Color("Warning")
        static let danger = Color("Danger")
    }
}
