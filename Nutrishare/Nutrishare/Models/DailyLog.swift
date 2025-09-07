import Foundation
import SwiftData

@Model
final class DailyLog {
    var id: UUID = UUID()
    var date: Date
    var recipeName: String
    var mealTimeRaw: String
    var notes: String?
    var createdAt: Date
    
    @Relationship(inverse: \MealPlan.dailyLogs)
    var mealPlan: MealPlan?
    
    var mealTime: MealTime {
        get { MealTime(rawValue: mealTimeRaw) ?? .breakfast }
        set { mealTimeRaw = newValue.rawValue }
    }
    
    init(date: Date = Date(), recipeName: String, mealTime: MealTime = .breakfast, notes: String? = nil) {
        self.date = date
        self.recipeName = recipeName
        self.mealTimeRaw = mealTime.rawValue
        self.notes = notes
        self.createdAt = Date()
    }
}