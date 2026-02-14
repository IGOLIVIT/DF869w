//
//  Folder.swift
//  DF869w
//

import Foundation
import SwiftData

@Model
final class Folder {
    @Attribute(.unique) var id: UUID
    var createdAt: Date
    var name: String
    var sortOrder: Int

    @Relationship(deleteRule: .nullify, inverse: \Document.folder)
    var documents: [Document]?

    init(id: UUID = UUID(), createdAt: Date = Date(), name: String, sortOrder: Int = 0) {
        self.id = id
        self.createdAt = createdAt
        self.name = name
        self.sortOrder = sortOrder
    }
}

extension Folder {
    static let unsortedName = "Unsorted"
    static let defaultFolderNames = ["Personal", "Work", "Receipts", "Study"]
}
