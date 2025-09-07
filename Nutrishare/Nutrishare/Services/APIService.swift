import Foundation
import SwiftData

// MARK: - API Configuration
private enum APIConfig {
    static let baseURL = "https://x2ypsg7ck3.execute-api.us-east-1.amazonaws.com/beta"
    static let timeout: TimeInterval = 150 // 2.5 minutes for Claude Sonnet processing
}

// MARK: - API Endpoints
private enum Endpoint {
    case analyzePlan
    case planSummary
    
    var path: String {
        switch self {
        case .analyzePlan: return "/analyze-plan"
        case .planSummary: return "/plan-summary"
        }
    }
    
    var url: URL {
        URL(string: APIConfig.baseURL + path)!
    }
}

// MARK: - API Models
private struct AnalyzePlanRequest: Codable {
    let plan: String
}

private struct PlanSummaryRequest: Codable {
    let originalPlan: String
    let dailyLogs: [DailyLogData]
}

private struct DailyLogData: Codable {
    let date: String
    let recipeName: String
    let mealTime: String
    let notes: String?
}

private struct RecipeResponse: Codable {
    let name: String
    let ingredients: String
    let instructions: String?
    let mealTime: String
    let id: String
    let createdAt: String
}

private struct SummaryResponse: Codable {
    let result: String
}

// MARK: - API Service
actor APIService {
    static let shared = APIService()
    
    private let session: URLSession
    
    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = APIConfig.timeout
        config.timeoutIntervalForResource = APIConfig.timeout
        self.session = URLSession(configuration: config)
    }
    
    // MARK: - Public Methods
    func extractRecipes(from pdfText: String) async throws -> [Recipe] {
        let request = AnalyzePlanRequest(plan: pdfText)
        let recipes: [RecipeResponse] = try await performRequest(.analyzePlan, body: request)
        return recipes.map { convertToRecipe($0) }
    }
    
    func generateWeeklySummary(originalPlan: String, dailyLogs: [DailyLog]) async throws -> String {
        let logData = dailyLogs.map { convertToDailyLogData($0) }
        let request = PlanSummaryRequest(originalPlan: originalPlan, dailyLogs: logData)
        let response: SummaryResponse = try await performRequest(.planSummary, body: request)
        return response.result
    }
    
    // MARK: - Private Methods
    private func performRequest<Request: Codable, Response: Codable>(
        _ endpoint: Endpoint,
        body: Request
    ) async throws -> Response {
        var urlRequest = URLRequest(url: endpoint.url)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        do {
            urlRequest.httpBody = try JSONEncoder().encode(body)
        } catch {
            throw APIError.encodingFailed
        }
        
        do {
            let (data, response) = try await session.data(for: urlRequest)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                throw APIError.invalidResponse
            }
            
            guard httpResponse.statusCode == 200 else {
                if let errorData = try? JSONDecoder().decode([String: String].self, from: data),
                   let errorMessage = errorData["error"] {
                    throw APIError.serverError(errorMessage)
                }
                throw APIError.httpError(httpResponse.statusCode)
            }
            
            return try JSONDecoder().decode(Response.self, from: data)
        } catch let error as APIError {
            throw error
        } catch {
            throw APIError.networkError(error)
        }
    }
    
    private func convertToRecipe(_ response: RecipeResponse) -> Recipe {
        Recipe(
            name: response.name,
            ingredients: response.ingredients,
            instructions: response.instructions,
            mealTime: parseMealTime(response.mealTime)
        )
    }
    
    private func parseMealTime(_ mealTimeString: String) -> MealTime {
        switch mealTimeString {
        case "Morning Cleanser": return .morningCleanser
        case "Breakfast": return .breakfast
        case "Morning Snack": return .morningSnack
        case "Lunch": return .lunch
        case "Evening Snack": return .eveningSnack
        case "Dinner": return .dinner
        default: return .breakfast
        }
    }
    
    private func convertToDailyLogData(_ dailyLog: DailyLog) -> DailyLogData {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        
        return DailyLogData(
            date: formatter.string(from: dailyLog.date),
            recipeName: dailyLog.recipeName,
            mealTime: dailyLog.mealTime.rawValue,
            notes: dailyLog.notes
        )
    }
}

// MARK: - Error Handling
enum APIError: LocalizedError {
    case encodingFailed
    case invalidResponse
    case httpError(Int)
    case serverError(String)
    case networkError(Error)
    
    var errorDescription: String? {
        switch self {
        case .encodingFailed:
            return "Failed to encode request data"
        case .invalidResponse:
            return "Invalid response from server"
        case .httpError(let code):
            return "HTTP error with code: \(code)"
        case .serverError(let message):
            return "Server error: \(message)"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        }
    }
}