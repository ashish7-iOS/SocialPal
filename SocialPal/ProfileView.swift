//
//  ProfileView.swift
//  SocialPal
//
//  Created by Ashish Karna on 24/08/2025.
//


import SwiftUI
import SwiftData

struct ProfileView: View {
    @Bindable var user: User
    let interactions: [Interaction]
    let modelContext: ModelContext
    
    @State private var showingAddHobby = false
    @State private var newHobby = ""
    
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
            
            // Hobbies
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Hobbies & Interests:")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    
                    Spacer()
                    
                    Button {
                        showingAddHobby = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "plus")
                                .font(.caption)
                            Text("Add")
                                .font(.caption)
                                .fontWeight(.medium)
                        }
                        .foregroundStyle(.blue)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.blue.opacity(0.1))
                        .clipShape(Capsule())
                    }
                }
                
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 2), spacing: 6) {
                    ForEach(user.hobbies, id: \.self) { hobby in
                        HStack(spacing: 4) {
                            Text(hobby)
                                .font(.caption)
                            
                            Button {
                                removeHobby(hobby)
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color(.systemGray5))
                        .foregroundStyle(.primary)
                        .clipShape(Capsule())
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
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
    
    // MARK: - Add Hobby Sheet
    private var addHobbySheet: some View {
        NavigationStack {
            VStack(spacing: 20) {
                TextField("Enter a hobby or interest", text: $newHobby)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit {
                        addHobby()
                    }
                
                Spacer()
            }
            .padding()
            .navigationTitle("Add Hobby")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        showingAddHobby = false
                        newHobby = ""
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        addHobby()
                    }
                    .disabled(newHobby.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .presentationDetents([.height(200)])
    }
    
    // MARK: - Helper Methods
    private func addHobby() {
        let trimmed = newHobby.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty && !user.hobbies.contains(trimmed) else { return }
        
        user.hobbies.append(trimmed)
        try? modelContext.save()
        
        newHobby = ""
        showingAddHobby = false
    }
    
    private func removeHobby(_ hobby: String) {
        user.hobbies.removeAll { $0 == hobby }
        try? modelContext.save()
    }
}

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