//
//  HomeViewIntegration.swift
//  SocialPal
//
//  HomeView API Integration Only
//

import SwiftUI
import SwiftData

// MARK: - Updated HomeView with API Integration
struct HomeView: View {
    let currentUser: User?
    let onCreateInteraction: (InteractionType) -> Void
    let onViewInteraction: (Interaction) -> Void
    let onOpenChat: (Interaction) -> Void
    
    @State private var interactions: [Interaction] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    
    // Repository injection
    @State private var repository: SocialPalRepository
    
    init(currentUser: User?,
         onCreateInteraction: @escaping (InteractionType) -> Void,
         onViewInteraction: @escaping (Interaction) -> Void,
         onOpenChat: @escaping (Interaction) -> Void,
         repository: SocialPalRepository? = nil,
         modelContext: ModelContext) {
        self.currentUser = currentUser
        self.onCreateInteraction = onCreateInteraction
        self.onViewInteraction = onViewInteraction
        self.onOpenChat = onOpenChat
        self._repository = State(initialValue: repository ?? SocialPalRepository(modelContext: modelContext))
    }
    
    private var recentInteractions: [Interaction] {
        Array(interactions.prefix(10))
    }
    
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                // Quick Actions
                quickActionsSection
                
                // Recent Interactions
                recentInteractionsSection
            }
            .padding(.horizontal)
            .padding(.top, 16)
        }
        .background(Color(.systemGroupedBackground))
        .task {
            await loadInteractions()
        }
        .refreshable {
            await loadInteractions()
        }
    }
    
    // MARK: - Quick Actions Section
    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quick Actions")
                .font(.headline)
                .fontWeight(.semibold)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 2), spacing: 12) {
                ForEach(InteractionType.allCases, id: \.self) { type in
                    QuickActionButton(type: type) {
                        onCreateInteraction(type)
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 12))
    }
    
    // MARK: - Recent Interactions Section
    private var recentInteractionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recent Interactions")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                // Refresh button
                if !isLoading {
                    Button {
                        Task {
                            await loadInteractions()
                        }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.subheadline)
                            .foregroundStyle(.blue)
                    }
                    .buttonStyle(.plain)
                }
            }
            
            // Content based on loading state
            interactionsContent
        }
        .padding()
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 12))
    }
    
    // MARK: - Interactions Content
    @ViewBuilder
    private var interactionsContent: some View {
        if isLoading {
            loadingView
        } else if let errorMessage = errorMessage {
            errorView(errorMessage)
        } else if recentInteractions.isEmpty {
            emptyStateView
        } else {
            interactionsList
        }
    }
    
    // MARK: - Loading View
    private var loadingView: some View {
        HStack(spacing: 12) {
            ProgressView()
                .scaleEffect(0.8)
            Text("Loading interactions...")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
    
    // MARK: - Error View
    private func errorView(_ message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.title2)
                .foregroundStyle(.orange)
            
            Text("Unable to load interactions")
                .font(.subheadline)
                .fontWeight(.medium)
            
            Text(message)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            
            Button("Try Again") {
                Task {
                    await loadInteractions()
                }
            }
            .font(.subheadline)
            .buttonStyle(.borderedProminent)
        }
        .padding(.vertical, 20)
        .frame(maxWidth: .infinity)
    }
    
    // MARK: - Empty State View
    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.title2)
                .foregroundStyle(.secondary)
            
            Text("No Interactions Yet")
                .font(.subheadline)
                .fontWeight(.medium)
            
            Text("Start your first interaction using the quick actions above.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 40)
        .frame(maxWidth: .infinity)
    }
    
    // MARK: - Interactions List
    private var interactionsList: some View {
        LazyVStack(spacing: 8) {
            ForEach(recentInteractions, id: \.id) { interaction in
                InteractionCard(
                    interaction: interaction,
                    currentUser: currentUser,
                    onTap: {
                        onViewInteraction(interaction)
                    },
                    onChatTap: {
                        onOpenChat(interaction)
                    }
                )
            }
        }
    }
    
    // MARK: - Data Loading
    @MainActor
    private func loadInteractions() async {
        // Don't show loading for refresh
        if interactions.isEmpty {
            isLoading = true
        }
        errorMessage = nil
        
        do {
            let fetchedInteractions = try await repository.fetchInteractions()
            self.interactions = fetchedInteractions.sorted { $0.createdAt > $1.createdAt }
            self.isLoading = false
        } catch {
            self.errorMessage = repository.handleError(error)
            self.isLoading = false
        }
    }
}

// Keep existing QuickActionButton unchanged
struct QuickActionButton: View {
    let type: InteractionType
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: type.icon)
                    .font(.title2)
                    .foregroundStyle(Color(type.color))
                
                Text(type.rawValue.capitalized)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color(type.color).opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }
}

// Keep existing InteractionCard unchanged
struct InteractionCard: View {
    let interaction: Interaction
    let currentUser: User?
    let onTap: () -> Void
    let onChatTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 12) {
                // Header
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(interaction.prompt)
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .multilineTextAlignment(.leading)
                            .foregroundStyle(.primary)
                        
                        Text(interaction.createdAt.formatted(date: .abbreviated, time: .omitted))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    Spacer()
                    
                    Text(interaction.type.rawValue.capitalized)
                        .font(.caption2)
                        .fontWeight(.medium)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color(interaction.type.color).opacity(0.2))
                        .foregroundStyle(Color(interaction.type.color))
                        .clipShape(Capsule())
                }
                
                // Participants
                HStack {
                    if !interaction.participants.isEmpty {
                        HStack(spacing: -8) {
                            ForEach(Array(interaction.participants.prefix(5)), id: \.id) { user in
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
                                .overlay(Circle().stroke(Color(.systemBackground), lineWidth: 2))
                            }
                        }
                        
                        if interaction.participants.count > 5 {
                            Text("+\(interaction.participants.count - 5) more")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .padding(.leading, 4)
                        }
                    }
                    
                    Spacer()
                    
                    HStack(spacing: 12) {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.caption)
                                .foregroundStyle(.green)
                            Text("\(interaction.responses.count) responses")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        
                        Button {
                            onChatTap()
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "bubble.left.and.bubble.right")
                                    .font(.caption)
                                Text("Chat")
                                    .font(.caption2)
                            }
                            .foregroundStyle(.blue)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding()
            .background(Color(.systemBackground))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color(.separator), lineWidth: 0.5)
            )
        }
        .buttonStyle(.plain)
    }
}
