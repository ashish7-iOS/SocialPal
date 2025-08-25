//
//  NotificationView.swift
//  SocialPal
//
//  Created by Ashish Karna on 24/08/2025.
//


import SwiftUI

struct NotificationView: View {
    let interaction: Interaction
    let currentUser: User?
    let onDismiss: () -> Void
    let onRespond: (String) -> Void
    let onOpenChat: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            notificationHeader
            
            // Content
            notificationContent
            
            // Actions
            actionButtons
        }
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.2), radius: 20, x: 0, y: 10)
        .overlay(alignment: .topTrailing) {
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 24, height: 24)
                    .background(Color(.systemGray5))
                    .clipShape(Circle())
            }
            .padding(12)
        }
    }
    
    // MARK: - Notification Header
    private var notificationHeader: some View {
        VStack(spacing: 12) {
            HStack {
                Text("New Interaction")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
            }
            
            if let creator = interaction.creator {
                HStack(spacing: 12) {
                    AsyncImage(url: URL(string: creator.avatar)) { image in
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Circle()
                            .fill(Color.gray.opacity(0.3))
                    }
                    .frame(width: 40, height: 40)
                    .clipShape(Circle())
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(creator.name)
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        Text(creator.role)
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
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 12)
    }
    
    // MARK: - Notification Content
    private var notificationContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text(interaction.prompt)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .multilineTextAlignment(.leading)
                
                Text(interaction.createdAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            // Show options for polls and votes
            if (interaction.type == .poll || interaction.type == .vote) && !interaction.options.isEmpty {
                VStack(spacing: 8) {
                    ForEach(interaction.options, id: \.self) { option in
                        Button {
                            onRespond(option)
                        } label: {
                            Text(option)
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color(.systemGray6))
                                .foregroundStyle(.primary)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)
                    }
                }
            } else {
                // Yes/No buttons for questions and decisions
                HStack(spacing: 12) {
                    Button {
                        onRespond("Yes")
                    } label: {
                        Text("Accept")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(.blue)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                    
                    Button {
                        onRespond("No")
                    } label: {
                        Text("Decline")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color(.systemGray4))
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 20)
    }
    
    // MARK: - Action Buttons
    private var actionButtons: some View {
        VStack(spacing: 8) {
            Divider()
                .padding(.horizontal, 20)
            
            Button {
                onOpenChat()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "bubble.left.and.bubble.right")
                        .font(.subheadline)
                    Text("Open Chat")
                        .font(.subheadline)
                        .fontWeight(.medium)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color(.systemGray6))
                .foregroundStyle(.blue)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
    }
}