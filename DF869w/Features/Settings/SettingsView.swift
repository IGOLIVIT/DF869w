//
//  SettingsView.swift
//  DF869w
//

import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var prefsList: [AppPreferences]
    @State private var showDeleteAllConfirm = false
    @State private var storageUsage: String = "Calculating..."
    @State private var themeChoice: ThemeChoice = .system
    @State private var ocrLanguage: String = "en-US"
    @State private var remindersEnabled: Bool = false
    @State private var defaultFolderId: UUID?
    @State private var exportDefaultPDF: Bool = true
    @Query(sort: \Folder.sortOrder) private var folders: [Folder]

    private var prefs: AppPreferences? { prefsList.first }

    var body: some View {
        NavigationStack {
            Form {
                themeSection
                defaultFolderSection
                ocrSection
                exportSection
                remindersSection
                storageSection
                privacySection
                dangerSection
            }
            .navigationTitle("Settings")
            .onAppear {
                loadPrefs()
                updateStorageUsage()
            }
            .onChange(of: themeChoice) { _, v in applyTheme(v) }
            .onChange(of: ocrLanguage) { _, v in prefs?.ocrLanguage = v; try? modelContext.save() }
            .onChange(of: remindersEnabled) { _, v in
                prefs?.remindersEnabled = v
                try? modelContext.save()
                NotificationService().scheduleWeeklyReminder(enabled: v)
            }
            .onChange(of: defaultFolderId) { _, v in prefs?.defaultFolderId = v; try? modelContext.save() }
            .onChange(of: exportDefaultPDF) { _, v in prefs?.exportDefaultPDF = v; try? modelContext.save() }
            .confirmationDialog("Delete all documents?", isPresented: $showDeleteAllConfirm, titleVisibility: .visible) {
                Button("Delete all", role: .destructive) { deleteAllDocuments() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This cannot be undone. All documents and files will be removed.")
            }
        }
    }

    private var themeSection: some View {
        Section("Appearance") {
            Picker("Theme", selection: $themeChoice) {
                ForEach(ThemeChoice.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
        }
    }

    private var defaultFolderSection: some View {
        Section("Default folder") {
            Picker("New scans save to", selection: $defaultFolderId) {
                Text("Select").tag(nil as UUID?)
                ForEach(folders, id: \.id) { Text($0.name).tag($0.id as UUID?) }
            }
        }
    }

    private var ocrSection: some View {
        Section("OCR") {
            Picker("Language", selection: $ocrLanguage) {
                Text("English").tag("en-US")
                Text("Russian").tag("ru-RU")
                Text("German").tag("de-DE")
            }
        }
    }

    private var exportSection: some View {
        Section("Export") {
            Toggle("Default to PDF", isOn: $exportDefaultPDF)
        }
    }

    private var remindersSection: some View {
        Section("Reminders") {
            Toggle("Weekly scan reminder", isOn: $remindersEnabled)
        }
    }

    private var storageSection: some View {
        Section("Storage") {
            HStack {
                Text("Documents & thumbnails")
                Spacer()
                Text(storageUsage)
                    .foregroundStyle(Theme.Colors.secondaryText)
            }
            Button("Clear thumbnail cache") {
                try? FileStorageService().clearThumbnailCache()
                updateStorageUsage()
            }
        }
    }

    private var privacySection: some View {
        Section {
            Text("All data stays on your device. No documents are sent to any server.")
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.secondaryText)
        } header: {
            Text("Privacy")
        }
    }

    private var dangerSection: some View {
        Section {
            Button("Delete all documents", role: .destructive) {
                showDeleteAllConfirm = true
            }
        }
    }

    private func loadPrefs() {
        guard let p = prefs else { return }
        themeChoice = p.themeChoiceEnum
        ocrLanguage = p.ocrLanguage
        remindersEnabled = p.remindersEnabled
        defaultFolderId = p.defaultFolderId
        exportDefaultPDF = p.exportDefaultPDF
    }

    private func applyTheme(_ choice: ThemeChoice) {
        prefs?.themeChoice = choice.rawValue
        try? modelContext.save()
        // Actual UI theme is applied by the app based on prefs
    }

    private func updateStorageUsage() {
        Task {
            let bytes = (try? FileStorageService().diskUsageForDocuments()) ?? 0
            let formatter = ByteCountFormatter()
            formatter.countStyle = .file
            await MainActor.run {
                storageUsage = formatter.string(fromByteCount: Int64(bytes))
            }
        }
    }

    private func deleteAllDocuments() {
        var descriptor = FetchDescriptor<Document>()
        let documents = (try? modelContext.fetch(descriptor)) ?? []
        let fileStorage = FileStorageService()
        for doc in documents {
            let pageIds = (doc.pages ?? []).map(\.id)
            try? fileStorage.deleteDocumentFiles(documentId: doc.id, pageIds: pageIds)
            modelContext.delete(doc)
        }
        try? modelContext.save()
        updateStorageUsage()
    }
}
