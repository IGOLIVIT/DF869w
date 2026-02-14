//
//  SearchIndexService.swift
//  DF869w
//

import Foundation
import SwiftData

struct SearchMatch: Sendable {
    let documentId: UUID
    let documentTitle: String
    let folderName: String?
    let tags: [String]
    let snippet: String?
    let pageIndex: Int?
}

protocol SearchIndexServiceProtocol: Sendable {
    func indexDocument(documentId: UUID, title: String, folderName: String?, tags: [String], pageTexts: [String]) async
    func removeDocument(documentId: UUID) async
    func search(query: String, context: ModelContext) throws -> [SearchMatch]
}

final class SearchIndexService: SearchIndexServiceProtocol, @unchecked Sendable {
    func indexDocument(documentId: UUID, title: String, folderName: String?, tags: [String], pageTexts: [String]) async {
        // Indexing is done via SwiftData; we search directly on Document/Page.
        // This method can trigger a re-fetch or update ocrIndexedAt elsewhere.
        // No separate index store required for correctness; search runs on ModelContext.
        await MainActor.run { }
    }

    func removeDocument(documentId: UUID) async {
        await MainActor.run { }
    }

    func search(query: String, context: ModelContext) throws -> [SearchMatch] {
        let lower = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if lower.isEmpty { return [] }

        let docDescriptor = FetchDescriptor<Document>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        let documents = try context.fetch(docDescriptor)
        var results: [SearchMatch] = []

        for doc in documents {
            var matched = false
            var snippet: String?
            var pageIndex: Int?

            if doc.title.lowercased().contains(lower) {
                matched = true
                snippet = doc.title
            }
            if let folder = doc.folder, folder.name.lowercased().contains(lower) {
                matched = true
                if snippet == nil { snippet = folder.name }
            }
            for tag in doc.tags where tag.lowercased().contains(lower) {
                matched = true
                if snippet == nil { snippet = tag }
            }

            let pages = (doc.pages ?? []).sorted { $0.index < $1.index }
            for page in pages {
                if let text = page.recognizedText, !text.isEmpty, text.lowercased().contains(lower) {
                    matched = true
                    let line = text.components(separatedBy: .newlines).first { $0.lowercased().contains(lower) } ?? String(text.prefix(200))
                    snippet = line
                    pageIndex = page.index
                    break
                }
            }

            if matched {
                results.append(SearchMatch(
                    documentId: doc.id,
                    documentTitle: doc.title,
                    folderName: doc.folder?.name,
                    tags: doc.tags,
                    snippet: snippet,
                    pageIndex: pageIndex
                ))
            }
        }

        return results
    }
}

// Sort pages by index and enumerate with index
private extension Array where Element == Page {
    func sorted(by compare: (Int, Int) -> Bool) -> [(Int, Page)] {
        sorted { compare($0.index, $1.index) }.enumerated().map { ($0.offset, $0.element) }
    }
}
