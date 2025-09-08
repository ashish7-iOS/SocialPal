//
//  Models.swift
//  SocialPal
//
//  Created by Ashish Karna on 24/08/2025.
//

import SwiftData
import Foundation

@Model
class User {
    var id: String
    var name: String
    var role: String
    var team: String
    var location: String
    var avatar: String
    var hobbies: [String]
    var skills: [String]
    var isCurrentUser: Bool
    
    @Relationship(deleteRule: .cascade) var createdInteractions: [Interaction] = []
    @Relationship(deleteRule: .cascade) var chatMessages: [ChatMessage] = []
    
    init(id: String = UUID().uuidString,
         name: String,
         role: String,
         team: String,
         location: String,
         avatar: String,
         hobbies: [String] = [],
         skills: [String] = [],
         isCurrentUser: Bool = false) {
        self.id = id
        self.name = name
        self.role = role
        self.team = team
        self.location = location
        self.avatar = avatar
        self.hobbies = hobbies
        self.skills = skills
        self.isCurrentUser = isCurrentUser
    }
}

@Model
class Interaction {
    var id: String
    var type: InteractionType
    var prompt: String
    var options: [String]
    var createdAt: Date
    var state: InteractionState
    
    @Relationship var creator: User?
    @Relationship var participants: [User] = []
    @Relationship(deleteRule: .cascade) var responses: [InteractionResponse] = []
    @Relationship(deleteRule: .cascade) var chatMessages: [ChatMessage] = []
    
    init(id: String = UUID().uuidString,
         type: InteractionType,
         prompt: String,
         options: [String] = [],
         creator: User? = nil,
         participants: [User] = [],
         state: InteractionState = .active) {
        self.id = id
        self.type = type
        self.prompt = prompt
        self.options = options
        self.createdAt = Date()
        self.creator = creator
        self.participants = participants
        self.state = state
    }
}

@Model
class InteractionResponse {
    var id: String
    var value: String
    var respondedAt: Date
    
    @Relationship var user: User?
    @Relationship var interaction: Interaction?
    
    init(id: String = UUID().uuidString, value: String, user: User? = nil, interaction: Interaction? = nil) {
        self.id = id
        self.value = value
        self.respondedAt = Date()
        self.user = user
        self.interaction = interaction
    }
}

@Model
class ChatMessage {
    var id: String
    var body: String
    var sentAt: Date
    
    @Relationship var author: User?
    @Relationship var interaction: Interaction?
    
    init(id: String = UUID().uuidString, body: String, author: User? = nil, interaction: Interaction? = nil) {
        self.id = id
        self.body = body
        self.sentAt = Date()
        self.author = author
        self.interaction = interaction
    }
}

enum InteractionType: String, CaseIterable, Codable {
    case poll = "poll"
    case question = "question"
    case vote = "vote"
    case decision = "decision"
    
    var icon: String {
        switch self {
        case .poll: return "chart.bar.fill"
        case .question: return "questionmark.circle.fill"
        case .vote: return "checkmark.square.fill"
        case .decision: return "clipboard.fill"
        }
    }
    
    var color: String {
        switch self {
        case .poll: return "blue"
        case .question: return "purple"
        case .vote: return "green"
        case .decision: return "orange"
        }
    }
}

enum InteractionState: String, Codable {
    case active = "active"
    case closed = "closed"
}

// Search Result Model for Command Palette
struct SearchResult: Identifiable, Hashable {
    let id = UUID()
    let type: SearchResultType
    let title: String
    let subtitle: String?
    let icon: String
    let color: String
    let data: Any?
    
    static func == (lhs: SearchResult, rhs: SearchResult) -> Bool {
        lhs.id == rhs.id
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

enum SearchResultType {
    case user
    case interaction
    case command
    case document
    case event
}

// View Models
@Observable
class AppViewModel {
    var currentTab: Tab = .home
    var showCommandPalette = false
    var selectedUser: User?
    var selectedInteraction: Interaction?
    var currentChat: ChatSession?
    var showInteractionModal = false
    var showNotificationModal = false
    var notificationInteraction: Interaction?
    
    enum Tab: CaseIterable {
        case home, directory, interactions, profile
        
        var title: String {
            switch self {
            case .home: return "Home"
            case .directory: return "Directory"
            case .interactions: return "Interactions"
            case .profile: return "Profile"
            }
        }
        
        var icon: String {
            switch self {
            case .home: return "house.fill"
            case .directory: return "person.2.fill"
            case .interactions: return "arrow.left.arrow.right"
            case .profile: return "person.fill"
            }
        }
    }
}

struct ChatSession: Identifiable {
    let id = UUID()
    let interaction: Interaction
    var messages: [ChatMessage]
}

@Observable
class InteractionCreationViewModel {
    var type: InteractionType = .poll
    var prompt = ""
    var options = ["", ""]
    var selectedRecipients: [User] = []
    var recipientSearch = ""
    
    var canSend: Bool {
        let hasPrompt = !prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasRecipients = !selectedRecipients.isEmpty
        
        if type == .poll || type == .vote {
            let validOptions = options.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            return hasPrompt && hasRecipients && validOptions.count >= 2
        }
        
        return hasPrompt && hasRecipients
    }
    
    func reset() {
        type = .poll
        prompt = ""
        options = ["", ""]
        selectedRecipients = []
        recipientSearch = ""
    }
}

@Observable
class CommandPaletteViewModel {
    var searchText = ""
    var results: [SearchResult] = []
    var selectedIndex = -1
    
    func search(users: [User], interactions: [Interaction], documents: [Document], events: [Event]) {
        guard !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            results = []
            selectedIndex = -1
            return
        }
        
        let query = searchText.lowercased()
        var searchResults: [SearchResult] = []
        
        // Search users
        let userResults = users.filter { user in
            user.name.lowercased().contains(query) ||
            user.role.lowercased().contains(query) ||
            user.hobbies.contains { $0.lowercased().contains(query) }
        }.prefix(3).map { user in
            SearchResult(
                type: .user,
                title: user.name,
                subtitle: user.role,
                icon: "person.fill",
                color: "blue",
                data: user
            )
        }
        
        // Search interactions
        let interactionResults = interactions.filter { interaction in
            interaction.prompt.lowercased().contains(query)
        }.prefix(2).map { interaction in
            SearchResult(
                type: .interaction,
                title: interaction.prompt,
                subtitle: "\(interaction.type.rawValue.capitalized) • \(interaction.creator?.name ?? "")",
                icon: interaction.type.icon,
                color: interaction.type.color,
                data: interaction
            )
        }
        
        // Search documents
        let documentResults = documents.filter { document in
            document.title.lowercased().contains(query) ||
            document.content.lowercased().contains(query) ||
            document.tags.contains { $0.lowercased().contains(query) }
        }.prefix(2).map { document in
            SearchResult(
                type: .document,
                title: document.title,
                subtitle: "Document • \(document.author?.name ?? "Unknown")",
                icon: document.type.icon,
                color: "blue",
                data: document
            )
        }
        
        // Search events
        let eventResults = events.filter { event in
            event.title.lowercased().contains(query) ||
            event.eventDescription.lowercased().contains(query) ||
            event.location.lowercased().contains(query)
        }.prefix(2).map { event in
            SearchResult(
                type: .event,
                title: event.title,
                subtitle: "Event • \(event.startDate.formatted(date: .abbreviated, time: .omitted))",
                icon: "calendar.circle.fill",
                color: "green",
                data: event
            )
        }
        
        // Commands
        let commands = [
            SearchResult(type: .command, title: "Create new poll", subtitle: nil, icon: "chart.bar.fill", color: "blue", data: InteractionType.poll),
            SearchResult(type: .command, title: "Ask a question", subtitle: nil, icon: "questionmark.circle.fill", color: "purple", data: InteractionType.question),
            SearchResult(type: .command, title: "Start a vote", subtitle: nil, icon: "checkmark.square.fill", color: "green", data: InteractionType.vote)
        ].filter { $0.title.lowercased().contains(query) }
        
        searchResults.append(contentsOf: userResults)
        searchResults.append(contentsOf: interactionResults)
        searchResults.append(contentsOf: documentResults)
        searchResults.append(contentsOf: eventResults)
        searchResults.append(contentsOf: commands)
        
        results = searchResults
        selectedIndex = results.isEmpty ? -1 : 0
    }
    
    func moveSelection(_ direction: Int) {
        guard !results.isEmpty else { return }
        selectedIndex = (selectedIndex + direction + results.count) % results.count
    }
    
    func reset() {
        searchText = ""
        results = []
        selectedIndex = -1
    }
    
    // Remove the local search method since we're now using API
    func clearResults() {
        results = []
        selectedIndex = -1
    }
}

@Model
class Document {
    var id: String
    var title: String
    var content: String
    var type: DocumentType
    var createdAt: Date
    var lastModified: Date
    var tags: [String]
    
    @Relationship var author: User?
    
    init(id: String = UUID().uuidString,
         title: String,
         content: String = "",
         type: DocumentType,
         author: User? = nil,
         tags: [String] = []) {
        self.id = id
        self.title = title
        self.content = content
        self.type = type
        self.createdAt = Date()
        self.lastModified = Date()
        self.author = author
        self.tags = tags
    }
}

@Model
class Event {
    var id: String
    var title: String
    var eventDescription: String
    var startDate: Date
    var endDate: Date
    var location: String
    var isAllDay: Bool
    var attendees: [User]
    
    @Relationship var organizer: User?
    
    init(id: String = UUID().uuidString,
         title: String,
         eventDescription: String = "",
         startDate: Date,
         endDate: Date,
         location: String = "",
         isAllDay: Bool = false,
         organizer: User? = nil,
         attendees: [User] = []) {
        self.id = id
        self.title = title
        self.eventDescription = eventDescription
        self.startDate = startDate
        self.endDate = endDate
        self.location = location
        self.isAllDay = isAllDay
        self.organizer = organizer
        self.attendees = attendees
    }
}

enum DocumentType: String, CaseIterable, Codable {
    case note = "note"
    case presentation = "presentation"
    case spreadsheet = "spreadsheet"
    case pdf = "pdf"
    case other = "other"
    
    var icon: String {
        switch self {
        case .note: return "doc.text.fill"
        case .presentation: return "doc.richtext.fill"
        case .spreadsheet: return "tablecells.fill"
        case .pdf: return "doc.fill"
        case .other: return "folder.fill"
        }
    }
}
