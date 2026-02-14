//
//  LibraryView.swift
//  DF869w
//

import SwiftUI
import SwiftData

struct LibraryView: View {
    @StateObject private var viewModel: LibraryViewModel
    @Binding var selectedTab: Int
    var onScan: () -> Void
    var onImportPhotos: () -> Void
    var onOpenDocument: (Document) -> Void
    var onOpenFolder: (Folder) -> Void

    init(
        modelContext: ModelContext,
        selectedTab: Binding<Int>,
        onScan: @escaping () -> Void,
        onImportPhotos: @escaping () -> Void,
        onOpenDocument: @escaping (Document) -> Void,
        onOpenFolder: @escaping (Folder) -> Void
    ) {
        _viewModel = StateObject(wrappedValue: LibraryViewModel(modelContext: modelContext))
        _selectedTab = selectedTab
        self.onScan = onScan
        self.onImportPhotos = onImportPhotos
        self.onOpenDocument = onOpenDocument
        self.onOpenFolder = onOpenFolder
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                    topActions
                    foldersSection
                    recentSection
                }
                .padding(Theme.Spacing.md)
            }
            .background(Theme.Colors.primaryBackground)
            .navigationTitle("Library")
            .onAppear {
                viewModel.loadFolders()
                viewModel.loadRecentDocuments()
            }
            .alert("Error", isPresented: $viewModel.showError) {
                Button("OK", role: .cancel) { viewModel.showError = false }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
            .sheet(isPresented: $viewModel.showCreateFolder) {
                createFolderSheet
            }
            .sheet(item: $viewModel.folderToRename) { folder in
                renameFolderSheet(folder)
            }
            .confirmationDialog("Delete folder?", isPresented: Binding(
                get: { viewModel.folderToDelete != nil },
                set: { if !$0 { viewModel.folderToDelete = nil } }
            )) {
                Button("Move documents to Unsorted and delete", role: .destructive) {
                    if let f = viewModel.folderToDelete { viewModel.deleteFolder(f) }
                }
                Button("Cancel", role: .cancel) { viewModel.folderToDelete = nil }
            } message: {
                Text("Documents in this folder will be moved to Unsorted.")
            }
        }
    }

    private var topActions: some View {
        VStack(spacing: Theme.Spacing.sm) {
            PrimaryButton("Scan document", icon: "doc.viewfinder", action: onScan)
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
            .accessibilityLabel("Import from Photos")
        }
    }

    private var foldersSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            SectionHeader(title: "Folders", actionTitle: "New folder") {
                viewModel.showCreateFolder = true
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: Theme.Spacing.sm)], spacing: Theme.Spacing.sm) {
                ForEach(viewModel.folders, id: \.id) { folder in
                    FolderCard(
                        folder: folder,
                        onTap: { onOpenFolder(folder) },
                        onRename: { viewModel.folderToRename = folder },
                        onDelete: { viewModel.folderToDelete = folder }
                    )
                }
            }
        }
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            SectionHeader(title: "Recent")
            if viewModel.recentDocuments.isEmpty {
                EmptyStateView(
                    icon: "doc.text",
                    title: "No documents yet",
                    message: "Scan or import your first document to see it here.",
                    buttonTitle: "Scan document",
                    buttonAction: onScan
                )
                .padding(.vertical, Theme.Spacing.md)
            } else {
                LazyVStack(spacing: Theme.Spacing.xs) {
                    ForEach(viewModel.recentDocuments, id: \.id) { doc in
                        DocumentRowView(document: doc) {
                            onOpenDocument(doc)
                        }
                    }
                }
            }
        }
    }

    private var createFolderSheet: some View {
        NavigationStack {
            Form {
                TextField("Folder name", text: $viewModel.newFolderName)
                    .accessibilityLabel("Folder name")
            }
            .navigationTitle("New folder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { viewModel.showCreateFolder = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") { viewModel.createFolder() }
                        .disabled(viewModel.newFolderName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func renameFolderSheet(_ folder: Folder) -> some View {
        RenameFolderSheet(
            folder: folder,
            onSave: { viewModel.renameFolder(folder, to: $0) },
            onCancel: { viewModel.folderToRename = nil }
        )
    }
}

private struct RenameFolderSheet: View {
    let folder: Folder
    let onSave: (String) -> Void
    let onCancel: () -> Void
    @State private var name: String = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Folder name", text: $name)
            }
            .navigationTitle("Rename folder")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear { name = folder.name }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { onSave(name) }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

private struct FolderCard: View {
    let folder: Folder
    let onTap: () -> Void
    let onRename: () -> Void
    let onDelete: () -> Void
    @State private var showMenu = false

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Image(systemName: "folder.fill")
                    .font(.title)
                    .foregroundStyle(Theme.Colors.accentMuted)
                Text(folder.name)
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.primaryText)
                    .lineLimit(1)
                Text("\((folder.documents ?? []).count) documents")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.secondaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Theme.Spacing.md)
            .background(Theme.Colors.cardSurface)
            .clipShape(RoundedRectangle(cornerRadius: Theme.CornerRadius.medium))
            .shadow(color: .black.opacity(0.06), radius: 6, x: 0, y: 2)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button("Rename", action: onRename)
            if folder.name != Folder.unsortedName {
                Button("Delete", role: .destructive, action: onDelete)
            }
        }
        .accessibilityLabel("Folder \(folder.name)")
        .accessibilityHint("\( (folder.documents ?? []).count) documents")
    }
}

struct DocumentRowView: View {
    let document: Document
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: Theme.Spacing.md) {
                DocumentThumbnailView(document: document)
                    .frame(width: 56, height: 72)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.CornerRadius.small))
                VStack(alignment: .leading, spacing: 2) {
                    Text(document.title)
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.primaryText)
                        .lineLimit(1)
                    Text(document.updatedAt, style: .date)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.secondaryText)
                    Text("\(document.pageCount) page\(document.pageCount == 1 ? "" : "s")")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.secondaryText)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(Theme.Colors.secondaryText)
            }
            .padding(Theme.Spacing.sm)
            .background(Theme.Colors.cardSurface)
            .clipShape(RoundedRectangle(cornerRadius: Theme.CornerRadius.small))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(document.title), \(document.pageCount) pages")
    }
}

struct DocumentThumbnailView: View {
    let document: Document

    var body: some View {
        Group {
            if let path = document.coverThumbnailURL, FileManager.default.fileExists(atPath: path),
               let data = try? Data(contentsOf: URL(fileURLWithPath: path)), let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                Image(systemName: "doc.fill")
                    .font(.title)
                    .foregroundStyle(Theme.Colors.secondaryText)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Theme.Colors.secondaryBackground)
            }
        }
    }
}

