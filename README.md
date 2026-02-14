# DocLoom

A premium document scanner app that turns paper into clean, searchable PDFs. **Offline-first**, no backend.

## Requirements

- **Xcode**: Latest supporting iOS 17+
- **Deployment target**: App target is set to **iOS 17.0** (SwiftData requires iOS 17+).
- **Device**: iPhone or iPad (adaptive layout)

## Setup & Run

1. Open `DF869w.xcodeproj` in Xcode.
2. Set the app target’s **iOS Deployment Target** to **17.0**.
3. Add **Camera usage** description (required for scanning):
   - Target → Info → add key **Privacy - Camera Usage Description** (or `NSCameraUsageDescription`)
   - Value e.g.: *"DocLoom uses the camera to scan documents."*
4. Select a simulator or device and run (⌘R).

No backend or environment variables required. The app runs fully offline.

## How scanning works

- **Scan**: Tap **Scan document** (Library or Scan tab). The system document camera (VisionKit) opens. Capture one or more pages; you can retake or add more. When done, the **Editor** opens.
- **Editor**: Per-page tools:
  - **Thumbnails**: Horizontal strip; tap to select a page.
  - **Filter**: Original, Color Enhance, Grayscale, Black & White.
  - **Rotate** and **Remove page** for the selected page.
  - **Details**: Title (default “Scan YYYY-MM-DD”), folder, tags, **Enable OCR** toggle.
- **Save**: Pages are written to disk under `Documents/DocLoom/Documents/<docId>/page_001.jpg`, thumbnails under `DocLoom/Thumbnails`. A SwiftData document and pages are created. If **Enable OCR** is on, OCR runs in the background (Vision `VNRecognizeTextRequest`).
- **Import from Photos**: Use **Import from Photos** (Library or Scan). Pick images; they are treated as pages and go through the same editor and save/OCR pipeline.

## OCR

- **When**: After you save a document with **Enable OCR** on.
- **How**: Vision framework (`VNRecognizeTextRequest`) runs on each page image in the background. Recognized text is stored per page and used for **Search** and **View OCR text** in the viewer.
- **Languages**: Settings → OCR → Language (English, Russian, German). Uses Vision’s supported languages; others may fall back.
- **Status**: Document row shows OCR state (in progress / done / failed). You can open and use the document while OCR runs.

## Search

- **Scope**: Document title, folder name, tags, and OCR text (all pages).
- **Usage**: Search tab → type at least 2 characters. Results show document title, folder, and a snippet (e.g. line containing the match). Tapping opens the document viewer; if the match was in OCR text, the **View OCR text** sheet can highlight that phrase.

## Export & share

- **From viewer**: Open a document → **⋯** → **Share / Export**.
- **Formats**: **PDF** (multi-page) or **Images** (one image per page). Export creates files in a temp directory and presents the system share sheet.
- **Copy text**: In the viewer → **⋯** → **View OCR text** → **Copy** to copy that page’s recognized text.

## Data & storage

- **Location**: Documents and thumbnails under the app’s Documents directory (`DocLoom/Documents`, `DocLoom/Thumbnails`). SwiftData stores metadata (folders, documents, pages, preferences).
- **Storage**: Settings → Storage shows approximate usage and **Clear thumbnail cache** (releases thumbnails; page images are kept).
- **Delete**: Deleting a document removes its SwiftData record and all associated files. Deleting a folder moves its documents to **Unsorted** and then deletes the folder.

## Tests

- **Unit tests** (DF869wTests):
  - `SearchIndexService`: query by title, OCR text, empty result.
  - `PDFExportService`: valid PDF data, multiple pages.
  - `FileStorageService`: paths, save page/thumbnail, delete document files.
  - `SmartNamingService`: suggest title from invoice/receipt/empty/first line.
- **UI tests** (DF869wUITests):
  - Launch, onboarding flow (Get started), tab bar (Library, Scan, etc.).

Run tests: ⌘U, or Product → Test.

## QA checklist

Before release, verify:

| Check | Notes |
|-------|------|
| **iPhone SE (small)** | Layout: no clipped text, buttons and cards usable, scroll where needed. |
| **iPhone 15 Pro Max (large)** | Same as above; list/grid scale appropriately. |
| **iPad Air 11" (M3)** | Navigation and editor usable; no stretched/awkward gaps; touch targets ~44pt. |
| **Scan 10 pages** | Multi-page scan → edit → save → document appears in Library; all pages in viewer. |
| **OCR languages** | Switch Settings → OCR language; save a doc with OCR on; search finds text. |
| **Delete doc cleanup** | Delete a document; confirm its folder under Documents is removed and storage goes down. |
| **Search highlights** | Search for a word that appears in OCR text; open result → View OCR text → match highlighted. |
| **Export PDF and share** | Open doc → Share / Export → PDF → share to Files/Mail; open PDF and confirm pages. |
| **Dark mode** | System or Settings → Theme → Dark; all screens readable, semantic colors applied. |

## Architecture

- **App**: `DF869wApp` → `ContentView` (model container) → `RootView` (onboarding vs main).
- **Main**: `DocLoomTabView` (tabs: Library, Scan, Search, Settings); coordinates scan → editor → save → OCR.
- **Features**: Library (folders, recent docs), Scan (VisionKit bridge, photo picker), Editor (pages, filters, metadata), Viewer (pages, zoom, share, move, OCR text), Search (SwiftData + text search), Settings (theme, default folder, OCR language, reminders, storage, danger zone).
- **Services**: FileStorageService, DocumentScannerService (VisionKit), ImageProcessingService (Core Image), OCRService (Vision), PDFExportService (Core Graphics), SearchIndexService, NotificationService, SmartNamingService.
- **Design**: `DesignSystem/` (Theme, PrimaryButton, CardSurface, EmptyStateView, SectionHeader). Colors in Assets; theme applied via `preferredColorScheme` from preferences.

## License

Proprietary. All rights reserved.
