//
//  EditorView.swift
//  DF869w
//

import SwiftUI
import SwiftData

struct EditorView: View {
    @StateObject private var viewModel: EditorViewModel
    var onSaved: (Document) -> Void
    var onCancel: () -> Void

    init(
        modelContext: ModelContext,
        fileStorage: FileStorageServiceProtocol,
        imageProcessing: ImageProcessingServiceProtocol,
        defaultFolderId: UUID?,
        pageImages: [UIImage],
        onSaved: @escaping (Document) -> Void,
        onCancel: @escaping () -> Void
    ) {
        _viewModel = StateObject(wrappedValue: EditorViewModel(
            modelContext: modelContext,
            fileStorage: fileStorage,
            imageProcessing: imageProcessing,
            defaultFolderId: defaultFolderId,
            initialImages: pageImages
        ))
        self.onSaved = onSaved
        self.onCancel = onCancel
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                    pageThumbnailsStrip
                    mainPreview
                    filterToolbar
                    pageActions
                    metadataSection
                }
                .padding(Theme.Spacing.md)
            }
            .background(Theme.Colors.primaryBackground)
            .navigationTitle("Edit document")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            await viewModel.save()
                            if let doc = viewModel.savedDocument {
                                onSaved(doc)
                            }
                        }
                    }
                    .disabled(viewModel.pageItems.isEmpty || viewModel.isSaving)
                }
            }
            .onAppear {
                viewModel.loadFolders()
            }
            .alert("Error", isPresented: .constant(viewModel.saveError != nil)) {
                Button("OK") { viewModel.saveError = nil }
            } message: {
                Text(viewModel.saveError ?? "")
            }
        }
    }

    private var pageThumbnailsStrip: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            Text("Pages")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.primaryText)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Theme.Spacing.xs) {
                    ForEach(Array(viewModel.pageItems.enumerated()), id: \.element.id) { index, item in
                        thumbnailCell(index: index, item: item)
                    }
                }
            }
        }
    }

    private func thumbnailCell(index: Int, item: EditorPageItem) -> some View {
        let selected = viewModel.selectedIndex == index
        return Button {
            viewModel.selectedIndex = index
        } label: {
            Image(uiImage: viewModel.processedImage(for: item))
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: 60, height: 80)
                .clipShape(RoundedRectangle(cornerRadius: Theme.CornerRadius.small))
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.CornerRadius.small)
                        .stroke(selected ? Theme.Colors.accent : Color.clear, lineWidth: 3)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Page \(index + 1)")
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }

    private var mainPreview: some View {
        Group {
            if let index = viewModel.pageItems.indices.contains(viewModel.selectedIndex) ? viewModel.selectedIndex : nil,
               let item = viewModel.pageItems.indices.contains(index) ? viewModel.pageItems[index] : nil {
                Image(uiImage: viewModel.processedImage(for: item))
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxHeight: 400)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.CornerRadius.medium))
            }
        }
    }

    private var filterToolbar: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            Text("Filter")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.primaryText)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Theme.Spacing.xs) {
                    ForEach(PageFilter.allCases, id: \.self) { filter in
                        let isSelected = viewModel.pageItems.indices.contains(viewModel.selectedIndex) &&
                            viewModel.pageItems[viewModel.selectedIndex].filter == filter
                        Button {
                            viewModel.applyFilter(filter, at: viewModel.selectedIndex)
                        } label: {
                            Text(filter.rawValue)
                                .font(Theme.Typography.caption)
                                .padding(.horizontal, Theme.Spacing.sm)
                                .padding(.vertical, Theme.Spacing.xs)
                                .background(isSelected ? Theme.Colors.accent : Theme.Colors.secondaryBackground)
                                .foregroundStyle(isSelected ? .white : Theme.Colors.primaryText)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var pageActions: some View {
        HStack(spacing: Theme.Spacing.sm) {
            if viewModel.pageItems.indices.contains(viewModel.selectedIndex) {
                Button {
                    viewModel.rotatePage(at: viewModel.selectedIndex)
                } label: {
                    Label("Rotate", systemImage: "rotate.right")
                }
                .buttonStyle(.bordered)
                Button(role: .destructive) {
                    viewModel.removePage(at: viewModel.selectedIndex)
                } label: {
                    Label("Remove page", systemImage: "trash")
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private var metadataSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            Text("Details")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.primaryText)
            TextField("Title", text: $viewModel.documentTitle)
                .textFieldStyle(.roundedBorder)
            Picker("Folder", selection: $viewModel.selectedFolderId) {
                Text("Select folder").tag(nil as UUID?)
                ForEach(viewModel.folders, id: \.id) { folder in
                    Text(folder.name).tag(folder.id as UUID?)
                }
            }
            .pickerStyle(.menu)
            HStack {
                TextField("Add tag", text: $viewModel.tagInput, onCommit: { viewModel.addTag() })
                    .textFieldStyle(.roundedBorder)
                Button("Add", action: { viewModel.addTag() })
            }
            if !viewModel.tags.isEmpty {
                FlowLayout(spacing: Theme.Spacing.xs) {
                    ForEach(viewModel.tags, id: \.self) { tag in
                        HStack(spacing: 4) {
                            Text(tag)
                                .font(Theme.Typography.caption)
                            Button { viewModel.removeTag(tag) } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.caption)
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Theme.Colors.secondaryBackground)
                        .clipShape(Capsule())
                    }
                }
            }
            Toggle("Enable OCR for search", isOn: $viewModel.enableOCR)
        }
        .padding(Theme.Spacing.md)
        .background(Theme.Colors.cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: Theme.CornerRadius.medium))
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrange(proposal: proposal, subviews: subviews)
        return result.size
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(proposal: proposal, subviews: subviews)
        for (index, point) in result.positions.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + point.x, y: bounds.minY + point.y), proposal: .unspecified)
        }
    }
    private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, positions: [CGPoint]) {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var positions: [CGPoint] = []
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth && x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            positions.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
        }
        let totalHeight = y + rowHeight
        return (CGSize(width: maxWidth, height: totalHeight), positions)
    }
}
