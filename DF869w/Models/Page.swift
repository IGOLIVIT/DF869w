//
//  Page.swift
//  DF869w
//

import Foundation
import SwiftData

enum PageFilter: String, Codable, CaseIterable {
    case original = "Original"
    case colorEnhance = "Color Enhance"
    case grayscale = "Grayscale"
    case blackAndWhite = "Black & White"
}

@Model
final class Page {
    @Attribute(.unique) var id: UUID
    var documentId: UUID
    var index: Int
    var imageFileURL: String
    var thumbnailFileURL: String?
    var recognizedText: String?
    var rotationDegrees: Int
    var appliedFilter: String

    var document: Document?

    init(
        id: UUID = UUID(),
        documentId: UUID,
        index: Int,
        imageFileURL: String,
        thumbnailFileURL: String? = nil,
        recognizedText: String? = nil,
        rotationDegrees: Int = 0,
        appliedFilter: PageFilter = .original
    ) {
        self.id = id
        self.documentId = documentId
        self.index = index
        self.imageFileURL = imageFileURL
        self.thumbnailFileURL = thumbnailFileURL
        self.recognizedText = recognizedText
        self.rotationDegrees = rotationDegrees
        self.appliedFilter = appliedFilter.rawValue
    }

    var filterEnum: PageFilter {
        get { PageFilter(rawValue: appliedFilter) ?? .original }
        set { appliedFilter = newValue.rawValue }
    }
}
