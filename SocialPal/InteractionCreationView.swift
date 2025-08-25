//
//  InteractionCreationView.swift
//  SocialPal
//
//  Created by Ashish Karna on 24/08/2025.
//


import SwiftUI

struct InteractionCreationView: View {
    @Bindable var viewModel: InteractionCreationViewModel
    let users: [User]
    let currentUser: User?
    let onDismiss: () -> Void
    let onSend: ((type: InteractionType, prompt: String, options: [String], recipients: [User])) -> Void
    
    @State private var searchText = ""
    @FocusState private var isPromptFocused: Bool
    
    private var filteredUsers: [User] {
        if searchText.isEmpty {
            return users.filter { user in
                !viewModel.selectedRecipients.contains { $0.id == user.id }
            }
        } else {
            let query = searchText.lowercased()
            return users.filter { user in
                !viewModel.selectedRecipients.contains { $0.id == user.id } &&
                (user.name.lowercased().contains(query) ||
                 user.role.lowercased().contains(query))
            }
        }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Type Selection
                    typeSelectionSection
                    
                    // Prompt Input
                    promptSection
                    
                    // Options (for polls and votes)
                    if viewModel.type == .poll || viewModel.type == .vote {
                        optionsSection
                    }
                    
                    // Recipients
                    recipientsSection
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Create Interaction")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onDismiss)
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Send") {
                        let validOptions = viewModel.options.filter { 
                            !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty 
                        }
                        onSend((
                            type: viewModel.type,
                            prompt: viewModel.prompt,
                            options: validOptions,
                            recipients: viewModel.selectedRecipients
                        ))
                    }
                    .disabled(!viewModel.canSend)
                    .fontWeight(.semibold)
                }
            }
        }
        .onAppear {
            isPromptFocused = true
        }
    }
    
    // MARK: - Type Selection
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
                    }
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
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    // MARK: - Options Section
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
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
//    private var optionsSection: some View {
//        VStack(alignment: .leading, spacing: 12) {
//            Text("Options")
//                .font(.headline)
//                .fontWeight(.semibold)
//            
//            VStack(spacing: 8) {
//                ForEach(Array(viewModel.options.enumerated()), id: \.offset) { index, option in
//                    HStack(spacing: 8) {
//                        TextField("Option \(index + 1)", text: Binding(
//                            get: { viewModel.options[index] },
//                            set: { viewModel.options[index] = $0 }
//                        ))
//                        .textFieldStyle(.roundedBorder)
//                        
//                        if viewModel.options.count > 2 {
//                            Button {
//                                viewModel.options.remove(at: index)
//                            } label: {
//                                Image(systemName: "xmark.circle.fill")
//                                    .foregroundStyle(.red)
//                            }
//                            .buttonStyle(.plain)
//                        }
//                    }
//                }
//                
//                Button {
//                    viewModel.options.append("")
//                } label: {
//                    HStack(spacing: 4) {
//                        Image(systemName: "plus")
//                            .font(.caption)
//                        Text("Add Option")
//                            .font(.subheadline)
//                    }
//                    .foregroundStyle(.blue)
//                    .padding(.vertical, 8)
//                }
//                .buttonStyle(.plain)
//            }
//        }
//        .padding()
//        .background(Color(.systemBackground))
//        .clipShape(RoundedRectangle(cornerRadius: 12))
//    }
    
    // MARK: - Recipients Section
    private var recipientsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recipients")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Text("\(viewModel.selectedRecipients.count) people")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            // Selected Recipients
            if !viewModel.selectedRecipients.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(viewModel.selectedRecipients, id: \.id) { user in
                            SelectedRecipientChip(user: user) {
                                viewModel.selectedRecipients.removeAll { $0.id == user.id }
                            }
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
            }
            .padding()
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            
            // User Results
            if !searchText.isEmpty && !filteredUsers.isEmpty {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(filteredUsers.prefix(5), id: \.id) { user in
                            UserSelectionRow(user: user) {
                                viewModel.selectedRecipients.append(user)
                                searchText = ""
                            }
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
}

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
