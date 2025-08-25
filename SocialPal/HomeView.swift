import SwiftUI
import SwiftData

struct HomeView: View {
    let interactions: [Interaction]
    let currentUser: User?
    let onCreateInteraction: (InteractionType) -> Void
    let onViewInteraction: (Interaction) -> Void
    let onOpenChat: (Interaction) -> Void
    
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
    }
    
    // MARK: - Quick Actions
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
    
    // MARK: - Recent Interactions
    private var recentInteractionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Interactions")
                .font(.headline)
                .fontWeight(.semibold)
            
            if recentInteractions.isEmpty {
                ContentUnavailableView(
                    "No Interactions Yet",
                    systemImage: "bubble.left.and.bubble.right",
                    description: Text("Start your first interaction using the quick actions above.")
                )
                .frame(minHeight: 200)
            } else {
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
        }
        .padding()
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 12))
    }
}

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
