//
//  PhotoPickerSheet.swift
//  DF869w
//

import SwiftUI
import PhotosUI

struct PhotoPickerSheet: View {
    var onPick: ([UIImage]) -> Void
    var onCancel: () -> Void
    @State private var selectedItems: [PhotosPickerItem] = []
    @State private var loadedImages: [UIImage] = []
    @State private var isLoading = false

    var body: some View {
        NavigationStack {
            VStack {
                PhotosPicker(
                    selection: $selectedItems,
                    maxSelectionCount: 50,
                    matching: .images
                ) {
                    Label("Select photos", systemImage: "photo.on.rectangle.angled")
                }
                .onChange(of: selectedItems) { _, new in
                    loadImages(from: new)
                }
                if isLoading {
                    ProgressView("Loading...")
                        .padding()
                }
                if !loadedImages.isEmpty {
                    Text("\(loadedImages.count) photo(s) selected")
                        .font(Theme.Typography.headline)
                    PrimaryButton("Use as document pages", action: {
                        onPick(loadedImages)
                    })
                    .padding()
                }
                Spacer()
            }
            .padding()
            .navigationTitle("Import from Photos")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                }
            }
        }
    }

    private func loadImages(from items: [PhotosPickerItem]) {
        isLoading = true
        Task {
            var images: [UIImage] = []
            for item in items {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let img = UIImage(data: data) {
                    images.append(img)
                }
            }
            await MainActor.run {
                loadedImages = images
                isLoading = false
            }
        }
    }
}
