//
//  LibraryViewModel.swift
//  DF869w
//

import Foundation
import SwiftData
import Combine

@MainActor
final class LibraryViewModel: ObservableObject {
    @Published var folders: [Folder] = []
    @Published var recentDocuments: [Document] = []
    @Published var showCreateFolder = false
    @Published var newFolderName = ""
    @Published var folderToRename: Folder?
    @Published var folderToDelete: Folder?
    @Published var errorMessage: String?
    @Published var showError = false

    private let modelContext: ModelContext
    private let maxRecent = 12

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func loadFolders() {
        var descriptor = FetchDescriptor<Folder>(sortBy: [SortDescriptor(\.sortOrder)])
        folders = (try? modelContext.fetch(descriptor)) ?? []
    }

    func loadRecentDocuments() {
        var descriptor = FetchDescriptor<Document>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)])
        descriptor.fetchLimit = maxRecent
        recentDocuments = (try? modelContext.fetch(descriptor)) ?? []
    }

    func createFolder() {
        let name = newFolderName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        let maxOrder = folders.map(\.sortOrder).max() ?? -1
        let folder = Folder(name: name, sortOrder: maxOrder + 1)
        modelContext.insert(folder)
        try? modelContext.save()
        newFolderName = ""
        showCreateFolder = false
        loadFolders()
    }

    func renameFolder(_ folder: Folder, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        folder.name = trimmed
        try? modelContext.save()
        folderToRename = nil
        loadFolders()
    }

    func deleteFolder(_ folder: Folder) {
        guard let unsorted = folders.first(where: { $0.name == Folder.unsortedName }) else {
            errorMessage = "Unsorted folder not found."
            showError = true
            return
        }
        for doc in folder.documents ?? [] {
            doc.folderId = unsorted.id
            doc.folder = unsorted
        }
        modelContext.delete(folder)
        try? modelContext.save()
        folderToDelete = nil
        loadFolders()
        loadRecentDocuments()
    }

    func setError(_ message: String) {
        errorMessage = message
        showError = true
    }
}
