//
//  FileStorageServiceTests.swift
//  DF869wTests
//

import Testing
import UIKit
@testable import DF869w

@Suite("FileStorageService")
struct FileStorageServiceTests {

    @Test func documentsDirectoryExists() {
        let service = FileStorageService()
        let url = service.docLoomDocumentsURL()
        #expect(FileManager.default.fileExists(atPath: url.path))
    }

    @Test func saveAndReadPageImage() throws {
        let service = FileStorageService()
        let image = try createTestImage()
        let docId = UUID()
        let url = try service.savePageImage(image, documentId: docId, pageIndex: 0)
        #expect(service.fileExists(at: url))
        let read = try Data(contentsOf: url)
        #expect(!read.isEmpty)
        try? FileManager.default.removeItem(at: service.docLoomDocumentsURL().appendingPathComponent(docId.uuidString))
    }

    @Test func deleteDocumentFilesRemovesFolder() throws {
        let service = FileStorageService()
        let image = try createTestImage()
        let docId = UUID()
        let pageId = UUID()
        _ = try service.savePageImage(image, documentId: docId, pageIndex: 0)
        _ = try service.saveThumbnail(image, documentId: docId, pageId: pageId)
        try service.deleteDocumentFiles(documentId: docId, pageIds: [pageId])
        let docDir = service.docLoomDocumentsURL().appendingPathComponent(docId.uuidString)
        #expect(!FileManager.default.fileExists(atPath: docDir.path))
    }

    private func createTestImage() throws -> UIImage {
        let size = CGSize(width: 10, height: 10)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
        }
    }
}
