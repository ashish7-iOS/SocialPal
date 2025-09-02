//
//  APIConfiguration.swift
//  SocialPal
//
//  Created by Ashish Karna on 01/09/2025.
//

//
//  Network Layer Architecture for Mock API Integration
//

//
//  NetworkService.swift
//  SocialPal
//
//  Network Layer Architecture for Mock API Integration
//

import Foundation
import Combine

// MARK: - API Configuration
struct APIConfiguration {
    static let baseURL = "https://fcfaebc4-86d3-498e-b764-e9d0a3c90167.mock.pstmn.io"
    static let timeoutInterval: TimeInterval = 30.0
}

// MARK: - API Error Types
enum APIError: Error, LocalizedError {
    case invalidURL
    case noData
    case decodingError(Error)
    case networkError(Error)
    case serverError(Int, String)
    case validationError(String)
    case notFound
    case alreadyResponded
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL"
        case .noData:
            return "No data received"
        case .decodingError(let error):
            return "Failed to decode response: \(error.localizedDescription)"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .serverError(let code, let message):
            return "Server error (\(code)): \(message)"
        case .validationError(let message):
            return "Validation error: \(message)"
        case .notFound:
            return "Resource not found"
        case .alreadyResponded:
            return "You have already responded to this interaction"
        }
    }
}

// MARK: - API Response Wrapper
struct APIResponse<T: Codable>: Codable {
    let status: String
    let data: T?
    let error: APIErrorResponse?
    let meta: APIMetadata?
}

struct APIErrorResponse: Codable {
    let code: String
    let message: String
}

struct APIMetadata: Codable {
    let total: Int?
    let page: Int?
    let limit: Int?
    let filter: String?
}

// MARK: - Network Manager Protocol
protocol NetworkManagerProtocol {
    func request<T: Codable>(
        endpoint: String,
        method: HTTPMethod,
        body: Data?,
        responseType: T.Type
    ) async throws -> T
}

// MARK: - HTTP Method Enum
enum HTTPMethod: String {
    case GET = "GET"
    case POST = "POST"
    case PUT = "PUT"
    case DELETE = "DELETE"
}

// MARK: - Network Manager Implementation
@Observable
class NetworkManager: NetworkManagerProtocol {
    private let session: URLSession
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder
    
    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = APIConfiguration.timeoutInterval
        config.timeoutIntervalForResource = APIConfiguration.timeoutInterval
        
        self.session = URLSession(configuration: config)
        self.decoder = JSONDecoder()
        self.encoder = JSONEncoder()
        
        // Configure date formatting for API timestamps
        let dateFormatter = DateFormatter()
        dateFormatter.calendar = Calendar(identifier: .iso8601)
        dateFormatter.locale = Locale(identifier: "en_US_POSIX")
        dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss'Z'"
        dateFormatter.timeZone = TimeZone(identifier: "UTC")
        decoder.dateDecodingStrategy = .formatted(dateFormatter)
        encoder.dateEncodingStrategy = .formatted(dateFormatter)
    }
    
    func request<T: Codable>(
        endpoint: String,
        method: HTTPMethod = .GET,
        body: Data? = nil,
        responseType: T.Type
    ) async throws -> T {
        
        // Build URL
        guard let url = URL(string: APIConfiguration.baseURL + endpoint) else {
            throw APIError.invalidURL
        }
        
        // Create request
        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Add body for POST/PUT requests
        if let body = body {
            request.httpBody = body
        }
        
        // Perform request
        do {
            let (data, response) = try await session.data(for: request)
            
            // Check HTTP status
            guard let httpResponse = response as? HTTPURLResponse else {
                throw APIError.networkError(URLError(.badServerResponse))
            }
            
            // JSON print
            do {
                let jsonObject = try JSONSerialization.jsonObject(with: data, options: [])
                
                if let dict = jsonObject as? [String: Any] {
                    print("Dictionary:", dict)
                } else if let array = jsonObject as? [[String: Any]] {
                    print("Array:", array)
                }
            } catch {
                print("Failed to convert Data to JSON:", error)
            }
            
            // Handle HTTP errors
            if httpResponse.statusCode >= 400 {
                if let errorData = try? decoder.decode(APIResponse<String>.self, from: data),
                   let error = errorData.error {
                    throw APIError.serverError(httpResponse.statusCode, error.message)
                } else {
                    throw APIError.serverError(httpResponse.statusCode, "Unknown server error")
                }
            }

            // Decode response
            do {
                // Handle direct data response (for APIResponse wrapper)
//                if T.self == APIResponse<AnyDecodable>.self {
//                    return try decoder.decode(T.self, from: data)
//                }
                
                // Handle wrapped response
                let apiResponse = try decoder.decode(APIResponse<T>.self, from: data)
                guard let responseData = apiResponse.data else {
                    throw APIError.noData
                }
                
                return responseData
                
            } catch {
                throw APIError.decodingError(error)
            }
            
        } catch {
            if error is APIError {
                throw error
            } else {
                throw APIError.networkError(error)
            }
        }
    }
}

// MARK: - Helper for Any Decodable
//struct AnyDecodable: Codable {
//    let value: Any
//    
//    init<T>(_ value: T?) {
//        self.value = value ?? ()
//    }
//}

// MARK: - API Service Protocol
protocol APIServiceProtocol {
    var networkManager: NetworkManagerProtocol { get }
}

// MARK: - Base API Service
@Observable
class APIService: APIServiceProtocol {
    let networkManager: NetworkManagerProtocol
    
    init(networkManager: NetworkManagerProtocol = NetworkManager()) {
        self.networkManager = networkManager
    }
    
    // MARK: - Helper Methods
    
    /// Encode request body to JSON
    func encodeBody<T: Codable>(_ body: T) throws -> Data {
        let encoder = JSONEncoder()
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss'Z'"
        dateFormatter.timeZone = TimeZone(identifier: "UTC")
        encoder.dateEncodingStrategy = .formatted(dateFormatter)
        
        return try encoder.encode(body)
    }
    
    /// Handle API response with proper error mapping
    func handleResponse<T: Codable>(_ result: Result<T, Error>) throws -> T {
        switch result {
        case .success(let data):
            return data
        case .failure(let error):
            if let apiError = error as? APIError {
                throw apiError
            } else {
                throw APIError.networkError(error)
            }
        }
    }
}

// MARK: - Specific API Services

/// User-related API operations
@Observable
class UserAPIService: APIService {
    
    func getAllUsers() async throws -> [UserResponse] {
        return try await networkManager.request(
            endpoint: "/users",
            method: .GET,
            body: nil,
            responseType: [UserResponse].self
        )
    }
    
    func getCurrentUser() async throws -> UserResponse {
        return try await networkManager.request(
            endpoint: "/users/current",
            method: .GET,
            body: nil,
            responseType: UserResponse.self
        )
    }
    
    func updateUserHobbies(_ hobbies: [String]) async throws -> UpdateHobbiesResponse {
        let requestBody = UpdateHobbiesRequest(hobbies: hobbies)
        let bodyData = try encodeBody(requestBody)
        
        return try await networkManager.request(
            endpoint: "/users/current/hobbies",
            method: .PUT,
            body: bodyData,
            responseType: UpdateHobbiesResponse.self
        )
    }
}

/// Interaction-related API operations
@Observable
class InteractionAPIService: APIService {
    
    func getAllInteractions() async throws -> [InteractionResponseDTO] {
        return try await networkManager.request(
            endpoint: "/interactions",
            method: .GET,
            body: nil,
            responseType: [InteractionResponseDTO].self
        )
    }
    
    func getSentInteractions() async throws -> [InteractionResponseDTO] {
        return try await networkManager.request(
            endpoint: "/interactions/sent",
            method: .GET,
            body: nil,
            responseType: [InteractionResponseDTO].self
        )
    }
    
    func getReceivedInteractions() async throws -> [InteractionResponseDTO] {
        return try await networkManager.request(
            endpoint: "/interactions/received",
            method: .GET,
            body: nil,
            responseType: [InteractionResponseDTO].self
        )
    }
    
    func createInteraction(_ request: CreateInteractionRequest) async throws -> InteractionResponseDTO {
        let bodyData = try encodeBody(request)
        
        return try await networkManager.request(
            endpoint: "/interactions",
            method: .POST,
            body: bodyData,
            responseType: InteractionResponseDTO.self
        )
    }
    
    func submitResponse(interactionId: String, value: String) async throws -> InteractionResponseData {
        let requestBody = SubmitResponseRequest(value: value)
        let bodyData = try encodeBody(requestBody)
        
        return try await networkManager.request(
            endpoint: "/interactions/\(interactionId)/responses",
            method: .POST,
            body: bodyData,
            responseType: InteractionResponseData.self
        )
    }
}

/// Chat-related API operations
@Observable
class ChatAPIService: APIService {
    
    func getMessages(interactionId: String) async throws -> [ChatMessageResponse] {
        return try await networkManager.request(
            endpoint: "/interactions/\(interactionId)/messages",
            method: .GET,
            body: nil,
            responseType: [ChatMessageResponse].self
        )
    }
    
    func sendMessage(interactionId: String, body: String) async throws -> ChatMessageResponse {
        let requestBody = SendMessageRequest(body: body)
        let bodyData = try encodeBody(requestBody)
        
        return try await networkManager.request(
            endpoint: "/interactions/\(interactionId)/messages",
            method: .POST,
            body: bodyData,
            responseType: ChatMessageResponse.self
        )
    }
}

/// Search-related API operations
@Observable
class SearchAPIService: APIService {
    
    func globalSearch(query: String, limit: Int = 5) async throws -> SearchResponse {
        let endpoint = "/search?q=\(query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")&limit=\(limit)"
        
        return try await networkManager.request(
            endpoint: endpoint,
            method: .GET,
            body: nil,
            responseType: SearchResponse.self
        )
    }
}

/// Static content API operations
@Observable
class StaticContentAPIService: APIService {
    
    func getDocuments() async throws -> [DocumentResponse] {
        return try await networkManager.request(
            endpoint: "/documents",
            method: .GET,
            body: nil,
            responseType: [DocumentResponse].self
        )
    }
    
    func getEvents() async throws -> [EventResponse] {
        return try await networkManager.request(
            endpoint: "/events",
            method: .GET,
            body: nil,
            responseType: [EventResponse].self
        )
    }
}

// MARK: - Combined API Manager
@Observable
class APIManager {
    let userAPI: UserAPIService
    let interactionAPI: InteractionAPIService
    let chatAPI: ChatAPIService
    let searchAPI: SearchAPIService
    let staticContentAPI: StaticContentAPIService
    
    private let networkManager: NetworkManagerProtocol
    
    init(networkManager: NetworkManagerProtocol = NetworkManager()) {
        self.networkManager = networkManager
        self.userAPI = UserAPIService(networkManager: networkManager)
        self.interactionAPI = InteractionAPIService(networkManager: networkManager)
        self.chatAPI = ChatAPIService(networkManager: networkManager)
        self.searchAPI = SearchAPIService(networkManager: networkManager)
        self.staticContentAPI = StaticContentAPIService(networkManager: networkManager)
    }
    
    /// Test API connectivity
    func testConnection() async throws -> Bool {
        do {
            _ = try await userAPI.getCurrentUser()
            return true
        } catch {
            throw error
        }
    }
}
