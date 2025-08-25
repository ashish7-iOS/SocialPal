//
//  InteractionDetailView.swift
//  SocialPal
//
//  Created by Ashish Karna on 24/08/2025.
//


import SwiftUI
import SwiftData

struct InteractionDetailView: View {
    @Bindable var interaction: Interaction
    let currentUser: User?
    let onOpenChat: (Interaction) -> Void
    
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    private var hasResponded: Bool {
        guard let currentUser = currentUser else { return false }
        return interaction.responses.contains { $0.user?.id == currentUser.id }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Header
                    headerSection
                    
                    // Poll/Vote Results
                    if (interaction.type == .poll || interaction.type == .vote) && !interaction.responses.isEmpty {
                        resultsSection
                    }
                    
                    // Participants
                    participantsSection
                    
                    // Responses
                    responsesSection
                    
                    // Response Options (if not responded)
                    if !hasResponded {
                        responseOptionsSection
                    }
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Interaction")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        onOpenChat(interaction)
                    } label: {
                        Label("Open Chat", systemImage: "bubble.left.and.bubble.right")
                    }
                }
                
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text(interaction.prompt)
                    .font(.title3)
                    .fontWeight(.semibold)
                    .multilineTextAlignment(.leading)
                
                HStack {
                    Text(interaction.type.rawValue.capitalized)
                        .font(.caption)
                        .fontWeight(.medium)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color(interaction.type.color).opacity(0.2))
                        .foregroundStyle(Color(interaction.type.color))
                        .clipShape(Capsule())
                    
                    Spacer()
                    
                    Text("Created \(interaction.createdAt.formatted(date: .abbreviated, time: .shortened))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            
            if let creator = interaction.creator {
                HStack(spacing: 8) {
                    AsyncImage(url: URL(string: creator.avatar)) { image in
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Circle()
                            .fill(Color.gray.opacity(0.3))
                    }
                    .frame(width: 32, height: 32)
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
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    // MARK: - Results Section
    private var resultsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Results")
                .font(.headline)
                .fontWeight(.semibold)
            
            VStack(spacing: 12) {
                ForEach(Array(interaction.options.enumerated()), id: \.offset) { index, option in
                    let percentage = getOptionPercentage(for: option)
                    let count = getOptionCount(for: option)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(option)
                                .font(.subheadline)
                                .fontWeight(.medium)
                            
                            Spacer()
                            
                            Text("\(percentage)% (\(count))")
                                .font(.caption)
                                .fontWeight(.medium)
                                .foregroundStyle(.secondary)
                        }
                        
                        GeometryReader { geometry in
                            ZStack(alignment: .leading) {
                                Rectangle()
                                    .fill(Color(.systemGray5))
                                    .frame(height: 8)
                                
                                Rectangle()
                                    .fill(getOptionColor(index: index))
                                    .frame(width: geometry.size.width * CGFloat(percentage) / 100, height: 8)
                            }
                            .clipShape(Capsule())
                        }
                        .frame(height: 8)
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    // MARK: - Participants Section
    private var participantsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Participants (\(interaction.participants.count))")
                .font(.headline)
                .fontWeight(.semibold)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
                ForEach(interaction.participants, id: \.id) { user in
                    VStack(spacing: 4) {
                        AsyncImage(url: URL(string: user.avatar)) { image in
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Circle()
                                .fill(Color.gray.opacity(0.3))
                        }
                        .frame(width: 40, height: 40)
                        .clipShape(Circle())
                        
                        Text(user.name.components(separatedBy: " ").first ?? user.name)
                            .font(.caption2)
                            .fontWeight(.medium)
                            .lineLimit(1)
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    // MARK: - Responses Section
    private var responsesSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Responses (\(interaction.responses.count))")
                .font(.headline)
                .fontWeight(.semibold)
            
            if interaction.responses.isEmpty {
                Text("No responses yet")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 20)
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(interaction.responses, id: \.id) { response in
                        ResponseRow(response: response)
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    // MARK: - Response Options Section
    private var responseOptionsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Your Response")
                .font(.headline)
                .fontWeight(.semibold)
            
            if interaction.type == .poll || interaction.type == .vote {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 2), spacing: 8) {
                    ForEach(interaction.options, id: \.self) { option in
                        Button {
                            submitResponse(option)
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
                HStack(spacing: 12) {
                    Button {
                        submitResponse("Yes")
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
                        submitResponse("No")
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
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    // MARK: - Helper Methods
    private func getOptionPercentage(for option: String) -> Int {
        let total = interaction.responses.count
        guard total > 0 else { return 0 }
        
        let count = interaction.responses.filter { $0.value == option }.count
        return Int(round(Double(count) / Double(total) * 100))
    }
    
    private func getOptionCount(for option: String) -> Int {
        return interaction.responses.filter { $0.value == option }.count
    }
    
    private func getOptionColor(index: Int) -> Color {
        let colors: [Color] = [.blue, .purple, .green, .orange, .red, .pink]
        return colors[index % colors.count]
    }
    
    private func submitResponse(_ value: String) {
        guard let currentUser = currentUser else { return }
        
        let response = InteractionResponse(
            value: value,
            user: currentUser,
            interaction: interaction
        )
        
        modelContext.insert(response)
        try? modelContext.save()
    }
}

struct ResponseRow: View {
    let response: InteractionResponse
    
    var body: some View {
        HStack(spacing: 12) {
            if let user = response.user {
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
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(response.user?.name ?? "Unknown")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Text(response.value)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            Text(response.respondedAt.formatted(date: .omitted, time: .shortened))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}