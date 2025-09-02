//
//  InteractionDetailView.swift
//  SocialPal
//
//  Created by Ashish Karna on 24/08/2025.
//

//
//  InteractionDetailIntegration.swift
//  SocialPal
//
//  InteractionDetailView API Integration Only
//

import SwiftUI
import SwiftData

// MARK: - Updated InteractionDetailView with API Integration
struct InteractionDetailView: View {
    @Bindable var interaction: Interaction
    let currentUser: User?
    let onOpenChat: (Interaction) -> Void
    
    @Environment(\.dismiss) private var dismiss
    
    @State private var isSubmittingResponse = false
    @State private var errorMessage: String?
    @State private var showSuccessMessage = false
    
    // Repository injection
    @State private var repository: SocialPalRepository
    
    init(interaction: Interaction,
         currentUser: User?,
         onOpenChat: @escaping (Interaction) -> Void,
         repository: SocialPalRepository? = nil,
         modelContext: ModelContext) {
        self.interaction = interaction
        self.currentUser = currentUser
        self.onOpenChat = onOpenChat
        self._repository = State(initialValue: repository ?? SocialPalRepository(modelContext: modelContext))
    }
    
    private var hasResponded: Bool {
        guard let currentUser = currentUser else { return false }
        return interaction.responses.contains { $0.user?.id == currentUser.id }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Success Message
                    if showSuccessMessage {
                        successBanner
                    }
                    
                    // Error Message
                    if let errorMessage = errorMessage {
                        errorBanner(errorMessage)
                    }
                    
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
                    if !hasResponded && !isSubmittingResponse {
                        responseOptionsSection
                    } else if isSubmittingResponse {
                        submittingResponseSection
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
                    .disabled(isSubmittingResponse)
                }
                
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                    .disabled(isSubmittingResponse)
                }
            }
        }
    }
    
    // MARK: - Success Banner
    private var successBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
                .font(.system(size: 16))
            
            VStack(alignment: .leading, spacing: 2) {
                Text("Response Submitted")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                Text("Your response has been recorded successfully")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
        }
        .padding()
        .background(.green.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .transition(.opacity.combined(with: .scale))
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                withAnimation {
                    showSuccessMessage = false
                }
            }
        }
    }
    
    // MARK: - Error Banner
    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.red)
                .font(.system(size: 16))
            
            VStack(alignment: .leading, spacing: 2) {
                Text("Response Failed")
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
                                    .animation(.easeInOut(duration: 0.5), value: percentage)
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
                            Task {
                                await submitResponse(option)
                            }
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
                        .disabled(isSubmittingResponse)
                    }
                }
            } else {
                HStack(spacing: 12) {
                    Button {
                        Task {
                            await submitResponse("Yes")
                        }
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
                    .disabled(isSubmittingResponse)
                    
                    Button {
                        Task {
                            await submitResponse("No")
                        }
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
                    .disabled(isSubmittingResponse)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    // MARK: - Submitting Response Section
    private var submittingResponseSection: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.2)
            
            Text("Submitting Response...")
                .font(.headline)
                .fontWeight(.medium)
            
            Text("Please wait while we record your response")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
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
    
    // MARK: - API Integration Method
    @MainActor
    private func submitResponse(_ value: String) async {
        guard let currentUser = currentUser else { return }
        
        isSubmittingResponse = true
        errorMessage = nil
        
        do {
            let response = try await repository.submitInteractionResponse(
                interactionId: interaction.id,
                value: value
            )
            
            // Add response to local interaction
            interaction.responses.append(response)
            
            // Show success message
            withAnimation {
                showSuccessMessage = true
            }
            
        } catch {
            let errorMsg = repository.handleError(error)
            withAnimation {
                errorMessage = errorMsg
            }
        }
        
        isSubmittingResponse = false
    }
}

// Keep existing ResponseRow unchanged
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
