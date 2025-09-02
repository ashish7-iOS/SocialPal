//
//  CommandPaletteView.swift
//  SocialPal
//
//  Created by Ashish Karna on 24/08/2025.
//
//
//  CommandPaletteIntegration.swift
//  SocialPal
//
//  CommandPaletteView API Integration Only
//

import SwiftUI
import SwiftData

// MARK: - Updated CommandPaletteView with API Integration
struct CommandPaletteView: View {
    @Bindable var viewModel: CommandPaletteViewModel
    let onDismiss: () -> Void
    let onSelectUser: (User) -> Void
    let onSelectInteraction: (Interaction) -> Void
    let onStartInteraction: (InteractionType) -> Void
    
    @FocusState private var isSearchFocused: Bool
    
    // API Integration State
    @State private var searchResults: [SearchResult] = []
    @State private var isSearching = false
    @State private var errorMessage: String?
    @State private var searchTask: Task<Void, Never>?
    
    // Repository injection
    @State private var repository: SocialPalRepository
    
    init(viewModel: CommandPaletteViewModel,
         onDismiss: @escaping () -> Void,
         onSelectUser: @escaping (User) -> Void,
         onSelectInteraction: @escaping (Interaction) -> Void,
         onStartInteraction: @escaping (InteractionType) -> Void,
         repository: SocialPalRepository? = nil,
         modelContext: ModelContext) {
        self.viewModel = viewModel
        self.onDismiss = onDismiss
        self.onSelectUser = onSelectUser
        self.onSelectInteraction = onSelectInteraction
        self.onStartInteraction = onStartInteraction
        self._repository = State(initialValue: repository ?? SocialPalRepository(modelContext: modelContext))
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search Input
                searchInputSection
                
                // Content
                searchContent
            }
            .navigationTitle("Search")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done", action: onDismiss)
                }
            }
        }
        .onAppear {
            // Focus handled by searchable modifier
        }
        .searchable(text: $viewModel.searchText, prompt: "Search people, docs, events...")
        .onSubmit(of: .search) {
            Task {
                await performSearch()
            }
        }
        .onChange(of: viewModel.searchText) { _, newValue in
            // Cancel previous search
            searchTask?.cancel()
            
            if newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                searchResults = []
                isSearching = false
                errorMessage = nil
                return
            }
            
            // Debounced search with 0.5 second delay
            searchTask = Task {
                try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
                
                if !Task.isCancelled {
                    await performSearch()
                }
            }
        }
    }
    
    // MARK: - Search Input Section
    private var searchInputSection: some View {
        VStack(spacing: 8) {
            if isSearching {
                HStack(spacing: 8) {
                    ProgressView()
                        .scaleEffect(0.8)
                    Text("Searching across all content...")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 8)
                .transition(.opacity)
            }
            
            if let errorMessage = errorMessage {
                errorBanner(errorMessage)
            }
        }
        .background(.regularMaterial)
    }
    
    // MARK: - Search Content
    @ViewBuilder
    private var searchContent: some View {
        if viewModel.searchText.isEmpty {
            quickActions
        } else if isSearching && searchResults.isEmpty {
            searchingView
        } else if searchResults.isEmpty && !viewModel.searchText.isEmpty {
            noResults
        } else {
            searchResultsList
        }
    }
    
    // MARK: - Quick Actions
    private var quickActions: some View {
        List {
            Section("Quick Actions") {
                ForEach(InteractionType.allCases, id: \.self) { type in
                    Button {
                        onStartInteraction(type)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: type.icon)
                                .foregroundStyle(Color(type.color))
                                .frame(width: 24)
                            Text("Create \(type.rawValue.capitalized)")
                                .foregroundStyle(.primary)
                        }
                    }
                }
            }
            
            Section("Search Tips") {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(.secondary)
                            .frame(width: 16)
                        Text("Search across people, interactions, documents, and events")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    HStack(spacing: 8) {
                        Image(systemName: "person.fill")
                            .foregroundStyle(.blue)
                            .frame(width: 16)
                        Text("Find teammates by name, role, or interests")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    HStack(spacing: 8) {
                        Image(systemName: "bubble.left.and.bubble.right")
                            .foregroundStyle(.green)
                            .frame(width: 16)
                        Text("Discover past interactions and discussions")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }
    
    // MARK: - Searching View
    private var searchingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.2)
            
            Text("Searching...")
                .font(.headline)
                .fontWeight(.medium)
            
            Text("Looking across people, interactions, documents, and events")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
    }
    
    // MARK: - No Results
    private var noResults: some View {
        VStack(spacing: 16) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            
            Text("No results found")
                .font(.headline)
                .fontWeight(.semibold)
            
            Text("No results found for \"\(viewModel.searchText)\"")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            
            VStack(spacing: 8) {
                Text("Try searching for:")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("• People names or roles")
                    Text("• Interaction topics")
                    Text("• Document titles")
                    Text("• Event names")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            .padding(.top, 8)
        }
        .padding(.horizontal, 32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
    }
    
    // MARK: - Search Results List
    private var searchResultsList: some View {
        List {
            Section {
                ForEach(searchResults, id: \.id) { result in
                    SearchResultRow(result: result) {
                        selectSearchResult(result)
                    }
                }
            } header: {
                Text("Results for \"\(viewModel.searchText)\"")
            }
        }
    }
    
    // MARK: - Error Banner
    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
                .font(.system(size: 16))
            
            VStack(alignment: .leading, spacing: 2) {
                Text("Search Error")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            Button("Retry") {
                Task {
                    await performSearch()
                }
            }
            .font(.caption)
            .foregroundStyle(.orange)
            
            Button("Dismiss") {
                errorMessage = nil
            }
            .font(.caption)
            .foregroundStyle(.orange)
        }
        .padding()
        .background(.orange.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .padding(.horizontal)
    }
    
    // MARK: - API Integration Methods
    
    @MainActor
    private func performSearch() async {
        let query = viewModel.searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else {
            searchResults = []
            return
        }
        
        isSearching = true
        errorMessage = nil
        
        do {
            let results = try await repository.searchContent(query: query)
            self.searchResults = results
        } catch {
            self.errorMessage = repository.handleError(error)
            self.searchResults = []
        }
        
        isSearching = false
    }
    
    @MainActor
    private func selectSearchResult(_ result: SearchResult) {
        switch result.type {
        case .user:
            
            // Find the actual user from search result data
            Task {
                do {
                    let users = try await repository.fetchUsers()
                    if let data = result.data as? SearchResultData,
                       let user = users.first(where: { $0.id == data.id }) {
                        onSelectUser(user)
                    }
                } catch {
                    // Handle error if needed
                }
            }
            
        case .interaction:
            // Find the actual interaction from search result data
            Task {
                do {
                    let interactions = try await repository.fetchInteractions()
                    if let data = result.data as? SearchResultData,
                       let interaction = interactions.first(where: { $0.id == data.id }) {
                        onSelectInteraction(interaction)
                    }
                } catch {
                    // Handle error if needed
                }
            }
            
        case .command:
            // Handle command-type results
            if let data = result.data as? InteractionType {
                onStartInteraction(data)
            }
            
        case .document, .event:
            // For now, we don't have specific handlers for documents and events
            // Could add onSelectDocument and onSelectEvent callbacks in the future
            break
        }
    }
}

// MARK: - Search Result Row
struct SearchResultRow: View {
    let result: SearchResult
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                Image(systemName: result.icon)
                    .foregroundStyle(Color(result.color))
                    .frame(width: 24)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(result.title)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                    
                    if let subtitle = result.subtitle {
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                    }
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
