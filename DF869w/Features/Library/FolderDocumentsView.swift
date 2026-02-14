//
//  FolderDocumentsView.swift
//  DF869w
//

import SwiftUI
import SwiftData

struct FolderDocumentsView: View {
    let folder: Folder
    var onOpenDocument: (Document) -> Void
    var onScan: () -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var folderDocuments: [Document] = []

    private func loadDocuments() {
        let folderId = folder.id
        var descriptor = FetchDescriptor<Document>(
            predicate: #Predicate<Document> { $0.folderId == folderId },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        folderDocuments = (try? modelContext.fetch(descriptor)) ?? []
    }

    var body: some View {
        NavigationStack {
            Group {
                if folderDocuments.isEmpty {
                    EmptyStateView(
                        icon: "folder",
                        title: "No documents in \(folder.name)",
                        message: "Scan or move documents here.",
                        buttonTitle: "Scan document",
                        buttonAction: onScan
                    )
                } else {
                    List {
                        ForEach(folderDocuments, id: \.id) { doc in
                            DocumentRowView(document: doc) {
                                onOpenDocument(doc)
                            }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .background(Theme.Colors.primaryBackground)
            .navigationTitle(folder.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear { loadDocuments() }
        }
    }
}
