//
//  AppPreferences.swift
//  DF869w
//

import Foundation
import SwiftData

enum ThemeChoice: String, Codable, CaseIterable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"
}

@Model
final class AppPreferences {
    @Attribute(.unique) var id: UUID
    var themeChoice: String
    var defaultFolderId: UUID?
    var ocrEnabledByDefault: Bool
    var ocrLanguage: String
    var remindersEnabled: Bool
    var exportDefaultPDF: Bool

    init(
        id: UUID = UUID(),
        themeChoice: ThemeChoice = .system,
        defaultFolderId: UUID? = nil,
        ocrEnabledByDefault: Bool = true,
        ocrLanguage: String = "en-US",
        remindersEnabled: Bool = false,
        exportDefaultPDF: Bool = true
    ) {
        self.id = id
        self.themeChoice = themeChoice.rawValue
        self.defaultFolderId = defaultFolderId
        self.ocrEnabledByDefault = ocrEnabledByDefault
        self.ocrLanguage = ocrLanguage
        self.remindersEnabled = remindersEnabled
        self.exportDefaultPDF = exportDefaultPDF
    }

    var themeChoiceEnum: ThemeChoice {
        get { ThemeChoice(rawValue: themeChoice) ?? .system }
        set { themeChoice = newValue.rawValue }
    }
}
