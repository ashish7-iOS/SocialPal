//
//  SocialPalApp.swift
//  SocialPal
//
//  Created by Ashish Karna on 24/08/2025.
//

import SwiftUI
import SwiftData
import UserNotifications

@main
struct SocialPalApp: App {
    let modelContainer: ModelContainer
    
    init() {
        do {
            modelContainer = try ModelContainer(for: User.self, Interaction.self, ChatMessage.self, Document.self, Event.self)
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
        
        // Request notification permissions
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            if granted {
                print("Notification permissions granted")
            }
        }
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .modelContainer(modelContainer)
                .onAppear {
                    seedDataIfNeeded()
                }
        }
    }
    
    private func seedDataIfNeeded() {
        let context = modelContainer.mainContext
        
        // Check if data already exists
        let descriptor = FetchDescriptor<User>()
        let existingUsers = try? context.fetch(descriptor)
        
        if existingUsers?.isEmpty == true {
            SeedDataManager.seedData(context: context)
        }
    }
}
