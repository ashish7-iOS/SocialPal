//
//  Keys.swift
//  SocialPal
//
//  Created by Ashish Karna on 24/08/2025.
//


import SwiftUI
import Foundation

// MARK: - Color Extensions
extension Color {
    init(_ colorName: String) {
        switch colorName.lowercased() {
        case "blue": self = .blue
        case "purple": self = .purple
        case "green": self = .green
        case "orange": self = .orange
        case "red": self = .red
        case "pink": self = .pink
        case "yellow": self = .yellow
        case "cyan": self = .cyan
        case "mint": self = .mint
        case "teal": self = .teal
        case "indigo": self = .indigo
        default: self = .blue
        }
    }
}

// MARK: - Date Extensions
extension Date {
    func timeAgoString() -> String {
        let now = Date()
        let interval = now.timeIntervalSince(self)
        
        if interval < 60 {
            return "Just now"
        } else if interval < 3600 {
            let minutes = Int(interval / 60)
            return "\(minutes)m ago"
        } else if interval < 86400 {
            let hours = Int(interval / 3600)
            return "\(hours)h ago"
        } else if interval < 604800 {
            let days = Int(interval / 86400)
            return "\(days)d ago"
        } else {
            let formatter = DateFormatter()
            formatter.dateFormat = "MMM d"
            return formatter.string(from: self)
        }
    }
    
    func isToday() -> Bool {
        Calendar.current.isDateInToday(self)
    }
    
    func isYesterday() -> Bool {
        Calendar.current.isDateInYesterday(self)
    }
    
    func dayString() -> String {
        if isToday() {
            return "Today"
        } else if isYesterday() {
            return "Yesterday"
        } else {
            let formatter = DateFormatter()
            formatter.dateFormat = "EEEE"
            return formatter.string(from: self)
        }
    }
}

// MARK: - String Extensions
extension String {
    var initials: String {
        let words = self.split(separator: " ")
        let initials = words.compactMap { $0.first }.map { String($0).uppercased() }
        return String(initials.prefix(2).joined())
    }
    
    func truncated(to length: Int, trailing: String = "...") -> String {
        if self.count <= length {
            return self
        } else {
            return String(self.prefix(length)) + trailing
        }
    }
}

// MARK: - View Extensions
extension View {
    func placeholder<Content: View>(
        when shouldShow: Bool,
        alignment: Alignment = .leading,
        @ViewBuilder placeholder: () -> Content) -> some View {
        
        ZStack(alignment: alignment) {
            placeholder().opacity(shouldShow ? 1 : 0)
            self
        }
    }
    
    func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
    
    @ViewBuilder
    func `if`<Content: View>(_ condition: Bool, transform: (Self) -> Content) -> some View {
        if condition {
            transform(self)
        } else {
            self
        }
    }
}

// MARK: - Array Extensions
extension Array {
    subscript(safe index: Index) -> Element? {
        return indices.contains(index) ? self[index] : nil
    }
}

extension Array where Element: Hashable {
    func uniqued() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}

// MARK: - Binding Extensions
extension Binding {
    func onChange(_ handler: @escaping (Value) -> Void) -> Binding<Value> {
        Binding(
            get: { self.wrappedValue },
            set: { newValue in
                self.wrappedValue = newValue
                handler(newValue)
            }
        )
    }
}

// MARK: - Optional Extensions
extension Optional where Wrapped == String {
    var isNilOrEmpty: Bool {
        return self?.isEmpty ?? true
    }
}

// MARK: - Collection Extensions
extension Collection {
    var isNotEmpty: Bool {
        return !isEmpty
    }
}

// MARK: - UserDefaults Extensions
extension UserDefaults {
    private enum Keys {
        static let hasSeenOnboarding = "hasSeenOnboarding"
        static let lastNotificationDate = "lastNotificationDate"
        static let appLaunchCount = "appLaunchCount"
    }
    
    var hasSeenOnboarding: Bool {
        get { bool(forKey: Keys.hasSeenOnboarding) }
        set { set(newValue, forKey: Keys.hasSeenOnboarding) }
    }
    
    var lastNotificationDate: Date? {
        get { object(forKey: Keys.lastNotificationDate) as? Date }
        set { set(newValue, forKey: Keys.lastNotificationDate) }
    }
    
    var appLaunchCount: Int {
        get { integer(forKey: Keys.appLaunchCount) }
        set { set(newValue, forKey: Keys.appLaunchCount) }
    }
}