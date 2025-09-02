//
//  ProfileView.swift
//  SocialPal
//
//  Created by Ashish Karna on 24/08/2025.
//


//
//  ProfileViewIntegration.swift
//  SocialPal
//
//  ProfileView API Integration Only
//

import SwiftUI
import SwiftData

// MARK: - Updated ProfileView with API Integration
struct ProfileView: View {
    @Bindable var user: User
    let interactions: [Interaction]
    let modelContext: ModelContext
    
    @State private var showingAddHobby = false
    @State private var newHobby = ""
    @State private var isUpdatingHobbies = false
    @State private var errorMessage: String?
    
    // Repository injection
    @State private var repository: SocialPalRepository
    
    init(user: User, interactions: [Interaction], modelContext: ModelContext, repository: SocialPalRepository? = nil) {
        self.user = user
        self.interactions = interactions
        self.modelContext = modelContext
        self._repository = State(initialValue: repository ?? SocialPalRepository(modelContext: modelContext))
    }
    
    private var userStats: UserStats {
        let created = interactions.filter { $0.creator?.id == user.id }.count
        let participated = interactions.filter {
            $0.participants.contains { $0.id == user.id } && $0.creator?.id != user.id
        }.count
        let responses = interactions.reduce(0) { sum, interaction in
            sum + interaction.responses.filter { $0.user?.id == user.id }.count
        }
        let chats = interactions.filter {
            !$0.chatMessages.filter { $0.author?.id == user.id }.isEmpty
        }.count
        
        return UserStats(created: created, participated: participated, responses: responses, chats: chats)
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Profile Header
                profileHeader
                
                // Activity Stats
                activityStats
                
                // Error Message Banner
                if let errorMessage = errorMessage {
                    errorBanner(errorMessage)
                }
            }
            .padding(.horizontal)
            .padding(.top, 16)
        }
        .background(Color(.systemGroupedBackground))
        .sheet(isPresented: $showingAddHobby) {
            addHobbySheet
        }
    }
    
    // MARK: - Profile Header
    private var profileHeader: some View {
        VStack(spacing: 16) {
            HStack(spacing: 16) {
                // Avatar
                AsyncImage(url: URL(string: user.avatar)) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Circle()
                        .fill(Color.gray.opacity(0.3))
                        .overlay(
                            Image(systemName: "person.fill")
                                .foregroundStyle(.white)
                                .font(.title)
                        )
                }
                .frame(width: 80, height: 80)
                .clipShape(Circle())
                
                // User Info
                VStack(alignment: .leading, spacing: 4) {
                    Text(user.name)
                        .font(.title2)
                        .fontWeight(.semibold)
                    
                    Text(user.role)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    
                    HStack(spacing: 4) {
                        Image(systemName: "location.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(user.location)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                
                Spacer()
            }
            
            // Team & Skills
            teamAndSkillsSection
            
            // Hobbies with API Integration
            hobbiesSection
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    // MARK: - Team & Skills Section
    private var teamAndSkillsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Team:")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(user.team)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Skills:")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 2), spacing: 6) {
                    ForEach(user.skills, id: \.self) { skill in
                        Text(skill)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.blue.opacity(0.1))
                            .foregroundStyle(.blue)
                            .clipShape(Capsule())
                    }
                }
            }
        }
    }
    
    // MARK: - Hobbies Section with API Integration
    private var hobbiesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Hobbies & Interests:")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                
                Spacer()
                
                // Add Hobby Button with Loading State
                Button {
                    showingAddHobby = true
                } label: {
                    HStack(spacing: 4) {
                        if isUpdatingHobbies {
                            ProgressView()
                                .scaleEffect(0.8)
                                .frame(width: 12, height: 12)
                        } else {
                            Image(systemName: "plus")
                                .font(.caption)
                        }
                        Text("Add")
                            .font(.caption)
                            .fontWeight(.medium)
                    }
                    .foregroundStyle(isUpdatingHobbies ? .secondary : Color.blue)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background((isUpdatingHobbies ? Color.gray : Color.blue).opacity(0.1))
                    .clipShape(Capsule())
                }
                .disabled(isUpdatingHobbies)
            }
            
            // Hobbies Grid with Remove Functionality
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 2), spacing: 6) {
                ForEach(user.hobbies, id: \.self) { hobby in
                    HStack(spacing: 4) {
                        Text(hobby)
                            .font(.caption)
                        
                        Button {
                            Task {
                                await removeHobby(hobby)
                            }
                        } label: {
                            Image(systemName: "xmark")
                                .font(.caption2)
                                .foregroundStyle(isUpdatingHobbies ? .quaternary : .secondary)
                        }
                        .buttonStyle(.plain)
                        .disabled(isUpdatingHobbies)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color(.systemGray5))
                    .foregroundStyle(isUpdatingHobbies ? .secondary : .primary)
                    .clipShape(Capsule())
                    .opacity(isUpdatingHobbies ? 0.6 : 1.0)
                }
            }
        }
    }
    
    // MARK: - Activity Stats
    private var activityStats: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Your Activity")
                .font(.headline)
                .fontWeight(.semibold)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 2), spacing: 12) {
                StatCard(title: "Created", value: userStats.created, color: .blue, icon: "plus.circle.fill")
                StatCard(title: "Participated", value: userStats.participated, color: .purple, icon: "person.2.fill")
                StatCard(title: "Responses", value: userStats.responses, color: .green, icon: "checkmark.circle.fill")
                StatCard(title: "Chats", value: userStats.chats, color: .orange, icon: "bubble.left.and.bubble.right.fill")
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    // MARK: - Error Banner
    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
                .font(.system(size: 16))
            
            VStack(alignment: .leading, spacing: 2) {
                Text("Update Failed")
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
            .foregroundStyle(.blue)
        }
        .padding()
        .background(.orange.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .transition(.opacity.combined(with: .scale))
    }
    
    // MARK: - Add Hobby Sheet
    private var addHobbySheet: some View {
        NavigationStack {
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("New Hobby")
                        .font(.headline)
                        .fontWeight(.semibold)
                    
                    TextField("Enter a hobby or interest", text: $newHobby)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit {
                            Task {
                                await addHobby()
                            }
                        }
                        .disabled(isUpdatingHobbies)
                    
                    Text("Add activities, interests, or skills that help teammates connect with you.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.top, 4)
                }
                
                Spacer()
                
                // Loading indicator in sheet
                if isUpdatingHobbies {
                    HStack(spacing: 12) {
                        ProgressView()
                            .scaleEffect(0.9)
                        Text("Updating hobbies...")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                }
            }
            .padding()
            .navigationTitle("Add Hobby")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismissAddHobbySheet()
                    }
                    .disabled(isUpdatingHobbies)
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        Task {
                            await addHobby()
                        }
                    }
                    .disabled(newHobby.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isUpdatingHobbies)
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.height(280)])
        .interactiveDismissDisabled(isUpdatingHobbies)
    }
    
    // MARK: - API Integration Methods
    
    @MainActor
    private func addHobby() async {
        let trimmedHobby = newHobby.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedHobby.isEmpty && !user.hobbies.contains(trimmedHobby) else { return }
        
        isUpdatingHobbies = true
        errorMessage = nil
        
        let updatedHobbies = user.hobbies + [trimmedHobby]
        
        do {
            let result = try await repository.updateCurrentUserHobbies(updatedHobbies)
            user.hobbies = result
            
            // Success - dismiss sheet
            dismissAddHobbySheet()
        } catch {
            errorMessage = repository.handleError(error)
            isUpdatingHobbies = false
        }
    }
    
    @MainActor
    private func removeHobby(_ hobby: String) async {
        isUpdatingHobbies = true
        errorMessage = nil
        
        let updatedHobbies = user.hobbies.filter { $0 != hobby }
        
        do {
            let result = try await repository.updateCurrentUserHobbies(updatedHobbies)
            user.hobbies = result
        } catch {
            errorMessage = repository.handleError(error)
        }
        
        isUpdatingHobbies = false
    }
    
    // MARK: - Helper Methods
    
    private func dismissAddHobbySheet() {
        showingAddHobby = false
        newHobby = ""
        errorMessage = nil
        isUpdatingHobbies = false
    }
}

// Keep existing StatCard and UserStats unchanged
struct StatCard: View {
    let title: String
    let value: Int
    let color: Color
    let icon: String
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(color)
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text("\(value)")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundStyle(color)
                
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding()
        .background(color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

struct UserStats {
    let created: Int
    let participated: Int
    let responses: Int
    let chats: Int
}
