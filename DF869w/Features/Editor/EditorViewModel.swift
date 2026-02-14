//
//  EditorViewModel.swift
//  DF869w
//

import Foundation
import SwiftUI
import SwiftData
import Combine

struct EditorPageItem: Identifiable {
    let id: UUID
    var image: UIImage
    var filter: PageFilter
    var rotationDegrees: Int
}

@MainActor
final class EditorViewModel: ObservableObject {
    @Published var pageItems: [EditorPageItem] = []
    @Published var selectedIndex: Int = 0
    @Published var documentTitle: String = ""
    @Published var selectedFolderId: UUID?
    @Published var tags: [String] = []
    @Published var tagInput: String = ""
    @Published var enableOCR: Bool = true
    @Published var isSaving: Bool = false
    @Published var saveError: String?
    @Published var savedDocument: Document?

    var folders: [Folder] = []
    private let modelContext: ModelContext
    private let fileStorage: FileStorageServiceProtocol
    private let imageProcessing: ImageProcessingServiceProtocol
    private let defaultFolderId: UUID?

    init(
        modelContext: ModelContext,
        fileStorage: FileStorageServiceProtocol,
        imageProcessing: ImageProcessingServiceProtocol,
        defaultFolderId: UUID?,
        initialImages: [UIImage] = []
    ) {
        self.modelContext = modelContext
        self.fileStorage = fileStorage
        self.imageProcessing = imageProcessing
        self.defaultFolderId = defaultFolderId
        documentTitle = Self.defaultTitle()
        if !initialImages.isEmpty {
            pageItems = initialImages.enumerated().map { _, img in
                EditorPageItem(id: UUID(), image: img, filter: .original, rotationDegrees: 0)
            }
        }
    }

    private static func defaultTitle() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return "Scan \(formatter.string(from: Date()))"
    }

    func defaultScanTitle() -> String { Self.defaultTitle() }

    func loadFolders() {
        var descriptor = FetchDescriptor<Folder>(sortBy: [SortDescriptor(\.sortOrder)])
        folders = (try? modelContext.fetch(descriptor)) ?? []
        if selectedFolderId == nil, let first = folders.first(where: { $0.name != Folder.unsortedName }) ?? folders.first {
            selectedFolderId = first.id
        }
        if selectedFolderId == nil, let defaultId = defaultFolderId {
            selectedFolderId = defaultId
        }
    }

    func setPages(_ images: [UIImage]) {
        pageItems = images.enumerated().map { _, img in
            EditorPageItem(id: UUID(), image: img, filter: .original, rotationDegrees: 0)
        }
        if selectedIndex >= pageItems.count { selectedIndex = max(0, pageItems.count - 1) }
    }

    func applyFilter(_ filter: PageFilter, at index: Int) {
        guard index >= 0, index < pageItems.count else { return }
        pageItems[index].filter = filter
    }

    func rotatePage(at index: Int) {
        guard index >= 0, index < pageItems.count else { return }
        pageItems[index].rotationDegrees = (pageItems[index].rotationDegrees + 90) % 360
    }

    func removePage(at index: Int) {
        guard index >= 0, index < pageItems.count else { return }
        pageItems.remove(at: index)
        if selectedIndex >= pageItems.count { selectedIndex = max(0, pageItems.count - 1) }
        else if selectedIndex >= index && selectedIndex > 0 { selectedIndex -= 1 }
    }

    func movePage(from: Int, to: Int) {
        guard from >= 0, from < pageItems.count, to >= 0, to < pageItems.count else { return }
        let item = pageItems.remove(at: from)
        pageItems.insert(item, at: to)
        if selectedIndex == from { selectedIndex = to }
        else if selectedIndex > from && selectedIndex <= to { selectedIndex -= 1 }
        else if selectedIndex < from && selectedIndex >= to { selectedIndex += 1 }
    }

    func addPages(_ images: [UIImage]) {
        for img in images {
            pageItems.append(EditorPageItem(id: UUID(), image: img, filter: .original, rotationDegrees: 0))
        }
    }

    func addTag() {
        let t = tagInput.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !t.isEmpty, !tags.contains(t) else { return }
        tags.append(t)
        tagInput = ""
    }

    func removeTag(_ tag: String) {
        tags.removeAll { $0 == tag }
    }

    func processedImage(for item: EditorPageItem) -> UIImage {
        var img = item.image
        if item.rotationDegrees != 0 {
            img = rotateImage(img, degrees: item.rotationDegrees) ?? img
        }
        return imageProcessing.applyFilter(item.filter, to: img) ?? img
    }

    private func rotateImage(_ image: UIImage, degrees: Int) -> UIImage? {
        let radians = CGFloat(degrees) * .pi / 180
        let rotated = image.rotate(radians: Double(radians))
        return rotated
    }

    func save() async {
        guard !pageItems.isEmpty else {
            saveError = "No pages to save."
            return
        }
        isSaving = true
        saveError = nil
        defer { isSaving = false }

        let docId = UUID()
        let title = documentTitle.trimmingCharacters(in: .whitespaces).isEmpty ? defaultScanTitle() : documentTitle
        let folderId = selectedFolderId
        let ocrEnabled = enableOCR

        let folder = folders.first { $0.id == folderId }
        let document = Document(
            id: docId,
            title: title,
            folderId: folderId,
            tags: tags,
            pageCount: pageItems.count,
            ocrStatus: ocrEnabled ? .inProgress : .none,
            ocrLanguageCode: "en-US"
        )
        document.folder = folder
        modelContext.insert(document)

        do {
            var coverURL: URL?
            for (index, item) in pageItems.enumerated() {
                let processed = processedImage(for: item)
                let pageId = item.id
                let imageURL = try fileStorage.savePageImage(processed, documentId: docId, pageIndex: index, quality: 0.85)
                let thumb = imageProcessing.generateThumbnail(from: processed, maxSize: 200)
                var thumbURL: URL?
                if let thumb = thumb {
                    thumbURL = try fileStorage.saveThumbnail(thumb, documentId: docId, pageId: pageId, quality: 0.6)
                }
                if index == 0 { coverURL = thumbURL ?? imageURL }
                let page = Page(
                    id: pageId,
                    documentId: docId,
                    index: index,
                    imageFileURL: imageURL.path,
                    thumbnailFileURL: thumbURL?.path,
                    rotationDegrees: item.rotationDegrees,
                    appliedFilter: item.filter
                )
                page.document = document
                modelContext.insert(page)
            }
            document.coverThumbnailURL = coverURL?.path
            try modelContext.save()
            savedDocument = document
        } catch {
            saveError = error.localizedDescription
        }
    }
}
