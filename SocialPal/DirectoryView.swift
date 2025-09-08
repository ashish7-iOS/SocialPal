//
//  DirectoryView.swift
//  SocialPal
//
//  Created by Ashish Karna on 24/08/2025.
//

import SwiftUI
import SwiftData

//
//  DirectoryViewIntegration.swift
//  SocialPal
//
//  DirectoryView API Integration Only
//


// MARK: - Updated DirectoryView with API Integration
struct DirectoryView: View {
    let onUserTap: (User) -> Void
    let onStartInteraction: (User) -> Void
    
    @State private var searchText = ""
    @State private var users: [User] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    
    // Repository injection
    @State private var repository: SocialPalRepository
    
    init(onUserTap: @escaping (User) -> Void,
         onStartInteraction: @escaping (User) -> Void,
         repository: SocialPalRepository? = nil,
         modelContext: ModelContext) {
        self.onUserTap = onUserTap
        self.onStartInteraction = onStartInteraction
        self._repository = State(initialValue: repository ?? SocialPalRepository(modelContext: modelContext))
    }
    
    private var filteredUsers: [User] {
        if searchText.isEmpty {
            return users
        } else {
            let query = searchText.lowercased()
            return users.filter { user in
                user.name.lowercased().contains(query) ||
                user.role.lowercased().contains(query) ||
                user.team.lowercased().contains(query) ||
                user.hobbies.contains { $0.lowercased().contains(query) }
            }
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header Section
            headerSection
            
            // Search Bar
            customSearchBar
            
            // Content
            contentSection
        }
        .background(Color(.systemGroupedBackground))
        .task {
            await loadUsers()
        }
        .refreshable {
            await loadUsers()
        }
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Team Directory")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Text("\(filteredUsers.count) people")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
        .background(.regularMaterial)
    }
    
    // MARK: - Search Bar
    private var customSearchBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .font(.system(size: 16))
            
            TextField("Search people, teams, roles...", text: $searchText)
                .textFieldStyle(.plain)
            
            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                        .font(.system(size: 16))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(.systemGray6))
        .overlay(
            Rectangle()
                .frame(height: 0.5)
                .foregroundStyle(.separator),
            alignment: .bottom
        )
    }
    
    // MARK: - Content Section
    @ViewBuilder
    private var contentSection: some View {
        if isLoading {
            loadingView
        } else if let errorMessage = errorMessage {
            errorView(errorMessage)
        } else if filteredUsers.isEmpty && !searchText.isEmpty {
            ContentUnavailableView.search
        } else if users.isEmpty {
            emptyStateView
        } else {
            userListView
        }
    }
    
    // MARK: - Loading View
    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.2)
            Text("Loading team directory...")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
    }
    
    // MARK: - Error View
    private func errorView(_ message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundStyle(.orange)
            
            Text("Unable to load directory")
                .font(.headline)
                .fontWeight(.semibold)
            
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            
            Button("Try Again") {
                Task {
                    await loadUsers()
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(.horizontal, 32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
    }
    
    // MARK: - Empty State View
    private var emptyStateView: some View {
        ContentUnavailableView(
            "No Team Members",
            systemImage: "person.2",
            description: Text("The team directory is empty.")
        )
        .frame(maxHeight: .infinity)
    }
    
    // MARK: - User List View
    private var userListView: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(filteredUsers, id: \.id) { user in
                    UserCard(
                        user: user,
                        onTap: {
                            onUserTap(user)
                        },
                        onInteractTap: {
                            onStartInteraction(user)
                        }
                    )
                }
            }
            .padding(.horizontal)
            .padding(.top, 16)
        }
    }
    
    // MARK: - Data Loading
    @MainActor
    private func loadUsers() async {
        isLoading = true
        errorMessage = nil
        
        do {
            let fetchedUsers = try await repository.fetchUsers()
            self.users = fetchedUsers.filter { !$0.isCurrentUser }
            self.isLoading = false
        } catch {
            self.errorMessage = repository.handleError(error)
            self.isLoading = false
        }
    }
}


struct UserCard: View {
    let user: User
    let onTap: () -> Void
    let onInteractTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                // Avatar
                AsyncImage(url: URL(string: user.avatar)) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Circle()
                        .fill(Color.gray.opacity(0.3))
                        .overlay(
                            Image(systemName: "person.fill")
                                .foregroundStyle(.white)
                                .font(.title3)
                        )
                }
                .frame(width: 50, height: 50)
                .clipShape(Circle())
                
                // User Info
                VStack(alignment: .leading, spacing: 4) {
                    Text(user.name)
                        .font(.headline)
                        .fontWeight(.medium)
                        .foregroundStyle(.primary)
                    
                    Text(user.role)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    
                    Text(user.team)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    // Hobbies
                    if !user.hobbies.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(Array(user.hobbies.prefix(3)), id: \.self) { hobby in
                                    Text(hobby)
                                        .font(.caption2)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color(.systemGray5))
                                        .foregroundStyle(.secondary)
                                        .clipShape(Capsule())
                                }
                                
                                if user.hobbies.count > 3 {
                                    Text("+\(user.hobbies.count - 3)")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
                
                Spacer()
                
                // Interact Button
                Button {
                    onInteractTap()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.caption)
                        Text("Interact")
                            .font(.caption)
                            .fontWeight(.medium)
                    }
                    .foregroundStyle(.blue)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.blue.opacity(0.1))
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding()
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .shadow(color: .black.opacity(0.05), radius: 1, x: 0, y: 1)
        }
        .buttonStyle(.plain)
    }
}
