//
//  UserResponse.swift
//  SocialPal
//
//  Created by Ashish Karna on 01/09/2025.
//


//
//  APIModels.swift
//  SocialPal
//
//  API Request/Response Models and DTOs
//
//
//  APIModels.swift
//  SocialPal
//
//  API Request/Response Models and DTOs
//

import Foundation

// MARK: - User API Models

/// User response from API
struct UserResponse: Codable, Identifiable {
    let id: String
    let name: String
    let role: String
    let team: String
    let location: String
    let avatar: String
    let hobbies: [String]
    let skills: [String]
    let isCurrentUser: Bool
}

/// Update hobbies request
struct UpdateHobbiesRequest: Codable {
    let hobbies: [String]
}

/// Update hobbies response
struct UpdateHobbiesResponse: Codable {
    let hobbies: [String]
}

// MARK: - Interaction API Models

/// Interaction response from API
struct InteractionResponseDTO: Codable, Identifiable {
    let id: String
    let type: String // "poll", "question", "vote", "decision"
    let prompt: String
    let options: [String]
    let createdAt: Date
    let state: String // "active", "closed"
    let creator: UserSummary
    let participants: [UserSummary]
    let responses: [InteractionResponseData]
}

/// User summary for nested objects
struct UserSummary: Codable, Identifiable {
    let id: String
    let name: String
    let avatar: String
    let role: String?
    
    init(id: String, name: String, avatar: String, role: String? = nil) {
        self.id = id
        self.name = name
        self.avatar = avatar
        self.role = role
    }
}

/// Interaction response data
struct InteractionResponseData: Codable, Identifiable {
    let id: String
    let value: String
    let respondedAt: Date
    let user: UserSummary
}

/// Create interaction request
struct CreateInteractionRequest: Codable {
    let type: String
    let prompt: String
    let options: [String]
    let recipients: [String] // User IDs
}

/// Submit response request
struct SubmitResponseRequest: Codable {
    let value: String
}

// MARK: - Chat API Models

/// Chat message response from API
struct ChatMessageResponse: Codable, Identifiable {
    let id: String
    let body: String
    let sentAt: Date
    let author: UserSummary
}

/// Send message request
struct SendMessageRequest: Codable {
    let body: String
}

// MARK: - Search API Models

/// Search response from API
struct SearchResponse: Codable {
    let results: [SearchResultResponse]
}

/// Search result item
struct SearchResultResponse: Codable, Identifiable {
    let id = UUID()
    let type: String // "user", "interaction", "document", "event"
    let title: String
    let subtitle: String?
    let icon: String
    let color: String
    let data: SearchResultData
    
    private enum CodingKeys: String, CodingKey {
        case type, title, subtitle, icon, color, data
    }
}

/// Generic search result data
struct SearchResultData: Codable {
    let id: String
    let name: String?
    let role: String?
    let prompt: String?
    let title: String?
    
    // Custom initializer to handle different data types
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        id = try container.decode(String.self, forKey: .id)
        name = try container.decodeIfPresent(String.self, forKey: .name)
        role = try container.decodeIfPresent(String.self, forKey: .role)
        prompt = try container.decodeIfPresent(String.self, forKey: .prompt)
        title = try container.decodeIfPresent(String.self, forKey: .title)
    }
    
    private enum CodingKeys: String, CodingKey {
        case id, name, role, prompt, title
    }
}

// MARK: - Static Content API Models

/// Document response from API
struct DocumentResponse: Codable, Identifiable {
    let id: String
    let title: String
    let type: String // "note", "presentation", "spreadsheet", "pdf", "other"
    let author: AuthorSummary
    let createdAt: Date
    let tags: [String]
}

/// Author summary for documents/events
struct AuthorSummary: Codable {
    let name: String
}

/// Event response from API
struct EventResponse: Codable, Identifiable {
    let id: String
    let title: String
    let startDate: Date
    let endDate: Date?
    let location: String
    let organizer: AuthorSummary
}

// MARK: - Model Mapping Extensions

extension UserResponse {
    /// Convert API response to SwiftData User model
    func toUser() -> User {
        let user = User(
            id: self.id,
            name: self.name,
            role: self.role,
            team: self.team,
            location: self.location,
            avatar: self.avatar,
            hobbies: self.hobbies,
            skills: self.skills,
            isCurrentUser: self.isCurrentUser
        )
        return user
    }
}

extension User {
    /// Convert SwiftData User to API request format
    func toUserSummary() -> UserSummary {
        return UserSummary(
            id: self.id,
            name: self.name,
            avatar: self.avatar,
            role: self.role
        )
    }
}

extension InteractionResponseDTO {
    /// Convert API response to SwiftData Interaction model
    func toInteraction() -> Interaction {
        let interactionType = InteractionType(rawValue: self.type) ?? .question
        let interactionState = InteractionState(rawValue: self.state) ?? .active
        
        let interaction = Interaction(
            id: self.id,
            type: interactionType,
            prompt: self.prompt,
            options: self.options,
            state: interactionState
        )
        interaction.createdAt = self.createdAt
        
        return interaction
    }
    
    /// Get creator as User for SwiftData relationships
    func getCreatorUser() -> User {
        return User(
            id: creator.id,
            name: creator.name,
            role: creator.role ?? "Unknown",
            team: "Unknown",
            location: "Unknown",
            avatar: creator.avatar,
            hobbies: [],
            skills: [],
            isCurrentUser: false
        )
    }
    
    /// Get participants as Users for SwiftData relationships
    func getParticipantUsers() -> [User] {
        return participants.map { participant in
            User(
                id: participant.id,
                name: participant.name,
                role: participant.role ?? "Unknown",
                team: "Unknown",
                location: "Unknown",
                avatar: participant.avatar,
                hobbies: [],
                skills: [],
                isCurrentUser: false
            )
        }
    }
    
    /// Get responses as InteractionResponse models for SwiftData
    func getInteractionResponses() -> [InteractionResponse] {
        return responses.map { response in
            let user = User(
                id: response.user.id,
                name: response.user.name,
                role: response.user.role ?? "Unknown",
                team: "Unknown",
                location: "Unknown",
                avatar: response.user.avatar,
                hobbies: [],
                skills: [],
                isCurrentUser: false
            )
            
            let interactionResponse = InteractionResponse(
                id: response.id,
                value: response.value,
                user: user,
                interaction: nil
            )
            interactionResponse.respondedAt = response.respondedAt
            
            return interactionResponse
        }
    }
}

extension Interaction {
    /// Convert SwiftData Interaction to API request format
    func toCreateRequest(recipients: [String]) -> CreateInteractionRequest {
        return CreateInteractionRequest(
            type: self.type.rawValue,
            prompt: self.prompt,
            options: self.options,
            recipients: recipients
        )
    }
}

extension ChatMessageResponse {
    /// Convert API response to SwiftData ChatMessage model
    func toChatMessage() -> ChatMessage {
        let author = User(
            id: self.author.id,
            name: self.author.name,
            role: self.author.role ?? "Unknown",
            team: "Unknown",
            location: "Unknown",
            avatar: self.author.avatar,
            hobbies: [],
            skills: [],
            isCurrentUser: false
        )
        
        let chatMessage = ChatMessage(
            id: self.id,
            body: self.body,
            author: author,
            interaction: nil
        )
        chatMessage.sentAt = self.sentAt
        
        return chatMessage
    }
}

extension ChatMessage {
    /// Convert SwiftData ChatMessage to API response format
    func toChatMessageResponse() -> ChatMessageResponse {
        return ChatMessageResponse(
            id: self.id,
            body: self.body,
            sentAt: self.sentAt,
            author: UserSummary(
                id: self.author?.id ?? "",
                name: self.author?.name ?? "Unknown",
                avatar: self.author?.avatar ?? ""
            )
        )
    }
}

extension SearchResultResponse {
    /// Convert API search result to CommandPalette SearchResult model
    func toSearchResult() -> SearchResult {
        let resultType: SearchResultType
        switch self.type {
        case "user":
            resultType = .user
        case "interaction":
            resultType = .interaction
        case "document":
            resultType = .document
        case "event":
            resultType = .event
        default:
            resultType = .user
        }
        
        return SearchResult(
            type: resultType,
            title: self.title,
            subtitle: self.subtitle,
            icon: self.icon,
            color: self.color,
            data: self.data
        )
    }
}

extension DocumentResponse {
    /// Convert API response to SwiftData Document model
    func toDocument() -> Document {
        let documentType = DocumentType(rawValue: self.type) ?? .other
        
        let author = User(
            id: UUID().uuidString, // Generate ID since not provided
            name: self.author.name,
            role: "Unknown",
            team: "Unknown",
            location: "Unknown",
            avatar: "",
            hobbies: [],
            skills: [],
            isCurrentUser: false
        )
        
        let document = Document(
            id: self.id,
            title: self.title,
            type: documentType,
            author: author,
            tags: self.tags
        )
        document.createdAt = self.createdAt
        document.lastModified = self.createdAt
        
        return document
    }
}

extension EventResponse {
    /// Convert API response to SwiftData Event model
    func toEvent() -> Event {
        let organizer = User(
            id: UUID().uuidString, // Generate ID since not provided
            name: self.organizer.name,
            role: "Unknown",
            team: "Unknown",
            location: "Unknown",
            avatar: "",
            hobbies: [],
            skills: [],
            isCurrentUser: false
        )
        
        let event = Event(
            id: self.id,
            title: self.title,
            startDate: self.startDate,
            endDate: self.endDate ?? self.startDate,
            location: self.location,
            organizer: organizer
        )
        
        return event
    }
}

// MARK: - Validation Extensions

extension CreateInteractionRequest {
    /// Validate request data
    var isValid: Bool {
        guard !prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !recipients.isEmpty else {
            return false
        }
        
        // Validate options for poll/vote types
        if type == "poll" || type == "vote" {
            let validOptions = options.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            return validOptions.count >= 2
        }
        
        return true
    }
}

extension UpdateHobbiesRequest {
    /// Validate hobbies array
    var isValid: Bool {
        return hobbies.count <= 20 && hobbies.allSatisfy { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }
}

extension SendMessageRequest {
    /// Validate message body
    var isValid: Bool {
        let trimmed = body.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && trimmed.count <= 1000
    }
}
