//
//  ContentView.swift
//  DF869w
//
//  DocLoom — main content with SwiftData container.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    var body: some View {
        RootView()
            .modelContainer(PersistenceController.shared)
    }
}

#Preview {
    ContentView()
        .modelContainer(PersistenceController.shared)
}
