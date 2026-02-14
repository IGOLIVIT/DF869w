//
//  DocLoomTabView.swift
//  DF869w
//

import SwiftUI
import SwiftData

struct DocLoomTabView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var selectedTab: Int = 0
    @State private var showScanner = false
    @State private var showPhotoPicker = false
    @State private var showEditor = false
    @State private var editorImages: [UIImage] = []
    @State private var showViewer = false
    @State private var viewerDocument: Document?
    @State private var viewerPageIndex: Int?
    @State private var viewerSearchHighlight: String?
    @State private var showFolder = false
    @State private var selectedFolder: Folder?
    @State private var savedDocumentForOCR: Document?
    @State private var showCameraDeniedAlert = false
    @Query private var prefsList: [AppPreferences]

    private var prefs: AppPreferences? { prefsList.first }
    private var defaultFolderId: UUID? { prefs?.defaultFolderId }

    var body: some View {
        TabView(selection: $selectedTab) {
            LibraryView(
                modelContext: modelContext,
                selectedTab: $selectedTab,
                onScan: { requestCameraAndShowScanner() },
                onImportPhotos: { requestPhotoLibraryAndShowPicker() },
                onOpenDocument: { openDocument($0, pageIndex: nil, highlight: nil) },
                onOpenFolder: { selectedFolder = $0; showFolder = true }
            )
            .tag(0)
            .tabItem { Label("Library", systemImage: "folder") }

            ScanView(
                onScanTapped: { requestCameraAndShowScanner() },
                onImportPhotos: { requestPhotoLibraryAndShowPicker() }
            )
            .tag(1)
            .tabItem { Label("Scan", systemImage: "doc.viewfinder") }

            SearchView(onOpenDocument: { docId, pageIndex, snippet in
                openDocumentById(docId, pageIndex: pageIndex, highlight: snippet)
            })
            .tag(2)
            .tabItem { Label("Search", systemImage: "magnifyingglass") }

            SettingsView()
                .tag(3)
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .sheet(isPresented: $showScanner) {
            scannerSheet
        }
        .alert("Доступ к камере", isPresented: $showCameraDeniedAlert) {
            Button("Открыть настройки") {
                CameraPermissionService().openSettings()
            }
            Button("Отмена", role: .cancel) {}
        } message: {
            Text("Для сканирования документов необходим доступ к камере. Включите его в настройках.")
        }
        .sheet(isPresented: $showPhotoPicker) {
            PhotoPickerSheet(onPick: { images in
                editorImages = images
                showEditor = true
            }, onCancel: { showPhotoPicker = false })
        }
        .fullScreenCover(isPresented: $showEditor) {
            EditorView(
                modelContext: modelContext,
                fileStorage: FileStorageService(),
                imageProcessing: ImageProcessingService(),
                defaultFolderId: defaultFolderId,
                pageImages: editorImages,
                onSaved: { doc in
                    savedDocumentForOCR = doc
                    showEditor = false
                    editorImages = []
                    selectedTab = 0
                    startOCRIfNeeded(for: doc)
                },
                onCancel: {
                    showEditor = false
                    editorImages = []
                }
            )
        }
        .sheet(isPresented: $showViewer) {
            if let doc = viewerDocument {
                DocumentViewerView(
                    document: doc,
                    initialPageIndex: viewerPageIndex,
                    searchHighlight: viewerSearchHighlight,
                    onDismiss: { showViewer = false; viewerDocument = nil }
                )
            }
        }
        .sheet(isPresented: $showFolder) {
            if let folder = selectedFolder {
                FolderDocumentsView(
                    folder: folder,
                    onOpenDocument: { openDocument($0, pageIndex: nil, highlight: nil) },
                    onScan: { showFolder = false; requestCameraAndShowScanner() }
                )
            }
        }
    }

    private func requestCameraAndShowScanner() {
        let service = CameraPermissionService()
        service.requestAccess { granted in
            if granted {
                showScanner = true
            } else {
                showCameraDeniedAlert = true
            }
        }
    }

    private func requestPhotoLibraryAndShowPicker() {
        let service = PhotoLibraryPermissionService()
        if service.status == .authorized || service.status == .limited {
            showPhotoPicker = true
        } else if service.status == .notDetermined {
            service.requestAccess { granted in
                showPhotoPicker = true
            }
        } else {
            showPhotoPicker = true
        }
    }

    private var scannerSheet: some View {
        ScannerBridgeView(
            onScanned: { images in
                showScanner = false
                editorImages = images
                showEditor = true
            },
            onCancel: { showScanner = false }
        )
    }

    private func openDocument(_ doc: Document, pageIndex: Int?, highlight: String?) {
        viewerDocument = doc
        viewerPageIndex = pageIndex
        viewerSearchHighlight = highlight
        showViewer = true
    }

    private func openDocumentById(_ docId: UUID, pageIndex: Int?, highlight: String?) {
        var descriptor = FetchDescriptor<Document>(predicate: #Predicate<Document> { $0.id == docId })
        guard let doc = try? modelContext.fetch(descriptor).first else { return }
        openDocument(doc, pageIndex: pageIndex, highlight: highlight)
    }

    private func startOCRIfNeeded(for document: Document) {
        guard document.ocrStatusEnum == .inProgress else { return }
        let docId = document.id
        let language = prefs?.ocrLanguage ?? "en-US"
        Task {
            await runOCR(documentId: docId, language: language)
        }
    }

    private func runOCR(documentId: UUID, language: String) async {
        let context = ModelContext(PersistenceController.shared)
        var descriptor = FetchDescriptor<Document>(predicate: #Predicate<Document> { $0.id == documentId })
        guard let document = try? context.fetch(descriptor).first else { return }
        let pages = (document.pages ?? []).sorted { $0.index < $1.index }
        let ocr = OCRService()
        let fileStorage = FileStorageService()
        for page in pages {
            let url = URL(fileURLWithPath: page.imageFileURL)
            guard FileManager.default.fileExists(atPath: page.imageFileURL),
                  let data = try? Data(contentsOf: url),
                  let image = UIImage(data: data) else { continue }
            do {
                let text = try await ocr.recognizeText(in: image, language: language)
                await MainActor.run {
                    page.recognizedText = text.isEmpty ? nil : text
                    try? context.save()
                }
            } catch {
                await MainActor.run {
                    document.ocrStatusEnum = .failed
                    try? context.save()
                }
                return
            }
        }
        await MainActor.run {
            document.ocrStatusEnum = .done
            document.ocrIndexedAt = Date()
            try? context.save()
        }
    }
}

/// Presents VisionKit document scanner and returns images via callback.
struct ScannerBridgeView: UIViewControllerRepresentable {
    var onScanned: ([UIImage]) -> Void
    var onCancel: () -> Void

    func makeUIViewController(context: Context) -> VNDocumentCameraViewControllerBridge {
        let vc = VNDocumentCameraViewControllerBridge()
        vc.onScanned = onScanned
        vc.onCancel = onCancel
        return vc
    }

    func updateUIViewController(_ uiViewController: VNDocumentCameraViewControllerBridge, context: Context) {}
}

import VisionKit

final class VNDocumentCameraViewControllerBridge: UIViewController {
    var onScanned: (([UIImage]) -> Void)?
    var onCancel: (() -> Void)?
    private var hasPresentedScanner = false

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !hasPresentedScanner else { return }
        hasPresentedScanner = true
        guard VNDocumentCameraViewController.isSupported else {
            onCancel?()
            return
        }
        let scanner = VNDocumentCameraViewController()
        scanner.delegate = self
        present(scanner, animated: true)
    }
}

extension VNDocumentCameraViewControllerBridge: VNDocumentCameraViewControllerDelegate {
    func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
        var images: [UIImage] = []
        for i in 0..<scan.pageCount {
            images.append(scan.imageOfPage(at: i))
        }
        controller.dismiss(animated: true) { [weak self] in
            self?.onScanned?(images)
        }
    }

    func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
        controller.dismiss(animated: true) { [weak self] in
            self?.onCancel?()
        }
    }

    func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
        controller.dismiss(animated: true) { [weak self] in
            self?.onCancel?()
        }
    }
}
