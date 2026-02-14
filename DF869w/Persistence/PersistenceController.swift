//
//  PersistenceController.swift
//  DF869w
//

import SwiftData
import Foundation

enum PersistenceController {
    static let shared: ModelContainer = {
        let schema = Schema([
            Folder.self,
            Document.self,
            Page.self,
            AppPreferences.self
        ])
        let config = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false
        )
        do {
            let container = try ModelContainer(for: schema, configurations: [config])
            seedDefaultDataIfNeeded(container: container)
            return container
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    static func seedDefaultDataIfNeeded(container: ModelContainer) {
        let context = ModelContext(container)
        var needsSeed = false

        let folderDesc = FetchDescriptor<Folder>()
        let folderCount = (try? context.fetchCount(folderDesc)) ?? 0
        if folderCount == 0 {
            needsSeed = true
        }

        let prefsDesc = FetchDescriptor<AppPreferences>()
        let prefsCount = (try? context.fetchCount(prefsDesc)) ?? 0
        if prefsCount == 0 {
            needsSeed = true
        }

        guard needsSeed else { return }

        if folderCount == 0 {
            for (index, name) in Folder.defaultFolderNames.enumerated() {
                let folder = Folder(name: name, sortOrder: index)
                context.insert(folder)
            }
            let unsorted = Folder(name: Folder.unsortedName, sortOrder: Folder.defaultFolderNames.count)
            context.insert(unsorted)
        }

        if prefsCount == 0 {
            let prefs = AppPreferences()
            context.insert(prefs)
        }

        try? context.save()
    }
}
