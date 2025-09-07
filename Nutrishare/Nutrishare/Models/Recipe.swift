import Foundation
import SwiftData

enum MealTime: String, Codable, CaseIterable {
    case morningCleanser = "Morning Cleanser"
    case breakfast = "Breakfast"
    case morningSnack = "Morning Snack"
    case lunch = "Lunch"
    case eveningSnack = "Evening Snack"
    case dinner = "Dinner"
    
    var sortOrder: Int {
        switch self {
        case .morningCleanser: return 0
        case .breakfast: return 1
        case .morningSnack: return 2
        case .lunch: return 3
        case .eveningSnack: return 4
        case .dinner: return 5
        }
    }
}

@Model
final class Recipe {
    var id: UUID = UUID()
    var name: String
    var ingredients: String
    var instructions: String?
    var mealTimeRaw: String
    var createdAt: Date
    
    @Relationship(inverse: \MealPlan.recipes)
    var mealPlan: MealPlan?
    
    var mealTime: MealTime {
        get { MealTime(rawValue: mealTimeRaw) ?? .breakfast }
        set { mealTimeRaw = newValue.rawValue }
    }
    
    init(name: String, ingredients: String = "", instructions: String? = nil, mealTime: MealTime = .breakfast) {
        self.name = name
        self.ingredients = ingredients
        self.instructions = instructions
        self.mealTimeRaw = mealTime.rawValue
        self.createdAt = Date()
    }
}