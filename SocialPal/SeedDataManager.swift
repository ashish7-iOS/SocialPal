//
//  SeedDataManager.swift
//  SocialPal
//
//  Created by Ashish Karna on 24/08/2025.
//


import SwiftData
import Foundation

struct SeedDataManager {
    static func seedData(context: ModelContext) {
        // Create users
        let users = createUsers(context: context)
        
        // Create interactions
        createInteractions(context: context, users: users)
        
        // create documents
        createDocuments(context: context, users: users)
        
        // create events
        createEvents(context: context, users: users)
        
        // Save context
        try? context.save()
    }
    
    private static func createUsers(context: ModelContext) -> [User] {
        let currentUser = User(
            name: "You",
            role: "Software Engineer",
            team: "Engineering",
            location: "Remote",
            avatar: "https://randomuser.me/api/portraits/men/1.jpg",
            hobbies: ["Coding", "Gaming", "Reading", "Coffee", "Hiking"],
            skills: ["Swift", "SwiftUI", "iOS Development", "Git"],
            isCurrentUser: true
        )
        
        let sampleUsers = [
            User(
                name: "Alex Johnson",
                role: "Product Manager",
                team: "Product",
                location: "San Francisco",
                avatar: "https://randomuser.me/api/portraits/men/32.jpg",
                hobbies: ["Hiking", "Photography", "Cooking", "Travel", "Wine Tasting"],
                skills: ["Product Strategy", "UX Design", "Market Research", "Analytics"]
            ),
            User(
                name: "Sarah Williams",
                role: "Frontend Developer",
                team: "Engineering",
                location: "New York",
                avatar: "https://randomuser.me/api/portraits/women/44.jpg",
                hobbies: ["Reading", "Yoga", "Traveling", "Coffee", "Art"],
                skills: ["React", "TypeScript", "CSS", "JavaScript", "Figma"]
            ),
            User(
                name: "Michael Chen",
                role: "Backend Engineer",
                team: "Engineering",
                location: "Austin",
                avatar: "https://randomuser.me/api/portraits/men/67.jpg",
                hobbies: ["Gaming", "Basketball", "Coding", "Music", "Cooking"],
                skills: ["Node.js", "Python", "AWS", "Docker", "PostgreSQL"]
            ),
            User(
                name: "Emily Davis",
                role: "UX Designer",
                team: "Design",
                location: "Chicago",
                avatar: "https://randomuser.me/api/portraits/women/68.jpg",
                hobbies: ["Painting", "Photography", "Hiking", "Yoga", "Reading"],
                skills: ["Figma", "User Research", "Prototyping", "Adobe Creative Suite"]
            ),
            User(
                name: "David Kim",
                role: "Data Scientist",
                team: "Data",
                location: "Seattle",
                avatar: "https://randomuser.me/api/portraits/men/12.jpg",
                hobbies: ["Chess", "Reading", "Running", "Coffee", "Gaming"],
                skills: ["Python", "SQL", "Machine Learning", "Statistics", "Tableau"]
            ),
            User(
                name: "Jessica Lee",
                role: "Marketing Manager",
                team: "Marketing",
                location: "Boston",
                avatar: "https://randomuser.me/api/portraits/women/23.jpg",
                hobbies: ["Writing", "Traveling", "Yoga", "Photography", "Wine Tasting"],
                skills: ["Digital Marketing", "Content Strategy", "SEO", "Analytics"]
            ),
            User(
                name: "Ryan Thompson",
                role: "DevOps Engineer",
                team: "Engineering",
                location: "Denver",
                avatar: "https://randomuser.me/api/portraits/men/45.jpg",
                hobbies: ["Skiing", "Mountain Biking", "Gaming", "Beer Brewing", "Hiking"],
                skills: ["Kubernetes", "AWS", "Docker", "Terraform", "Linux"]
            ),
            User(
                name: "Maria Rodriguez",
                role: "QA Engineer",
                team: "Engineering",
                location: "Miami",
                avatar: "https://randomuser.me/api/portraits/women/67.jpg",
                hobbies: ["Dancing", "Cooking", "Beach Volleyball", "Travel", "Music"],
                skills: ["Test Automation", "Selenium", "API Testing", "Cypress"]
            )
        ]
        
        // Insert all users
        context.insert(currentUser)
        for user in sampleUsers {
            context.insert(user)
        }
        
        return [currentUser] + sampleUsers
    }
    
    private static func createInteractions(context: ModelContext, users: [User]) {
        guard let currentUser = users.first(where: { $0.isCurrentUser }) else { return }
        let otherUsers = users.filter { !$0.isCurrentUser }
        
        let interactions = [
            // Recent poll
            (
                type: InteractionType.poll,
                prompt: "What should we order for lunch tomorrow?",
                options: ["Pizza", "Sushi", "Tacos", "Salad"],
                creator: otherUsers[1], // Sarah Williams
                participants: [currentUser, otherUsers[0], otherUsers[2]],
                daysAgo: 0
            ),
            // Question from current user
            (
                type: InteractionType.question,
                prompt: "Does anyone have experience with SwiftUI animation best practices?",
                options: [] as [String],
                creator: currentUser,
                participants: [otherUsers[1], otherUsers[2], otherUsers[3]],
                daysAgo: 1
            ),
            // Vote
            (
                type: InteractionType.vote,
                prompt: "Should we move our weekly stand-up to Thursday?",
                options: ["Yes", "No"],
                creator: otherUsers[3], // Emily Davis
                participants: [currentUser, otherUsers[0], otherUsers[1]],
                daysAgo: 2
            ),
            // Decision
            (
                type: InteractionType.decision,
                prompt: "Team building event next Friday - escape room adventure?",
                options: [] as [String],
                creator: otherUsers[0], // Alex Johnson
                participants: Array(otherUsers.prefix(5)) + [currentUser],
                daysAgo: 3
            ),
            // Older poll
            (
                type: InteractionType.poll,
                prompt: "Which framework should we use for the new project?",
                options: ["SwiftUI", "UIKit", "React Native", "Flutter"],
                creator: otherUsers[2], // Michael Chen
                participants: [currentUser, otherUsers[1], otherUsers[6]],
                daysAgo: 5
            ),
            // Question about remote work
            (
                type: InteractionType.question,
                prompt: "What are your favorite productivity tools for remote work?",
                options: [] as [String],
                creator: otherUsers[4], // David Kim
                participants: Array(otherUsers.prefix(4)) + [currentUser],
                daysAgo: 7
            )
        ]
        
        for interactionData in interactions {
            let createdAt = Calendar.current.date(byAdding: .day, value: -interactionData.daysAgo, to: Date()) ?? Date()
            
            let interaction = Interaction(
                type: interactionData.type,
                prompt: interactionData.prompt,
                options: interactionData.options,
                creator: interactionData.creator,
                participants: interactionData.participants,
                state: .active
            )
            interaction.createdAt = createdAt
            
            context.insert(interaction)
            
            // Add some responses
            addResponses(to: interaction, users: [interactionData.creator] + interactionData.participants, context: context, createdAt: createdAt)
            
            // Add some chat messages
            addChatMessages(to: interaction, users: [interactionData.creator] + interactionData.participants, context: context, createdAt: createdAt)
        }
    }
    
    private static func addResponses(to interaction: Interaction, users: [User], context: ModelContext, createdAt: Date) {
        let responseCount = Int.random(in: 1...min(users.count, 4))
        let respondingUsers = Array(users.shuffled().prefix(responseCount))
        
        for (index, user) in respondingUsers.enumerated() {
            let responseTime = Calendar.current.date(byAdding: .hour, value: index + 1, to: createdAt) ?? createdAt
            
            let responseValue: String
            if !interaction.options.isEmpty {
                responseValue = interaction.options.randomElement() ?? "Yes"
            } else {
                responseValue = ["Yes", "Sounds good!", "I'm in!", "Great idea!", "Count me in!"].randomElement() ?? "Yes"
            }
            
            let response = InteractionResponse(
                value: responseValue,
                user: user,
                interaction: interaction
            )
            response.respondedAt = responseTime
            
            context.insert(response)
        }
    }
    
    private static func addChatMessages(to interaction: Interaction, users: [User], context: ModelContext, createdAt: Date) {
        guard let creator = interaction.creator else { return }
        
        // Initial message from creator
        let initialMessage = ChatMessage(
            body: "I started this \(interaction.type.rawValue): \"\(interaction.prompt)\"",
            author: creator,
            interaction: interaction
        )
        initialMessage.sentAt = Calendar.current.date(byAdding: .minute, value: 5, to: createdAt) ?? createdAt
        context.insert(initialMessage)
        
        // Add a few more messages
        let chatMessages = [
            "Thanks for setting this up!",
            "Good question!",
            "I have some thoughts on this.",
            "Let me know if you need more details.",
            "This is helpful, thanks!",
            "Looking forward to hearing everyone's input.",
            "Great initiative!"
        ]
        
        let messageCount = Int.random(in: 1...3)
        let chattingUsers = Array(users.filter { $0.id != creator.id }.shuffled().prefix(messageCount))
        
        for (index, user) in chattingUsers.enumerated() {
            let messageTime = Calendar.current.date(byAdding: .minute, value: 10 + (index * 5), to: createdAt) ?? createdAt
            
            let message = ChatMessage(
                body: chatMessages.randomElement() ?? "Thanks!",
                author: user,
                interaction: interaction
            )
            message.sentAt = messageTime
            
            context.insert(message)
        }
    }
    
    private static func createDocuments(context: ModelContext, users: [User]) {
        let documents = [
            (title: "Q1 Planning Document", content: "Strategic planning for first quarter initiatives and goals", type: DocumentType.note, author: users[1], tags: ["planning", "strategy", "Q1"]),
            (title: "SwiftUI Best Practices", content: "Guidelines and patterns for SwiftUI development", type: DocumentType.note, author: users[3], tags: ["development", "swift", "guidelines"]),
            (title: "Team Presentation Template", content: "Standard template for team presentations", type: DocumentType.presentation, author: users[2], tags: ["template", "presentation"]),
            (title: "Budget Spreadsheet 2024", content: "Annual budget tracking and forecasting", type: DocumentType.spreadsheet, author: users[5], tags: ["budget", "finance", "2024"]),
            (title: "API Documentation", content: "Complete REST API documentation for the platform", type: DocumentType.pdf, author: users[4], tags: ["api", "documentation", "backend"]),
            (title: "Onboarding Checklist", content: "New employee onboarding process and requirements", type: DocumentType.note, author: users[6], tags: ["onboarding", "hr", "checklist"])
        ]
        
        for doc in documents {
            let document = Document(
                title: doc.title,
                content: doc.content,
                type: doc.type,
                author: doc.author,
                tags: doc.tags
            )
            context.insert(document)
        }
    }

    private static func createEvents(context: ModelContext, users: [User]) {
        let events = [
           (title: "Weekly Team Standup", eventDescription: "Regular team sync and updates", startDate: Calendar.current.date(byAdding: .day, value: 1, to: Date())!, endDate: Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.date(byAdding: .hour, value: 1, to: Date())!)!, location: "Conference Room A", organizer: users[1], attendees: Array(users.prefix(4)), isAllDay: false),
           (title: "Sprint Planning", eventDescription: "Planning for next development sprint", startDate: Calendar.current.date(byAdding: .day, value: 3, to: Date())!, endDate: Calendar.current.date(byAdding: .day, value: 3, to: Calendar.current.date(byAdding: .hour, value: 2, to: Date())!)!, location: "Virtual", organizer: users[2], attendees: [users[0], users[2], users[3], users[7]], isAllDay: false),
           (title: "Company All-Hands", eventDescription: "Monthly company-wide meeting", startDate: Calendar.current.date(byAdding: .day, value: 7, to: Date())!, endDate: Calendar.current.date(byAdding: .day, value: 7, to: Calendar.current.date(byAdding: .hour, value: 1, to: Date())!)!, location: "Main Auditorium", organizer: users[5], attendees: users, isAllDay: false),
           (title: "Design Review", eventDescription: "Review of new UI/UX designs", startDate: Calendar.current.date(byAdding: .day, value: -2, to: Date())!, endDate: Calendar.current.date(byAdding: .day, value: -2, to: Calendar.current.date(byAdding: .hour, value: 1, to: Date())!)!, location: "Design Studio", organizer: users[4], attendees: [users[0], users[1], users[4]], isAllDay: false),
           (title: "Team Building Event", eventDescription: "Quarterly team building activities", startDate: Calendar.current.date(byAdding: .day, value: 14, to: Date())!, endDate: Calendar.current.date(byAdding: .day, value: 14, to: Calendar.current.date(byAdding: .hour, value: 4, to: Date())!)!, location: "Escape Room Downtown", organizer: users[6], attendees: users, isAllDay: true)
        ]
        
        for event in events {
            let newEvent = Event(
                title: event.title,
                eventDescription: event.eventDescription,
                startDate: event.startDate,
                endDate: event.endDate,
                location: event.location,
                isAllDay: event.isAllDay,
                organizer: event.organizer,
                attendees: event.attendees
            )
            context.insert(newEvent)
        }
    }
}
