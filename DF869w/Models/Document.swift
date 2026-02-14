//
//  Document.swift
//  DF869w
//

import Foundation
import SwiftData

enum OCRStatus: String, Codable {
    case none
    case inProgress
    case done
    case failed
}

@Model
final class Document {
    @Attribute(.unique) var id: UUID
    var createdAt: Date
    var updatedAt: Date
    var title: String
    var folderId: UUID?
    var tags: [String]
    var pageCount: Int
    var coverThumbnailURL: String?
    var ocrStatus: String
    var ocrLanguageCode: String
    var ocrIndexedAt: Date?

    @Relationship(deleteRule: .cascade, inverse: \Page.document)
    var pages: [Page]?

    var folder: Folder?

    init(
        id: UUID = UUID(),
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        title: String,
        folderId: UUID? = nil,
        tags: [String] = [],
        pageCount: Int = 0,
        coverThumbnailURL: String? = nil,
        ocrStatus: OCRStatus = .none,
        ocrLanguageCode: String = "en-US",
        ocrIndexedAt: Date? = nil
    ) {
        self.id = id
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.title = title
        self.folderId = folderId
        self.tags = tags
        self.pageCount = pageCount
        self.coverThumbnailURL = coverThumbnailURL
        self.ocrStatus = ocrStatus.rawValue
        self.ocrLanguageCode = ocrLanguageCode
        self.ocrIndexedAt = ocrIndexedAt
    }

    var ocrStatusEnum: OCRStatus {
        get { OCRStatus(rawValue: ocrStatus) ?? .none }
        set { ocrStatus = newValue.rawValue }
    }
}
