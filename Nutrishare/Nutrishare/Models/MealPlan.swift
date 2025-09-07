import Foundation
import SwiftData

@Model
final class MealPlan {
    var id: UUID = UUID()
    var name: String
    var startDate: Date
    var endDate: Date?
    var originalPlanText: String
    var createdAt: Date
    
    @Relationship(deleteRule: .cascade)
    var recipes: [Recipe] = []
    
    @Relationship(deleteRule: .cascade)
    var dailyLogs: [DailyLog] = []
    
    var summaryText: String?
    
    init(name: String = "", startDate: Date = Date(), endDate: Date? = nil, originalPlanText: String = "") {
        self.name = name.isEmpty ? "Meal Plan \(DateFormatter.planName.string(from: startDate))" : name
        self.startDate = startDate
        self.endDate = endDate
        self.originalPlanText = originalPlanText
        self.createdAt = Date()
    }
    
    var dateRangeString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        
        if let endDate = endDate {
            return "\(formatter.string(from: startDate)) - \(formatter.string(from: endDate))"
        } else {
            return "Started \(formatter.string(from: startDate))"
        }
    }
    
    var duration: Int {
        guard let endDate = endDate else {
            return Calendar.current.dateComponents([.day], from: startDate, to: Date()).day ?? 0
        }
        return Calendar.current.dateComponents([.day], from: startDate, to: endDate).day ?? 0
    }
}

extension DateFormatter {
    static let planName: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM yyyy"
        return formatter
    }()
}