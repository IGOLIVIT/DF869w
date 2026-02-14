//
//  SearchView.swift
//  DF869w
//

import SwiftUI
import SwiftData

struct SearchView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var query: String = ""
    @State private var results: [SearchMatch] = []
    @State private var isSearching = false
    var onOpenDocument: (UUID, Int?, String?) -> Void
    private let searchService = SearchIndexService()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                searchBar
                if query.isEmpty {
                    emptySearchView
                } else if results.isEmpty && !query.trimmingCharacters(in: .whitespaces).isEmpty {
                    noResultsView
                } else {
                    resultsList
                }
            }
            .background(Theme.Colors.primaryBackground)
            .navigationTitle("Search")
        }
    }

    private var searchBar: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.Colors.secondaryText)
            TextField("Search documents, text...", text: $query)
                .textFieldStyle(.plain)
                .autocorrectionDisabled()
                .onSubmit { runSearch() }
                .onChange(of: query) { _, _ in
                    if query.trimmingCharacters(in: .whitespaces).count >= 2 {
                        runSearch()
                    } else if query.isEmpty {
                        results = []
                    }
                }
            if !query.isEmpty {
                Button {
                    query = ""
                    results = []
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Theme.Colors.secondaryText)
                }
            }
        }
        .padding(Theme.Spacing.sm)
        .background(Theme.Colors.secondaryBackground)
        .clipShape(RoundedRectangle(cornerRadius: Theme.CornerRadius.small))
        .padding(Theme.Spacing.md)
    }

    private var emptySearchView: some View {
        VStack(spacing: Theme.Spacing.lg) {
            Spacer()
            Image(systemName: "magnifyingglass")
                .font(.system(size: 48))
                .foregroundStyle(Theme.Colors.accentMuted)
            Text("Search across all documents")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.primaryText)
            Text("Title, folder, tags, and OCR text")
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.secondaryText)
            Spacer()
        }
    }

    private var noResultsView: some View {
        VStack(spacing: Theme.Spacing.md) {
            Spacer()
            Text("No results for \"\(query)\"")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.secondaryText)
            Spacer()
        }
    }

    private var resultsList: some View {
        List {
            ForEach(Array(results.enumerated()), id: \.element.documentId) { _, match in
                SearchResultRow(match: match) {
                    onOpenDocument(match.documentId, match.pageIndex, match.snippet)
                }
            }
        }
        .listStyle(.plain)
    }

    private func runSearch() {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { results = []; return }
        do {
            results = try searchService.search(query: q, context: modelContext)
        } catch {
            results = []
        }
    }

}

struct SearchResultRow: View {
    let match: SearchMatch
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text(match.documentTitle)
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.primaryText)
                if let folder = match.folderName {
                    Text(folder)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.secondaryText)
                }
                if let snippet = match.snippet, !snippet.isEmpty {
                    Text(snippet)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.secondaryText)
                        .lineLimit(2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, Theme.Spacing.xs)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(match.documentTitle), \(match.snippet ?? "")")
    }
}
