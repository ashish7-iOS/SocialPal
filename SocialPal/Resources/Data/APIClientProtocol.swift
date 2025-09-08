//
//  APIClientProtocol.swift
//  SocialPal
//
//  Created by Ashish Karna on 01/09/2025.
//


//
//  APIClient.swift
//  SocialPal
//
//  API Client Implementation with DTO mapping
//

import Foundation
import SwiftData

// MARK: - API Client Protocol
protocol APIClientProtocol {
    func getAllUsers() async throws -> [User]
    func getCurrentUser() async throws -> User
    func updateUserHobbies(_ hobbies: [String]) async throws -> [String]
    
    func getAllInteractions() async throws -> [Interaction]
    func getSentInteractions() async throws -> [Interaction]
    func getReceivedInteractions() async throws -> [Interaction]
    func createInteraction(_ interaction: Interaction, recipients: [User]) async throws -> Interaction
    func submitResponse(interactionId: String, value: String) async throws -> InteractionResponse
    
    func getMessages(interactionId: String) async throws -> [ChatMessage]
    func sendMessage(interactionId: String, body: String) async throws -> ChatMessage
    
    func globalSearch(query: String) async throws -> [SearchResult]
    func getDocuments() async throws -> [Document]
    func getEvents() async throws -> [Event]
}

// MARK: - API Client Implementation
@Observable
class APIClient: APIClientProtocol {
    private let apiManager: APIManager
    
    init(apiManager: APIManager = APIManager()) {
        self.apiManager = apiManager
    }
    
    // MARK: - User Operations
    
    func getAllUsers() async throws -> [User] {
        let userResponses = try await apiManager.userAPI.getAllUsers()
        return userResponses.map { $0.toUser() }
    }
    
    func getCurrentUser() async throws -> User {
        let userResponse = try await apiManager.userAPI.getCurrentUser()
        return userResponse.toUser()
    }
    
    func updateUserHobbies(_ hobbies: [String]) async throws -> [String] {
        let response = try await apiManager.userAPI.updateUserHobbies(hobbies)
        return response.hobbies
    }
    
    // MARK: - Interaction Operations
    
    func getAllInteractions() async throws -> [Interaction] {
        let interactionDTOs = try await apiManager.interactionAPI.getAllInteractions()
        return await convertInteractionDTOs(interactionDTOs)
    }
    
    func getSentInteractions() async throws -> [Interaction] {
        let interactionDTOs = try await apiManager.interactionAPI.getSentInteractions()
        return await convertInteractionDTOs(interactionDTOs)
    }
    
    func getReceivedInteractions() async throws -> [Interaction] {
        let interactionDTOs = try await apiManager.interactionAPI.getReceivedInteractions()
        return await convertInteractionDTOs(interactionDTOs)
    }
    
    func createInteraction(_ interaction: Interaction, recipients: [User]) async throws -> Interaction {
        let request = CreateInteractionRequest(
            type: interaction.type.rawValue,
            prompt: interaction.prompt,
            options: interaction.options,
            recipients: recipients.map { $0.id }
        )
        
        let interactionDTO = try await apiManager.interactionAPI.createInteraction(request)
        let newInteraction = interactionDTO.toInteraction()
        
        // Set relationships
        newInteraction.creator = interactionDTO.getCreatorUser()
        newInteraction.participants = interactionDTO.getParticipantUsers()
        
        return newInteraction
    }
    
    func submitResponse(interactionId: String, value: String) async throws -> InteractionResponse {
        let responseData = try await apiManager.interactionAPI.submitResponse(
            interactionId: interactionId,
            value: value
        )
        
        // Create InteractionResponse (SwiftData model)
        let user = User(
            id: responseData.user.id,
            name: responseData.user.name,
            role: responseData.user.role ?? "Unknown",
            team: "Unknown",
            location: "Unknown",
            avatar: responseData.user.avatar,
            hobbies: [],
            skills: [],
            isCurrentUser: false
        )
        
        let interactionResponse = InteractionResponse(
            id: responseData.id,
            value: responseData.value,
            user: user,
            interaction: nil
        )
        interactionResponse.respondedAt = responseData.respondedAt
        
        return interactionResponse
    }
    
    // MARK: - Chat Operations
    
    func getMessages(interactionId: String) async throws -> [ChatMessage] {
        let messageResponses = try await apiManager.chatAPI.getMessages(interactionId: interactionId)
        return messageResponses.map { $0.toChatMessage() }
    }
    
    func sendMessage(interactionId: String, body: String) async throws -> ChatMessage {
        let messageResponse = try await apiManager.chatAPI.sendMessage(
            interactionId: interactionId,
            body: body
        )
        return messageResponse.toChatMessage()
    }
    
    // MARK: - Search Operations
    
    func globalSearch(query: String) async throws -> [SearchResult] {
        let searchResponse = try await apiManager.searchAPI.globalSearch(query: query)
        return searchResponse.results.map { $0.toSearchResult() }
    }
    
    // MARK: - Static Content Operations
    
    func getDocuments() async throws -> [Document] {
        let documentResponses = try await apiManager.staticContentAPI.getDocuments()
        return documentResponses.map { $0.toDocument() }
    }
    
    func getEvents() async throws -> [Event] {
        let eventResponses = try await apiManager.staticContentAPI.getEvents()
        return eventResponses.map { $0.toEvent() }
    }
    
    // MARK: - Helper Methods
    
    private func convertInteractionDTOs(_ dtos: [InteractionResponseDTO]) async -> [Interaction] {
        return dtos.map { dto in
            let interaction = dto.toInteraction()
            
            // Set relationships from DTO
            interaction.creator = dto.getCreatorUser()
            interaction.participants = dto.getParticipantUsers()
            
            // Convert and set responses
            let responses = dto.getInteractionResponses()
            for response in responses {
                response.interaction = interaction
            }
            
            return interaction
        }
    }
}

// MARK: - Repository Pattern Implementation
@Observable
class SocialPalRepository {
    private let apiClient: APIClientProtocol
    private let modelContext: ModelContext?
    
    init(apiClient: APIClientProtocol = APIClient(), modelContext: ModelContext? = nil) {
        self.apiClient = apiClient
        self.modelContext = modelContext
    }
    
    // MARK: - User Repository Methods
    
    func fetchUsers() async throws -> [User] {
        do {
            let users = try await apiClient.getAllUsers()
            
            // Optionally sync with SwiftData
            if let context = modelContext {
                await MainActor.run {
                    // Clear existing users and insert new ones
                    try? context.delete(model: User.self)
                    for user in users {
                        context.insert(user)
                    }
                    try? context.save()
                }
            }
            
            return users
        } catch {
            // Fallback to local data if API fails
            return await fetchLocalUsers()
        }
    }
    
    func fetchCurrentUser() async throws -> User {
        do {
            return try await apiClient.getCurrentUser()
        } catch {
            // Fallback to local current user
            return await fetchLocalCurrentUser()
        }
    }
    
    func updateCurrentUserHobbies(_ hobbies: [String]) async throws -> [String] {
        do {
            let updatedHobbies = try await apiClient.updateUserHobbies(hobbies)
            
            // Update local user if available
            if let context = modelContext {
                await MainActor.run {
                    let descriptor = FetchDescriptor<User>(predicate: #Predicate { $0.isCurrentUser })
                    if let currentUser = try? context.fetch(descriptor).first {
                        currentUser.hobbies = updatedHobbies
                        try? context.save()
                    }
                }
            }
            
            return updatedHobbies
        } catch {
            throw error
        }
    }
    
    // MARK: - Interaction Repository Methods
    
    func fetchInteractions() async throws -> [Interaction] {
        do {
            let interactions = try await apiClient.getAllInteractions()
            
            // Sync with SwiftData
            if let context = modelContext {
                await MainActor.run {
                    // Update local interactions
                    for interaction in interactions {
                        context.insert(interaction)
                    }
                    try? context.save()
                }
            }
            
            return interactions
        } catch {
            return await fetchLocalInteractions()
        }
    }
    
    func fetchSentInteractions() async throws -> [Interaction] {
        return try await apiClient.getSentInteractions()
    }
    
    func fetchReceivedInteractions() async throws -> [Interaction] {
        return try await apiClient.getReceivedInteractions()
    }
    
    func createInteraction(_ interaction: Interaction, recipients: [User]) async throws -> Interaction {
        do {
            let createdInteraction = try await apiClient.createInteraction(interaction, recipients: recipients)
            
            // Add to local storage
            if let context = modelContext {
                await MainActor.run {
                    context.insert(createdInteraction)
                    try? context.save()
                }
            }
            
            return createdInteraction
        } catch {
            throw error
        }
    }
    
    func submitInteractionResponse(interactionId: String, value: String) async throws -> InteractionResponse {
        do {
            let response = try await apiClient.submitResponse(interactionId: interactionId, value: value)
            
            // Add to local storage
            if let context = modelContext {
                await MainActor.run {
                    context.insert(response)
                    try? context.save()
                }
            }
            
            return response
        } catch {
            throw error
        }
    }
    
    // MARK: - Chat Repository Methods
    
    func fetchMessages(interactionId: String) async throws -> [ChatMessage] {
        do {
            return try await apiClient.getMessages(interactionId: interactionId)
        } catch {
            return await fetchLocalMessages(interactionId: interactionId)
        }
    }
    
    func sendMessage(interactionId: String, body: String) async throws -> ChatMessage {
        do {
            let message = try await apiClient.sendMessage(interactionId: interactionId, body: body)
            
            // Add to local storage
            if let context = modelContext {
                await MainActor.run {
                    context.insert(message)
                    try? context.save()
                }
            }
            
            return message
        } catch {
            throw error
        }
    }
    
    // MARK: - Search Repository Methods
    
    func searchContent(query: String) async throws -> [SearchResult] {
        return try await apiClient.globalSearch(query: query)
    }
    
    // MARK: - Static Content Repository Methods
    
    func fetchDocuments() async throws -> [Document] {
        return try await apiClient.getDocuments()
    }
    
    func fetchEvents() async throws -> [Event] {
        return try await apiClient.getEvents()
    }
    
    // MARK: - Local Fallback Methods
    
    @MainActor
    private func fetchLocalUsers() -> [User] {
        guard let context = modelContext else { return [] }
        let descriptor = FetchDescriptor<User>()
        return (try? context.fetch(descriptor)) ?? []
    }
    
    @MainActor
    private func fetchLocalCurrentUser() -> User {
        guard let context = modelContext else {
            return User(name: "Unknown", role: "Unknown", team: "Unknown", location: "Unknown", avatar: "", isCurrentUser: true)
        }
        let descriptor = FetchDescriptor<User>(predicate: #Predicate { $0.isCurrentUser })
        return (try? context.fetch(descriptor).first) ?? User(name: "Unknown", role: "Unknown", team: "Unknown", location: "Unknown", avatar: "", isCurrentUser: true)
    }
    
    @MainActor
    private func fetchLocalInteractions() -> [Interaction] {
        guard let context = modelContext else { return [] }
        let descriptor = FetchDescriptor<Interaction>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        return (try? context.fetch(descriptor)) ?? []
    }
    
    @MainActor
    private func fetchLocalMessages(interactionId: String) -> [ChatMessage] {
        guard let context = modelContext else { return [] }
        let descriptor = FetchDescriptor<ChatMessage>(
            predicate: #Predicate<ChatMessage> { $0.interaction?.id == interactionId },
            sortBy: [SortDescriptor(\.sentAt)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }
}

// MARK: - Intelligent Targeting Implementation
extension SocialPalRepository {
    
    func getIntelligentRecipients(for creator: User, type: InteractionType, count: Int = 5) async throws -> [User] {
        let allUsers = try await fetchUsers()
        let otherUsers = allUsers.filter { !$0.isCurrentUser && $0.id != creator.id }
        
        // Score users based on targeting algorithm from ContentView.swift
        let scoredUsers = otherUsers.map { candidate -> (User, Double) in
            var score = 0.0
            
            // Hobby overlap (50% weight)
            let creatorHobbies = Set(creator.hobbies)
            let candidateHobbies = Set(candidate.hobbies)
            let commonHobbies = creatorHobbies.intersection(candidateHobbies)
            let maxHobbies = max(creatorHobbies.count, candidateHobbies.count)
            if maxHobbies > 0 {
                score += Double(commonHobbies.count) / Double(maxHobbies) * 0.5
            }
            
            // Team proximity (20% weight)
            if creator.team == candidate.team {
                score += 0.2
            } else if creator.team.components(separatedBy: " ").first == candidate.team.components(separatedBy: " ").first {
                score += 0.1
            }
            
            // Past interactions (30% weight) - simplified for hackathon
            // In real implementation, this would check interaction history
            score += 0.3
            
            return (candidate, score)
        }
        
        // Return top scored users
        return scoredUsers
            .sorted { $0.1 > $1.1 }
            .prefix(count)
            .map { $0.0 }
    }
}

// MARK: - Error Handling Extensions
extension SocialPalRepository {
    
    func handleError(_ error: Error) -> String {
        if let apiError = error as? APIError {
            return apiError.localizedDescription
        } else {
            return "An unexpected error occurred: \(error.localizedDescription)"
        }
    }
    
    func isNetworkError(_ error: Error) -> Bool {
        if let apiError = error as? APIError {
            switch apiError {
            case .networkError, .invalidURL:
                return true
            default:
                return false
            }
        }
        return false
    }
}