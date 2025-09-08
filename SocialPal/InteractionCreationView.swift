//
//  InteractionCreationView.swift
//  SocialPal
//
//  Created by Ashish Karna on 24/08/2025.
//

//
//  InteractionCreationIntegration.swift
//  SocialPal
//
//  InteractionCreationView API Integration Only
//

import SwiftUI
import SwiftData

// MARK: - Updated InteractionCreationView with API Integration
struct InteractionCreationView: View {
    @Bindable var viewModel: InteractionCreationViewModel
    let currentUser: User?
    let onDismiss: () -> Void
    let onSend: () -> Void
    
    @State private var allUsers: [User] = []
    @State private var searchText = ""
    @State private var isCreatingInteraction = false
    @State private var errorMessage: String?
    @State private var isLoadingRecipients = false
    
    @State private var recipientsAreSmartSuggestions = false
    
    // Repository injection
    @State private var repository: SocialPalRepository
    
    @FocusState private var isPromptFocused: Bool
    
    init(viewModel: InteractionCreationViewModel,
         currentUser: User?,
         onDismiss: @escaping () -> Void,
         onSend: @escaping () -> Void,
         repository: SocialPalRepository? = nil,
         modelContext: ModelContext) {
        self.viewModel = viewModel
        self.currentUser = currentUser
        self.onDismiss = onDismiss
        self.onSend = onSend
        self._repository = State(initialValue: repository ?? SocialPalRepository(modelContext: modelContext))
    }
    
    private var filteredUsers: [User] {
        if searchText.isEmpty {
            return []
        } else {
            let query = searchText.lowercased()
            return allUsers.filter { user in
                !viewModel.selectedRecipients.contains { $0.id == user.id } &&
                user.id != currentUser?.id &&
                (user.name.lowercased().contains(query) ||
                 user.role.lowercased().contains(query))
            }
        }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Error Banner
                    if let errorMessage = errorMessage {
                        errorBanner(errorMessage)
                    }
                    
                    // Type Selection
                    typeSelectionSection
                    
                    // Prompt Input
                    promptSection
                    
                    // Options (for polls and votes)
                    if viewModel.type == .poll || viewModel.type == .vote {
                        optionsSection
                    }
                    
                    // Recipients with API Integration
                    recipientsSection
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Create Interaction")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        onDismiss()
                    }
                    .disabled(isCreatingInteraction)
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Send") {
                        Task {
                            await createInteraction()
                        }
                    }
                    .disabled(!viewModel.canSend || isCreatingInteraction)
                    .fontWeight(.semibold)
                }
            }
            .overlay(alignment: .center) {
                if isCreatingInteraction {
                    creatingInteractionOverlay
                }
            }
        }
        .onAppear {
            isPromptFocused = true
            Task {
                do {
                    allUsers = try await repository.fetchUsers()
                } catch {
                    // Handle error if needed, or ignore for search functionality
                }
                
                if viewModel.selectedRecipients.isEmpty {
                    await loadIntelligentRecipients()
                    recipientsAreSmartSuggestions = true
                } else {
                    recipientsAreSmartSuggestions = false
                }
            }
        }
        .interactiveDismissDisabled(isCreatingInteraction)
    }
    
    // MARK: - Error Banner
    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.red)
                .font(.system(size: 16))
            
            VStack(alignment: .leading, spacing: 2) {
                Text("Creation Failed")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            Button("Dismiss") {
                errorMessage = nil
            }
            .font(.caption)
            .foregroundStyle(.red)
        }
        .padding()
        .background(.red.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .transition(.opacity.combined(with: .scale))
    }
    
    // MARK: - Creating Interaction Overlay
    private var creatingInteractionOverlay: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.2)
            
            Text("Creating interaction...")
                .font(.headline)
                .fontWeight(.medium)
            
            Text("Sending to \(viewModel.selectedRecipients.count) people")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(32)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
    }
    
    // MARK: - Type Selection Section
    private var typeSelectionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Type")
                .font(.headline)
                .fontWeight(.semibold)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 2), spacing: 12) {
                ForEach(InteractionType.allCases, id: \.self) { type in
                    TypeSelectionButton(
                        type: type,
                        isSelected: viewModel.type == type
                    ) {
                        viewModel.type = type
                        if type == .poll || type == .vote {
                            if viewModel.options.count < 2 {
                                viewModel.options = ["", ""]
                            }
                        } else {
                            viewModel.options = []
                        }
                        
                        // Reload intelligent recipients for new type
                        Task {
                            await loadIntelligentRecipients()
                        }
                    }
                    .disabled(isCreatingInteraction)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    // MARK: - Prompt Section
    private var promptSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Prompt")
                .font(.headline)
                .fontWeight(.semibold)
            
            TextField("What would you like to ask?", text: $viewModel.prompt, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .focused($isPromptFocused)
                .lineLimit(3...6)
                .disabled(isCreatingInteraction)
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    // MARK: - Options Section
    private var optionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Options")
                .font(.headline)
                .fontWeight(.semibold)
            
            VStack(spacing: 8) {
                ForEach(0..<viewModel.options.count, id: \.self) { index in
                    HStack(spacing: 8) {
                        TextField("Option \(index + 1)", text: Binding(
                            get: {
                                index < viewModel.options.count ? viewModel.options[index] : ""
                            },
                            set: { newValue in
                                if index < viewModel.options.count {
                                    viewModel.options[index] = newValue
                                }
                            }
                        ))
                        .textFieldStyle(.roundedBorder)
                        .disabled(isCreatingInteraction)
                        
                        if viewModel.options.count > 2 {
                            Button {
                                if index < viewModel.options.count {
                                    viewModel.options.remove(at: index)
                                }
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.red)
                            }
                            .buttonStyle(.plain)
                            .disabled(isCreatingInteraction)
                        }
                    }
                }
                
                Button {
                    viewModel.options.append("")
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.caption)
                        Text("Add Option")
                            .font(.subheadline)
                    }
                    .foregroundStyle(.blue)
                    .padding(.vertical, 8)
                }
                .buttonStyle(.plain)
                .disabled(isCreatingInteraction)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    // MARK: - Recipients Section with API Integration
    private var recipientsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recipients")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                if isLoadingRecipients {
                    HStack(spacing: 6) {
                        ProgressView()
                            .scaleEffect(0.8)
                        Text("Loading suggestions...")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Text("\(viewModel.selectedRecipients.count) people")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            
            // Intelligent Recipients Notice
            if !isLoadingRecipients && !viewModel.selectedRecipients.isEmpty && recipientsAreSmartSuggestions {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .font(.caption)
                        .foregroundStyle(.blue)
                    Text("Smart suggestions based on your profile and team")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
            
            // Selected Recipients
            if !viewModel.selectedRecipients.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(viewModel.selectedRecipients, id: \.id) { user in
                            SelectedRecipientChip(user: user) {
                                if !isCreatingInteraction {
                                    viewModel.selectedRecipients.removeAll { $0.id == user.id }
                                }
                            }
                            .disabled(isCreatingInteraction)
                        }
                    }
                    .padding(.horizontal, 2)
                }
            }
            
            // Search Bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                
                TextField("Search people to add...", text: $searchText)
                    .disabled(isCreatingInteraction)
            }
            .padding()
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            
            // User Search Results
            if !searchText.isEmpty && !filteredUsers.isEmpty {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(filteredUsers.prefix(5)), id: \.id) { user in
                            UserSelectionRow(user: user) {
                                if !isCreatingInteraction {
                                    viewModel.selectedRecipients.append(user)
                                    searchText = ""
                                }
                            }
                            .disabled(isCreatingInteraction)
                            .padding(.vertical, 2)
                        }
                    }
                }
                .frame(maxHeight: 200)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    // MARK: - API Integration Methods
    
    @MainActor
    private func loadIntelligentRecipients() async {
        guard let currentUser = currentUser else { return }
        
        isLoadingRecipients = true
        
        do {
            let intelligentRecipients = try await repository.getIntelligentRecipients(
                for: currentUser,
                type: viewModel.type,
                count: 5
            )
            viewModel.selectedRecipients = intelligentRecipients
            recipientsAreSmartSuggestions = true
        } catch {
            // Fallback to empty selection - user can still manually add
            viewModel.selectedRecipients = []
            recipientsAreSmartSuggestions = false
        }
        
        isLoadingRecipients = false
    }
    
    @MainActor
    private func createInteraction() async {
        guard let currentUser = currentUser else { return }
        
        isCreatingInteraction = true
        errorMessage = nil
        
        // Create temporary interaction for API call
        let newInteraction = Interaction(
            type: viewModel.type,
            prompt: viewModel.prompt,
            options: viewModel.type == .poll || viewModel.type == .vote ?
                viewModel.options.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } :
                [],
            creator: currentUser,
            participants: viewModel.selectedRecipients
        )
        
        do {
            _ = try await repository.createInteraction(newInteraction, recipients: viewModel.selectedRecipients)
            
            // Success - dismiss and notify parent
            onSend()
            onDismiss()
        } catch {
            errorMessage = repository.handleError(error)
            isCreatingInteraction = false
        }
    }
}

// Keep existing TypeSelectionButton unchanged
struct TypeSelectionButton: View {
    let type: InteractionType
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: type.icon)
                    .font(.title3)
                    .foregroundStyle(Color(type.color))
                
                Text(type.rawValue.capitalized)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(isSelected ? Color(type.color).opacity(0.2) : Color(.systemGray6))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color(type.color), lineWidth: isSelected ? 2 : 0)
            )
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }
}

// Keep existing SelectedRecipientChip unchanged
struct SelectedRecipientChip: View {
    let user: User
    let onRemove: () -> Void
    
    var body: some View {
        HStack(spacing: 6) {
            AsyncImage(url: URL(string: user.avatar)) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } placeholder: {
                Circle()
                    .fill(Color.gray.opacity(0.3))
            }
            .frame(width: 16, height: 16)
            .clipShape(Circle())
            
            Text(user.name)
                .font(.caption)
                .fontWeight(.medium)
            
            Button(action: onRemove) {
                Image(systemName: "xmark")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color(.systemGray5))
        .clipShape(Capsule())
    }
}

// Keep existing UserSelectionRow unchanged
struct UserSelectionRow: View {
    let user: User
    let onSelect: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 8) {
                AsyncImage(url: URL(string: user.avatar)) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Circle()
                        .fill(Color.gray.opacity(0.3))
                }
                .frame(width: 24, height: 24)
                .clipShape(Circle())
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(user.name)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundStyle(.primary)
                    
                    Text(user.role)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
    }
}
