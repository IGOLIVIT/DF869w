//
//  FileStorageService.swift
//  DF869w
//

import Foundation
import UIKit
import UniformTypeIdentifiers

protocol FileStorageServiceProtocol: Sendable {
    func documentsDirectory() -> URL
    func docLoomDocumentsURL() -> URL
    func docLoomThumbnailsURL() -> URL
    func savePageImage(_ image: UIImage, documentId: UUID, pageIndex: Int, quality: CGFloat) throws -> URL
    func saveThumbnail(_ image: UIImage, documentId: UUID, pageId: UUID, quality: CGFloat) throws -> URL
    func pageImageURL(documentId: UUID, pageIndex: Int) -> URL
    func thumbnailURL(documentId: UUID, pageId: UUID) -> URL
    func deleteDocumentFiles(documentId: UUID, pageIds: [UUID]) throws
    func fileExists(at url: URL) -> Bool
    func diskUsageForDocuments() throws -> Int64
    func clearThumbnailCache() throws
}

final class FileStorageService: FileStorageServiceProtocol, @unchecked Sendable {
    private let fileManager = FileManager.default
    private let jpegQuality: CGFloat = 0.85
    private let thumbnailQuality: CGFloat = 0.6

    func documentsDirectory() -> URL {
        fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    func docLoomDocumentsURL() -> URL {
        let url = documentsDirectory().appendingPathComponent("DocLoom/Documents", isDirectory: true)
        try? fileManager.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    func docLoomThumbnailsURL() -> URL {
        let url = documentsDirectory().appendingPathComponent("DocLoom/Thumbnails", isDirectory: true)
        try? fileManager.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    func savePageImage(_ image: UIImage, documentId: UUID, pageIndex: Int, quality: CGFloat = 0.85) throws -> URL {
        let docDir = docLoomDocumentsURL().appendingPathComponent(documentId.uuidString, isDirectory: true)
        try fileManager.createDirectory(at: docDir, withIntermediateDirectories: true)
        let fileName = String(format: "page_%03d.jpg", pageIndex + 1)
        let fileURL = docDir.appendingPathComponent(fileName)
        guard let data = image.jpegData(compressionQuality: quality) else {
            throw FileStorageError.jpegCompressionFailed
        }
        try data.write(to: fileURL, options: .atomic)
        return fileURL
    }

    func saveThumbnail(_ image: UIImage, documentId: UUID, pageId: UUID, quality: CGFloat = 0.6) throws -> URL {
        let thumbDir = docLoomThumbnailsURL()
        let fileName = "\(documentId.uuidString)_\(pageId.uuidString).jpg"
        let fileURL = thumbDir.appendingPathComponent(fileName)
        guard let data = image.jpegData(compressionQuality: quality) else {
            throw FileStorageError.jpegCompressionFailed
        }
        try data.write(to: fileURL, options: .atomic)
        return fileURL
    }

    func pageImageURL(documentId: UUID, pageIndex: Int) -> URL {
        let docDir = docLoomDocumentsURL().appendingPathComponent(documentId.uuidString, isDirectory: true)
        let fileName = String(format: "page_%03d.jpg", pageIndex + 1)
        return docDir.appendingPathComponent(fileName)
    }

    func thumbnailURL(documentId: UUID, pageId: UUID) -> URL {
        docLoomThumbnailsURL().appendingPathComponent("\(documentId.uuidString)_\(pageId.uuidString).jpg")
    }

    func deleteDocumentFiles(documentId: UUID, pageIds: [UUID]) throws {
        let docDir = docLoomDocumentsURL().appendingPathComponent(documentId.uuidString, isDirectory: true)
        if fileManager.fileExists(atPath: docDir.path) {
            try fileManager.removeItem(at: docDir)
        }
        for pageId in pageIds {
            let thumbURL = thumbnailURL(documentId: documentId, pageId: pageId)
            if fileManager.fileExists(atPath: thumbURL.path) {
                try fileManager.removeItem(at: thumbURL)
            }
        }
    }

    func fileExists(at url: URL) -> Bool {
        fileManager.fileExists(atPath: url.path)
    }

    func diskUsageForDocuments() throws -> Int64 {
        let docsURL = docLoomDocumentsURL()
        let thumbsURL = docLoomThumbnailsURL()
        var total: Int64 = 0
        if let enumerator = fileManager.enumerator(at: docsURL, includingPropertiesForKeys: [.fileSizeKey]) {
            for case let url as URL in enumerator {
                let resource = try url.resourceValues(forKeys: [.fileSizeKey])
                total += Int64(resource.fileSize ?? 0)
            }
        }
        if let enumerator = fileManager.enumerator(at: thumbsURL, includingPropertiesForKeys: [.fileSizeKey]) {
            for case let url as URL in enumerator {
                let resource = try url.resourceValues(forKeys: [.fileSizeKey])
                total += Int64(resource.fileSize ?? 0)
            }
        }
        return total
    }

    func clearThumbnailCache() throws {
        let thumbsURL = docLoomThumbnailsURL()
        let contents = try fileManager.contentsOfDirectory(at: thumbsURL, includingPropertiesForKeys: nil)
        for url in contents {
            try fileManager.removeItem(at: url)
        }
    }
}

enum FileStorageError: LocalizedError {
    case jpegCompressionFailed
    case writeFailed(Error)

    var errorDescription: String? {
        switch self {
        case .jpegCompressionFailed: return "Failed to compress image."
        case .writeFailed(let e): return "Failed to save file: \(e.localizedDescription)"
        }
    }
}
