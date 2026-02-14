//
//  SearchIndexServiceTests.swift
//  DF869wTests
//

import Testing
import SwiftData
@testable import DF869w

@Suite("SearchIndexService")
struct SearchIndexServiceTests {

    @Test func searchReturnsMatchFromDocumentTitle() throws {
        let container = try ModelContainer(
            for: Document.self, Folder.self, Page.self, AppPreferences.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = ModelContext(container)
        let folder = Folder(name: "Work", sortOrder: 0)
        context.insert(folder)
        let doc = Document(title: "Invoice 2024", folderId: folder.id, tags: [])
        doc.folder = folder
        context.insert(doc)
        let page = Page(documentId: doc.id, index: 0, imageFileURL: "/tmp/p1.jpg", recognizedText: "Total 100 dollars")
        page.document = doc
        context.insert(page)
        try context.save()

        let service = SearchIndexService()
        let results = try service.search(query: "Invoice", context: context)
        #expect(results.count == 1)
        #expect(results[0].documentTitle == "Invoice 2024")
    }

    @Test func searchReturnsMatchFromOCRText() throws {
        let container = try ModelContainer(
            for: Document.self, Folder.self, Page.self, AppPreferences.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = ModelContext(container)
        let folder = Folder(name: "Receipts", sortOrder: 0)
        context.insert(folder)
        let doc = Document(title: "Scan 2024", folderId: folder.id, tags: [])
        doc.folder = folder
        context.insert(doc)
        let page = Page(documentId: doc.id, index: 0, imageFileURL: "/tmp/p1.jpg", recognizedText: "Coffee shop receipt Total 5.99")
        page.document = doc
        context.insert(page)
        try context.save()

        let service = SearchIndexService()
        let results = try service.search(query: "Coffee", context: context)
        #expect(results.count == 1)
        #expect(results[0].snippet?.contains("Coffee") == true)
    }

    @Test func searchReturnsEmptyForNoMatch() throws {
        let container = try ModelContainer(
            for: Document.self, Folder.self, Page.self, AppPreferences.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = ModelContext(container)
        let doc = Document(title: "Notes", folderId: nil, tags: [])
        context.insert(doc)
        try context.save()

        let service = SearchIndexService()
        let results = try service.search(query: "xyznonexistent", context: context)
        #expect(results.isEmpty)
    }
}
