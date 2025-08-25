//
//  CommandPaletteView.swift
//  SocialPal
//
//  Created by Ashish Karna on 24/08/2025.
//


import SwiftUI

struct CommandPaletteView: View {
    @Bindable var viewModel: CommandPaletteViewModel
    let users: [User]
    let interactions: [Interaction]
    let documents: [Document]
    let events: [Event]
    let onDismiss: () -> Void
    let onSelectUser: (User) -> Void
    let onSelectInteraction: (Interaction) -> Void
    let onStartInteraction: (InteractionType) -> Void
    
    @FocusState private var isSearchFocused: Bool
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search Results or Quick Actions
                if viewModel.searchText.isEmpty {
                    quickActions
                } else if viewModel.results.isEmpty {
                    noResults
                } else {
                    searchResults
                }
            }
            .navigationTitle("Search")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $viewModel.searchText, prompt: "Search people, docs, events...")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done", action: onDismiss)
                }
            }
            .onAppear {
                // Focus will be handled by searchable
            }
            .onChange(of: viewModel.searchText) {
                viewModel.search(users: users, interactions: interactions, documents: documents, events: events)
            }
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
        }
    }

    
    // MARK: - Search Results
    private var searchResults: some View {
        List(viewModel.results, id: \.id) { result in
            Button {
                selectResult(result)
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: result.icon)
                        .foregroundStyle(Color(result.color))
                        .frame(width: 24)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(result.title)
                            .fontWeight(.medium)
                            .foregroundStyle(.primary)
                        
                        if let subtitle = result.subtitle {
                            Text(subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    
                    Spacer()
                }
            }
            .buttonStyle(.plain)
        }
    }
    
    // MARK: - No Results
    private var noResults: some View {
        VStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.title2)
                .foregroundStyle(.secondary)
            
            Text("No results found for \"\(viewModel.searchText)\"")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 40)
    }
    
    // MARK: - Helper Methods
    private func executeSelectedResult() {
        if viewModel.selectedIndex >= 0 && viewModel.selectedIndex < viewModel.results.count {
            selectResult(viewModel.results[viewModel.selectedIndex])
        } else if !viewModel.results.isEmpty {
            selectResult(viewModel.results[0])
        } else if !viewModel.searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            // Create a question with the search text
            onStartInteraction(.question)
        }
    }
    
    private func selectResult(_ result: SearchResult) {
        switch result.type {
        case .user:
            if let user = result.data as? User {
                onSelectUser(user)
            }
        case .interaction:
            if let interaction = result.data as? Interaction {
                onSelectInteraction(interaction)
            }
        case .command:
            if let type = result.data as? InteractionType {
                onStartInteraction(type)
            }
        case .document, .event:
            // Future implementation for documents and events
            break
        }
    }
}

struct QuickActionItem: View {
    let type: InteractionType
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: type.icon)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Color(type.color))
                    .frame(width: 20)
                
                Text(type.rawValue.capitalized)
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                
                Spacer()
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 12)
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }
}

struct SearchResultRow: View {
    let result: SearchResult
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                Image(systemName: result.icon)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Color(result.color))
                    .frame(width: 20)
                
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
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .background(isSelected ? Color.blue.opacity(0.1) : Color.clear)
        }
        .buttonStyle(.plain)
    }
}
