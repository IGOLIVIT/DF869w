//
//  ScanView.swift
//  DF869w
//

import SwiftUI

struct ScanView: View {
    var onScanTapped: () -> Void
    var onImportPhotos: () -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: Theme.Spacing.xl) {
                Spacer()
                Image(systemName: "doc.viewfinder")
                    .font(.system(size: 80))
                    .foregroundStyle(Theme.Colors.accentMuted)
                Text("Scan. Search. Organize.")
                    .font(Theme.Typography.largeTitle)
                    .foregroundStyle(Theme.Colors.primaryText)
                    .multilineTextAlignment(.center)
                Text("Turn paper into searchable PDFs in seconds.")
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.secondaryText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                Spacer()
                VStack(spacing: Theme.Spacing.sm) {
                    PrimaryButton("Scan document", icon: "doc.viewfinder", action: onScanTapped)
                    Button(action: onImportPhotos) {
                        HStack {
                            Image(systemName: "photo.on.rectangle.angled")
                            Text("Import from Photos")
                        }
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.accent)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                }
                .padding(Theme.Spacing.md)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.Colors.primaryBackground)
            .navigationTitle("Scan")
            .accessibilityLabel("Scan tab")
        }
    }
}
