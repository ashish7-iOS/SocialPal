//
//  ContentView.swift
//  SocialPal
//
//  Created by Ashish Karna on 24/08/2025.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = AppViewModel()
    @State private var commandViewModel = CommandPaletteViewModel()
    @State private var interactionViewModel = InteractionCreationViewModel()
    
    @Query(sort: \User.name) private var users: [User]
    @Query(sort: \Interaction.createdAt, order: .reverse) private var interactions: [Interaction]
    @Query(sort: \Document.title) private var documents: [Document]
    @Query(sort: \Event.startDate) private var events: [Event]
    
    @State private var currentUser: User?

    var body: some View {
        TabView(selection: $viewModel.currentTab) {
            ForEach(AppViewModel.Tab.allCases, id: \.self) { tab in
                NavigationStack {
                    VStack(spacing: 0) {
                        // Navigation Header
                        navigationHeader
                        
                        // Tab Content
                        getTabContent(for: tab)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
                .tabItem {
                    Image(systemName: tab.icon)
                    Text(tab.title)
                }
                .tag(tab)
            }
        }
        .overlay(alignment: .center) {
            if viewModel.showNotificationModal, let interaction = viewModel.notificationInteraction {
                notificationOverlay(interaction: interaction)
            }
        }
        .sheet(isPresented: $viewModel.showCommandPalette) {
            CommandPaletteView(
                viewModel: commandViewModel,
                onDismiss: {
                    viewModel.showCommandPalette = false
                    commandViewModel.reset()
                },
                onSelectUser: { user in
                    viewModel.selectedUser = user
                    viewModel.showCommandPalette = false
                    commandViewModel.reset()
                },
                onSelectInteraction: { interaction in
                    viewModel.selectedInteraction = interaction
                    viewModel.showCommandPalette = false
                    commandViewModel.reset()
                },
                onStartInteraction: { type in
                    startInteraction(type: type)
                    viewModel.showCommandPalette = false
                    commandViewModel.reset()
                },
                modelContext: modelContext
            )
        }
        .sheet(isPresented: $viewModel.showInteractionModal) {
            InteractionCreationView(
                viewModel: interactionViewModel,
                currentUser: currentUser,
                onDismiss: {
                    viewModel.showInteractionModal = false
                    interactionViewModel.reset()
                },
                onSend: {
                    viewModel.showInteractionModal = false
                    interactionViewModel.reset()
                },
                modelContext: modelContext
            )
        }
        .sheet(item: Binding<User?>(
            get: { viewModel.selectedUser },
            set: { viewModel.selectedUser = $0 }
        )) { user in
            UserProfileView(user: user) {
                startInteractionWith(user: user)
                viewModel.selectedUser = nil
            }
        }
        .sheet(item: Binding<Interaction?>(
            get: { viewModel.selectedInteraction },
            set: { viewModel.selectedInteraction = $0 }
        )) { interaction in
            InteractionDetailView(
                interaction: interaction,
                currentUser: currentUser,
                onOpenChat: { interaction in
                    viewModel.currentChat = ChatSession(interaction: interaction, messages: Array(interaction.chatMessages))
                    viewModel.selectedInteraction = nil
                },
                modelContext: modelContext  // Add this line
            )
        }
        .sheet(item: Binding<ChatSession?>(
            get: { viewModel.currentChat },
            set: { viewModel.currentChat = $0 }
        )) { chatSession in
            ChatView(chatSession: chatSession, currentUser: currentUser, modelContext: modelContext)
        }
        .task {
            await loadCurrentUser()
        }
    }

    @ViewBuilder
    private func getTabContent(for tab: AppViewModel.Tab) -> some View {
        switch tab {
        case .home:
            HomeView(
                currentUser: currentUser,
                onCreateInteraction: { type in
                    startInteraction(type: type)
                },
                onViewInteraction: { interaction in
                    viewModel.selectedInteraction = interaction
                },
                onOpenChat: { interaction in
                    viewModel.currentChat = ChatSession(interaction: interaction, messages: Array(interaction.chatMessages))
                },
                modelContext: modelContext
            )
        case .directory:
            DirectoryView(
                onUserTap: { user in
                    viewModel.selectedUser = user
                },
                onStartInteraction: { user in
                    startInteractionWith(user: user)
                },
                modelContext: modelContext
            )
        case .interactions:
            InteractionsView(
                interactions: interactions,
                currentUser: currentUser,
                onViewInteraction: { interaction in
                    viewModel.selectedInteraction = interaction
                },
                onOpenChat: { interaction in
                    viewModel.currentChat = ChatSession(interaction: interaction, messages: Array(interaction.chatMessages))
                }
            )

        case .profile:
            if let currentUser = currentUser {
                ProfileView(user: currentUser, interactions: interactions, modelContext: modelContext)
            }
        }
    }
    
    // MARK: - Navigation Header
    private var navigationHeader: some View {
        HStack {
            HStack(spacing: 8) {
                Image(systemName: "bubble.left.and.bubble.right.fill")
                    .foregroundStyle(.blue)
                    .font(.title2)
                Text("SocialPal")
                    .font(.title2)
                    .fontWeight(.semibold)
            }
            
            Spacer()
            
            Button {
                viewModel.showCommandPalette = true
            } label: {
                Label("Command", systemImage: "bolt.fill")
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }
    
    // MARK: - Notification Overlay
    private func notificationOverlay(interaction: Interaction) -> some View {
        Color.black.opacity(0.4)
            .ignoresSafeArea()
            .onTapGesture {
                viewModel.showNotificationModal = false
                viewModel.notificationInteraction = nil
            }
            .overlay {
                NotificationView(
                    interaction: interaction,
                    currentUser: currentUser,
                    onDismiss: {
                        viewModel.showNotificationModal = false
                        viewModel.notificationInteraction = nil
                    },
                    onRespond: { response in
                        respondToInteraction(interaction, response: response)
                        viewModel.showNotificationModal = false
                        viewModel.notificationInteraction = nil
                    },
                    onOpenChat: {
                        viewModel.currentChat = ChatSession(interaction: interaction, messages: Array(interaction.chatMessages))
                        viewModel.showNotificationModal = false
                        viewModel.notificationInteraction = nil
                    }
                )
                .padding(.horizontal, 16)
            }
    }
    
    private func loadCurrentUser() async {
        do {
            currentUser = try await SocialPalRepository(modelContext: modelContext).fetchCurrentUser()
        } catch {
            // Handle error or fallback to local data
        }
    }
    
    // MARK: - Helper Methods
    private func startInteraction(type: InteractionType) {
        interactionViewModel.type = type
        interactionViewModel.selectedRecipients = [] // Remove local targeting
        viewModel.showInteractionModal = true
    }
    
    private func startInteractionWith(user: User) {
        interactionViewModel.type = .question
        interactionViewModel.selectedRecipients = [user]
        viewModel.showInteractionModal = true
    }
    
//    private func intelligentRecipientSelection(for type: InteractionType) -> [User] {
//        guard let currentUser = currentUser else { return [] }
//        
//        let otherUsers = users.filter { !$0.isCurrentUser }
//        
//        let scoredUsers = otherUsers.map { user -> (User, Double) in
//            var score = 0.0
//            
//            // Hobby overlap (50% weight)
//            let commonHobbies = Set(currentUser.hobbies).intersection(Set(user.hobbies))
//            score += Double(commonHobbies.count) * 0.5
//            
//            // Team proximity (20% weight)
//            if currentUser.team == user.team {
//                score += 0.2
//            } else if currentUser.team.components(separatedBy: " ").first == user.team.components(separatedBy: " ").first {
//                score += 0.1
//            }
//            
//            // Past interactions (30% weight)
//            let pastInteractions = interactions.filter { interaction in
//                (interaction.creator?.id == currentUser.id && interaction.participants.contains { $0.id == user.id }) ||
//                (interaction.creator?.id == user.id && interaction.participants.contains { $0.id == currentUser.id })
//            }.count
//            score += min(Double(pastInteractions) / 5.0, 1.0) * 0.3
//            
//            return (user, score)
//        }
//        
//        return scoredUsers
//            .sorted { $0.1 > $1.1 }
//            .prefix(5)
//            .map { $0.0 }
//    }
//    
//    private func createInteraction(_ newInteraction: (type: InteractionType, prompt: String, options: [String], recipients: [User])) {
//        guard let currentUser = currentUser else { return }
//        
//        let interaction = Interaction(
//            type: newInteraction.type,
//            prompt: newInteraction.prompt,
//            options: newInteraction.options,
//            creator: currentUser,
//            participants: newInteraction.recipients
//        )
//        
//        modelContext.insert(interaction)
//        
//        // Create initial chat message
//        let initialMessage = ChatMessage(
//            body: "I started this \(newInteraction.type.rawValue): \"\(newInteraction.prompt)\"",
//            author: currentUser,
//            interaction: interaction
//        )
//        modelContext.insert(initialMessage)
//        
//        try? modelContext.save()
//        
//        // Simulate notification after delay
//        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
//            simulateNotification()
//        }
//    }
    
    private func respondToInteraction(_ interaction: Interaction, response: String) {
        guard let currentUser = currentUser else { return }
        
        let interactionResponse = InteractionResponse(
            value: response,
            user: currentUser,
            interaction: interaction
        )
        
        modelContext.insert(interactionResponse)
        try? modelContext.save()
    }
    
    private func simulateNotification() {
        guard let randomUser = users.filter({ !$0.isCurrentUser }).randomElement(),
              let currentUser = currentUser else { return }
        
        let notificationInteraction = Interaction(
            type: .poll,
            prompt: "Team lunch this Friday?",
            options: ["Italian", "Mexican", "Japanese", "Other"],
            creator: randomUser,
            participants: [currentUser]
        )
        
        modelContext.insert(notificationInteraction)
        try? modelContext.save()
        
        viewModel.notificationInteraction = notificationInteraction
        viewModel.showNotificationModal = true
        
        // Send local notification
        NotificationManager.scheduleNotification(
            title: "New Interaction",
            body: "\(randomUser.name): \(notificationInteraction.prompt)",
            identifier: notificationInteraction.id
        )
    }
}
