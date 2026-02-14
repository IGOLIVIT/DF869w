//
//  DocumentViewerView.swift
//  DF869w
//

import SwiftUI
import SwiftData

struct DocumentViewerView: View {
    let document: Document
    var initialPageIndex: Int?
    var searchHighlight: String?
    var onDismiss: () -> Void
    @Environment(\.modelContext) private var modelContext
    @State private var currentPageIndex: Int = 0
    @State private var showShareSheet = false
    @State private var showRenameSheet = false
    @State private var showMoveSheet = false
    @State private var showOCRText = false
    @State private var showDeleteConfirm = false
    @State private var exportURL: URL?
    @State private var renameText: String = ""

    private var pages: [Page] {
        (document.pages ?? []).sorted { $0.index < $1.index }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                pageView
                pageIndicator
            }
            .background(Theme.Colors.primaryBackground)
            .navigationTitle(document.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done", action: onDismiss)
                }
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button { showShareSheet = true } label: {
                            Label("Share / Export", systemImage: "square.and.arrow.up")
                        }
                        Button { showRenameSheet = true } label: {
                            Label("Rename", systemImage: "pencil")
                        }
                        Button { showMoveSheet = true } label: {
                            Label("Move to folder", systemImage: "folder")
                        }
                        if document.ocrStatusEnum == .done {
                            Button { showOCRText = true } label: {
                                Label("View OCR text", systemImage: "text.view")
                            }
                        }
                        Button(role: .destructive) { showDeleteConfirm = true } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .onAppear {
                if let idx = initialPageIndex, idx >= 0, idx < pages.count {
                    currentPageIndex = idx
                }
                renameText = document.title
            }
            .sheet(isPresented: $showShareSheet) {
                shareSheet
            }
            .sheet(isPresented: $showRenameSheet) {
                renameSheet
            }
            .sheet(isPresented: $showMoveSheet) {
                moveSheet
            }
            .sheet(isPresented: $showOCRText) {
                ocrTextSheet
            }
            .confirmationDialog("Delete document?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    deleteDocument()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This cannot be undone.")
            }
        }
    }

    private var pageView: some View {
        TabView(selection: $currentPageIndex) {
            ForEach(Array(pages.enumerated()), id: \.element.id) { index, page in
                ScrollView([.horizontal, .vertical], showsIndicators: false) {
                    PageImageView(page: page)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .tag(index)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .automatic))
    }

    private var pageIndicator: some View {
        Text("Page \(currentPageIndex + 1) of \(pages.count)")
            .font(Theme.Typography.caption)
            .foregroundStyle(Theme.Colors.secondaryText)
            .padding(.vertical, Theme.Spacing.xs)
    }

    private var shareSheet: some View {
        ShareExportSheet(
            document: document,
            pages: pages,
            onDismiss: { showShareSheet = false }
        )
    }

    private var renameSheet: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $renameText)
            }
            .navigationTitle("Rename")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showRenameSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        document.title = renameText.trimmingCharacters(in: .whitespaces)
                        document.updatedAt = Date()
                        try? modelContext.save()
                        showRenameSheet = false
                    }
                }
            }
        }
    }

    private var moveSheet: some View {
        MoveToFolderSheet(
            document: document,
            onDismiss: { showMoveSheet = false }
        )
    }

    private var ocrTextSheet: some View {
        OCRTextSheet(
            pages: pages,
            highlight: searchHighlight,
            onDismiss: { showOCRText = false }
        )
    }

    private func deleteDocument() {
        let docId = document.id
        let pageIds = pages.map(\.id)
        modelContext.delete(document)
        try? modelContext.save()
        Task {
            try? FileStorageService().deleteDocumentFiles(documentId: docId, pageIds: pageIds)
        }
        onDismiss()
    }
}

struct PageImageView: View {
    let page: Page
    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0

    var body: some View {
        imageView
            .scaleEffect(scale)
            .gesture(
                MagnificationGesture()
                    .onChanged { value in
                        scale = lastScale * value
                    }
                    .onEnded { _ in
                        lastScale = scale
                        if lastScale < 1 { lastScale = 1; scale = 1 }
                        if lastScale > 5 { lastScale = 5; scale = 5 }
                    }
            )
            .onTapGesture(count: 2) {
                withAnimation { scale = 1; lastScale = 1 }
            }
    }

    @ViewBuilder
    private var imageView: some View {
        if FileManager.default.fileExists(atPath: page.imageFileURL),
           let data = try? Data(contentsOf: URL(fileURLWithPath: page.imageFileURL)),
           let uiImage = UIImage(data: data) {
            Image(uiImage: uiImage)
                .resizable()
                .aspectRatio(contentMode: .fit)
        } else {
            Rectangle()
                .fill(Theme.Colors.secondaryBackground)
                .overlay(Image(systemName: "photo").foregroundStyle(Theme.Colors.secondaryText))
        }
    }
}


struct ShareExportSheet: View {
    let document: Document
    let pages: [Page]
    let onDismiss: () -> Void
    @State private var exportFormat: ExportFormat = .pdf
    @State private var isExporting = false
    @State private var exportedURL: URL?
    @State private var shareItems: [Any] = []
    @State private var showShare = false

    enum ExportFormat: String, CaseIterable {
        case pdf = "PDF"
        case images = "Images"
    }

    var body: some View {
        NavigationStack {
            Form {
                Picker("Format", selection: $exportFormat) {
                    ForEach(ExportFormat.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                Section {
                    Button("Export and share") {
                        performExport()
                    }
                    .disabled(isExporting)
                }
            }
            .navigationTitle("Export")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done", action: onDismiss)
                }
            }
            .sheet(isPresented: $showShare) {
                if !shareItems.isEmpty {
                    ShareSheet(items: shareItems)
                        .onDisappear {
                            for item in shareItems { if let url = item as? URL { try? FileManager.default.removeItem(at: url) } }
                            shareItems = []
                            exportedURL = nil
                        }
                }
            }
        }
    }

    private func performExport() {
        isExporting = true
        Task {
            defer { isExporting = false }
            let fileStorage = FileStorageService()
            let pdfService = PDFExportService()
            let tempDir = FileManager.default.temporaryDirectory
            let fileName = "\(document.title).\(exportFormat == .pdf ? "pdf" : "zip")"
            let url = tempDir.appendingPathComponent(fileName)
            if exportFormat == .pdf {
                var images: [UIImage] = []
                for page in pages.sorted(by: { $0.index < $1.index }) {
                    if FileManager.default.fileExists(atPath: page.imageFileURL),
                       let data = try? Data(contentsOf: URL(fileURLWithPath: page.imageFileURL)),
                       let img = UIImage(data: data) {
                        images.append(img)
                    }
                }
                try? pdfService.writePDF(to: url, pageImages: images)
                await MainActor.run {
                    shareItems = [url]
                    showShare = true
                }
            } else {
                var imageURLs: [URL] = []
                for (idx, page) in pages.sorted(by: { $0.index < $1.index }).enumerated() {
                    if FileManager.default.fileExists(atPath: page.imageFileURL) {
                        let src = URL(fileURLWithPath: page.imageFileURL)
                        let dest = tempDir.appendingPathComponent("\(document.title)_page_\(idx + 1).jpg")
                        try? FileManager.default.copyItem(at: src, to: dest)
                        imageURLs.append(dest)
                    }
                }
                await MainActor.run {
                    shareItems = imageURLs
                    showShare = !imageURLs.isEmpty
                }
            }
        }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct MoveToFolderSheet: View {
    let document: Document
    let onDismiss: () -> Void
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Folder.sortOrder) private var folders: [Folder]

    var body: some View {
        NavigationStack {
            List {
                ForEach(folders, id: \.id) { folder in
                    Button {
                        document.folderId = folder.id
                        document.folder = folder
                        document.updatedAt = Date()
                        try? modelContext.save()
                        onDismiss()
                    } label: {
                        HStack {
                            Text(folder.name)
                            if document.folderId == folder.id {
                                Spacer()
                                Image(systemName: "checkmark")
                                    .foregroundStyle(Theme.Colors.accent)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Move to folder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onDismiss)
                }
            }
        }
    }
}

struct OCRTextSheet: View {
    let pages: [Page]
    let highlight: String?
    let onDismiss: () -> Void

    var body: some View {
        NavigationStack {
            List {
                ForEach(Array(pages.sorted(by: { $0.index < $1.index }).enumerated()), id: \.element.id) { index, page in
                    Section("Page \(index + 1)") {
                        if let text = page.recognizedText, !text.isEmpty {
                            if let highlight = highlight?.trimmingCharacters(in: .whitespaces).lowercased(), !highlight.isEmpty,
                               let attributed = highlightText(text, highlight: highlight) {
                                Text(attributed)
                            } else {
                                Text(text)
                            }
                            Button("Copy") {
                                UIPasteboard.general.string = text
                            }
                        } else {
                            Text("No text recognized")
                                .foregroundStyle(Theme.Colors.secondaryText)
                        }
                    }
                }
            }
            .navigationTitle("OCR Text")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done", action: onDismiss)
                }
            }
        }
    }

    private func highlightText(_ text: String, highlight: String) -> AttributedString? {
        var attributed = AttributedString(text)
        if let range = attributed.range(of: highlight, options: .caseInsensitive) {
            attributed[range].backgroundColor = .yellow.opacity(0.4)
        }
        return attributed
    }
}
