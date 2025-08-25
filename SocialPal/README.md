//
//  2.swift
//  SocialPal
//
//  Created by Ashish Karna on 24/08/2025.
//


# SocialPal - SwiftUI Social Interaction App

A native iOS application built with SwiftUI that enables team members to create polls, ask questions, start votes, and make decisions collaboratively. The app features intelligent recipient targeting, real-time chat functionality, and a powerful command palette for global search.

## 📱 Features

### Core Functionality
- **Four Interaction Types**: Polls, Questions, Votes, and Decisions
- **Intelligent Targeting**: Smart recipient suggestions based on hobbies, team proximity, and interaction history
- **Real-time Chat**: Interactive messaging for each interaction
- **Command Palette**: Global search across users, interactions, documents, and events
- **User Profiles**: Detailed profiles with skills, hobbies, and common interests
- **Push Notifications**: Local notifications for new interactions

### Technical Highlights
- **SwiftData**: Complete data persistence layer
- **iOS 17+**: Modern SwiftUI patterns and APIs
- **MVVM Architecture**: Clean separation of concerns
- **Responsive Design**: Adaptive layouts for all device sizes
- **Native iOS Experience**: Follows Apple's Human Interface Guidelines

## 🏗️ Project Structure

```
SocialPal/
├── App.swift                      # Main app entry point
├── Models.swift                   # SwiftData models and view models
├── ContentView.swift              # Main app coordinator
├── Views/
│   ├── HomeView.swift            # Home tab with quick actions
│   ├── DirectoryView.swift       # User directory and search
│   ├── InteractionsView.swift    # Sent/received interactions
│   ├── ProfileView.swift         # Current user profile
│   ├── CommandPaletteView.swift  # Global search interface
│   ├── InteractionCreationView.swift # Create new interactions
│   ├── InteractionDetailView.swift   # View interaction details
│   ├── ChatView.swift            # Real-time chat interface
│   ├── UserProfileView.swift     # User profile modal
│   └── NotificationView.swift    # In-app notifications
├── Managers/
│   ├── SeedDataManager.swift     # Sample data generation
│   └── NotificationManager.swift # Push notification handling
└── Extensions.swift              # Utility extensions
```

## 🚀 Getting Started

### Prerequisites
- Xcode 15.0 or later
- iOS 17.0 or later deployment target
- Swift 5.9+

### Installation

1. **Create a new iOS project in Xcode:**
   - Choose "iOS" → "App"
   - Product Name: "SocialPal"
   - Interface: SwiftUI
   - Language: Swift
   - Minimum Deployment Target: iOS 17.0

2. **Add the source files:**
   - Replace the default `ContentView.swift` and `App.swift`
   - Add all the provided Swift files to your project
   - Ensure proper file organization in Xcode groups

3. **Configure capabilities:**
   - Enable "Push Notifications" in your app's capabilities
   - Add notification permission usage description in Info.plist

4. **Build and run:**
   ```bash
   # Open the project in Xcode
   open SocialPal.xcodeproj
   
   # Build and run on simulator or device
   ⌘ + R
   ```

## 📊 Data Models

### Core Entities
- **User**: Profile information, hobbies, skills, team affiliation
- **Interaction**: Polls, questions, votes, decisions with participants
- **InteractionResponse**: User responses to interactions
- **ChatMessage**: Real-time messaging within interactions

### Relationships
- Users can create multiple interactions
- Interactions have many participants and responses
- Chat messages belong to both users and interactions
- Automatic cascade deletion for data integrity

## 🎯 Key Features Implementation

### Command Palette Search
The global search functionality supports:
- **User Search**: Name, role, hobbies, team
- **Interaction Search**: Prompt content, type, creator
- **Command Search**: Quick actions and shortcuts
- **Smart Suggestions**: Context-aware results

### Intelligent Targeting
Recipient suggestions based on:
- **Hobby Overlap**: Shared interests (50% weight)
- **Past Interactions**: Collaboration history (30% weight)
- **Team Proximity**: Same team/department (20% weight)

### Real-time Chat
- Message bubbles with sender identification
- Auto-scroll to latest messages
- Simulated responses for demo purposes
- SwiftData persistence

## 🎨 Design Patterns

### MVVM Architecture
- **Models**: SwiftData entities (`User`, `Interaction`, etc.)
- **ViewModels**: Observable classes (`AppViewModel`, `CommandPaletteViewModel`)
- **Views**: SwiftUI views with clear separation of concerns

### State Management
- `@Observable` macro for reactive state
- SwiftData `@Query` for database queries
- `@State` and `@Binding` for local UI state
- Environment objects for shared state

### Navigation
- NavigationStack for iOS 16+ navigation
- Sheet presentations for modals
- Programmatic navigation control
- Deep linking support ready

## 🔧 Customization

### Adding New Interaction Types
1. Extend `InteractionType` enum
2. Update UI components to handle new type
3. Add appropriate icons and colors
4. Update creation flow logic

### Extending Search Functionality
1. Add new `SearchResultType` cases
2. Implement search logic in `CommandPaletteViewModel`
3. Update result selection handling
4. Add appropriate UI components

### Styling Customization
- Modify color schemes in `Color` extensions
- Update component styling in individual views
- Customize fonts and spacing
- Add dark mode support

## 🧪 Sample Data

The app includes comprehensive seed data:
- **9 diverse users** with realistic profiles
- **6 different interactions** across all types
- **Chat messages and responses** for demonstration
- **Various timestamps** to show interaction history

## 🔐 Privacy & Security

- All data stored locally using SwiftData
- No network requests or external APIs
- User data encryption at rest
- Notification permissions properly requested

## 🚀 Production Considerations

### Performance Optimizations
- Lazy loading for large lists
- Image caching for user avatars
- Efficient SwiftData queries
- Memory management best practices

### Scalability
- Modular architecture supports growth
- Database schema designed for expansion
- Clean separation of business logic
- Testable component structure

### Accessibility
- VoiceOver support throughout
- Dynamic type compatibility
- High contrast support
- Keyboard navigation

## 📝 Future Enhancements

- **Real Network Layer**: Replace simulated data with API calls
- **File Attachments**: Support for images and documents in chat
- **Push Notifications**: Remote notifications via APNs
- **Offline Support**: Robust offline functionality
- **Advanced Search**: Full-text search with filters
- **Group Management**: Team and project organization
- **Analytics**: Interaction metrics and insights

## 🤝 Contributing

This is a reference implementation demonstrating modern iOS development practices. The codebase is designed to be:
- **Maintainable**: Clear structure and documentation
- **Extensible**: Easy to add new features
- **Testable**: Modular design supports unit testing
- **Production-ready**: Follows iOS development best practices

## 📄 License

This project is provided as a reference implementation for educational and development purposes.

---

**Built using SwiftUI and SwiftData**

