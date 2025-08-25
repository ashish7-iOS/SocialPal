import SwiftUI
import SwiftData

struct ChatView: View {
    @State var chatSession: ChatSession
    let currentUser: User?
    let modelContext: ModelContext
    
    @Environment(\.dismiss) private var dismiss
    @State private var newMessage = ""
    @State private var scrollProxy: ScrollViewProxy?
    @FocusState private var isMessageFieldFocused: Bool
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Messages
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(chatSession.messages, id: \.id) { message in
                                ChatMessageBubble(
                                    message: message,
                                    isCurrentUser: message.author?.id == currentUser?.id
                                )
                                .id(message.id)
                            }
                        }
                        .padding()
                    }
                    .onAppear {
                        scrollProxy = proxy
                        scrollToBottom()
                    }
                    .onChange(of: chatSession.messages.count) {
                        scrollToBottom()
                    }
                }
                
                Divider()
                
                // Message Input
                messageInputBar
            }
        }
        .navigationTitle(chatSession.interaction.prompt)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Done") {
                    dismiss()
                }
            }
            
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 4) {
                    Image(systemName: "bubble.left.and.bubble.right.fill")
                        .font(.caption)
                        .foregroundStyle(.blue)
                    Text("\(chatSession.messages.count)")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .onAppear {
            isMessageFieldFocused = true
        }
    }
    
    // MARK: - Message Input Bar
    private var messageInputBar: some View {
        HStack(spacing: 12) {
            TextField("Type a message...", text: $newMessage, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .focused($isMessageFieldFocused)
                .lineLimit(1...4)
                .onSubmit {
                    sendMessage()
                }
            
            Button {
                sendMessage()
            } label: {
                Image(systemName: "paperplane.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(.blue)
                    .clipShape(Circle())
            }
            .disabled(newMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .opacity(newMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.6 : 1)
        }
        .padding()
        .background(.regularMaterial)
    }
    
    // MARK: - Helper Methods
    private func sendMessage() {
        let trimmed = newMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let currentUser = currentUser else { return }
        
        let message = ChatMessage(
            body: trimmed,
            author: currentUser,
            interaction: chatSession.interaction
        )
        
        modelContext.insert(message)
        chatSession.messages.append(message)
        
        try? modelContext.save()
        
        newMessage = ""
        
        // Simulate response from another user after delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            simulateResponse()
        }
    }
    
    private func simulateResponse() {
        guard let randomParticipant = chatSession.interaction.participants.filter({
            $0.id != currentUser?.id
        }).randomElement() else { return }
        
        let responses = [
            "Thanks for sharing!",
            "I agree with that.",
            "Good point!",
            "Let me think about this.",
            "That makes sense.",
            "I have a different perspective on this.",
            "Can you elaborate?",
            "Interesting!"
        ]
        
        guard let randomResponse = responses.randomElement() else { return }
        
        let responseMessage = ChatMessage(
            body: randomResponse,
            author: randomParticipant,
            interaction: chatSession.interaction
        )
        
        modelContext.insert(responseMessage)
        chatSession.messages.append(responseMessage)
        
        try? modelContext.save()
    }
    
    private func scrollToBottom() {
        guard let lastMessage = chatSession.messages.last else { return }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            withAnimation(.easeOut(duration: 0.3)) {
                scrollProxy?.scrollTo(lastMessage.id, anchor: .bottom)
            }
        }
    }
}

struct ChatMessageBubble: View {
    let message: ChatMessage
    let isCurrentUser: Bool
    
    var body: some View {
        HStack {
            if isCurrentUser {
                Spacer(minLength: 60)
                messageContent
            } else {
                HStack(alignment: .bottom, spacing: 8) {
                    // Avatar for other users
                    AsyncImage(url: URL(string: message.author?.avatar ?? "")) { image in
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Circle()
                            .fill(Color.gray.opacity(0.3))
                    }
                    .frame(width: 24, height: 24)
                    .clipShape(Circle())
                    
                    messageContent
                }
                
                Spacer(minLength: 60)
            }
        }
    }
    
    @ViewBuilder
    private var messageContent: some View {
        VStack(alignment: isCurrentUser ? .trailing : .leading, spacing: 4) {
            if !isCurrentUser, let author = message.author {
                Text(author.name)
                    .font(.caption2)
                    .fontWeight(.medium)
                    .foregroundStyle(.secondary)
            }
            
            VStack(alignment: .trailing, spacing: 4) {
                Text(message.body)
                    .font(.subheadline)
                    .foregroundStyle(isCurrentUser ? .white : .primary)
                    .multilineTextAlignment(.leading)
                
                Text(message.sentAt.formatted(date: .omitted, time: .shortened))
                    .font(.caption2)
                    .foregroundStyle(isCurrentUser ? .white.opacity(0.7) : .secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                isCurrentUser ?
                .blue :
                Color(.systemGray5),
                in: RoundedRectangle(
                    cornerRadius: 16,
                    style: .continuous
                )
            )
        }
    }
}
