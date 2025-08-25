//
//  InteractionsView.swift
//  SocialPal
//
//  Created by Ashish Karna on 24/08/2025.
//


import SwiftUI

struct InteractionsView: View {
    let interactions: [Interaction]
    let currentUser: User?
    let onViewInteraction: (Interaction) -> Void
    let onOpenChat: (Interaction) -> Void
    
    @State private var filter: InteractionFilter = .sent
    
    private var filteredInteractions: [Interaction] {
        guard let currentUser = currentUser else { return [] }
        
        switch filter {
        case .sent:
            return interactions.filter { $0.creator?.id == currentUser.id }
        case .received:
            return interactions.filter { 
                $0.participants.contains { $0.id == currentUser.id } && 
                $0.creator?.id != currentUser.id
            }
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header with filter
            headerSection
            
            // Interactions List
            if filteredInteractions.isEmpty {
                ContentUnavailableView(
                    filter == .sent ? "No Sent Interactions" : "No Received Interactions",
                    systemImage: "arrow.left.arrow.right",
                    description: Text(filter == .sent ? 
                        "Interactions you create will appear here." : 
                        "Interactions you're invited to will appear here.")
                )
                .frame(maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(filteredInteractions, id: \.id) { interaction in
                            InteractionListCard(
                                interaction: interaction,
                                currentUser: currentUser,
                                filter: filter,
                                onTap: {
                                    onViewInteraction(interaction)
                                },
                                onChatTap: {
                                    onOpenChat(interaction)
                                }
                            )
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 16)
                }
            }
        }
        .background(Color(.systemGroupedBackground))
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Your Interactions")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Spacer()
            }
            
            // Filter Picker
            HStack(spacing: 0) {
                ForEach(InteractionFilter.allCases, id: \.self) { filterOption in
                    Button {
                        filter = filterOption
                    } label: {
                        Text(filterOption.title)
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundStyle(filter == filterOption ? .white : .blue)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(filter == filterOption ? .blue : .clear)
                    }
                    .buttonStyle(.plain)
                }
            }
            .background(Color.blue.opacity(0.1))
            .clipShape(Capsule())
        }
        .padding(.horizontal)
        .padding(.vertical, 16)
        .background(.regularMaterial)
    }
}

enum InteractionFilter: CaseIterable {
    case sent, received
    
    var title: String {
        switch self {
        case .sent: return "Sent"
        case .received: return "Received"
        }
    }
}

struct InteractionListCard: View {
    let interaction: Interaction
    let currentUser: User?
    let filter: InteractionFilter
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
                
                // Creator/Participants Info
                HStack(spacing: 8) {
                    if let creator = interaction.creator {
                        AsyncImage(url: URL(string: creator.avatar)) { image in
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Circle()
                                .fill(Color.gray.opacity(0.3))
                        }
                        .frame(width: 20, height: 20)
                        .clipShape(Circle())
                    }
                    
                    Text(filter == .sent ? 
                         "Sent to \(interaction.participants.count) people" : 
                         "From \(interaction.creator?.name ?? "Unknown")")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    Spacer()
                    
                    HStack(spacing: 12) {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.caption)
                                .foregroundStyle(.green)
                            Text("\(interaction.responses.count)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        
                        Button {
                            onChatTap()
                        } label: {
                            Image(systemName: "bubble.left.and.bubble.right")
                                .font(.caption)
                                .foregroundStyle(.blue)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding()
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .shadow(color: .black.opacity(0.05), radius: 1, x: 0, y: 1)
        }
        .buttonStyle(.plain)
    }
}