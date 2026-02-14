//
//  RootView.swift
//  DF869w
//

import SwiftUI
import SwiftData

struct RootView: View {
    @AppStorage("DocLoom.hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @Query private var prefsList: [AppPreferences]

    private var prefs: AppPreferences? { prefsList.first }
    private var colorScheme: ColorScheme? {
        guard let p = prefs else { return nil }
        switch p.themeChoiceEnum {
        case .light: return .light
        case .dark: return .dark
        case .system: return nil
        }
    }

    var body: some View {
        Group {
            if hasCompletedOnboarding {
                DocLoomTabView()
            } else {
                OnboardingView {
                    hasCompletedOnboarding = true
                }
            }
        }
        .preferredColorScheme(colorScheme)
    }
}
