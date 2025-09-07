import SwiftUI
import SwiftData

struct PlanWidget: View {
    let mealPlan: MealPlan
    
    private var recipesCount: Int {
        mealPlan.recipes.count
    }
    
    private var logsCount: Int {
        mealPlan.dailyLogs.count
    }
    
    private var progressPercentage: Double {
        guard recipesCount > 0 else { return 0 }
        let expectedMeals = recipesCount * max(mealPlan.duration, 1)
        return min(Double(logsCount) / Double(expectedMeals), 1.0)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(mealPlan.name)
                        .font(.headline)
                        .foregroundColor(Theme.primaryText)
                    
                    Text(mealPlan.dateRangeString)
                        .font(.subheadline)
                        .foregroundColor(Theme.secondaryText)
                    
                    Text("\(recipesCount) recipes • \(logsCount) meals logged")
                        .font(.caption)
                        .foregroundColor(Theme.tertiaryText)
                }
                
                Spacer()
                
                CircularProgressView(progress: progressPercentage)
                    .frame(width: 44, height: 44)
            }
            
            if mealPlan.summaryText != nil {
                HStack(spacing: 4) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundColor(Theme.success)
                    
                    Text("Summary available")
                        .font(.caption)
                        .foregroundColor(Theme.success)
                }
            }
        }
        .padding(Theme.spacing)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }
}

struct CircularProgressView: View {
    let progress: Double
    
    var body: some View {
        ZStack {
            Circle()
                .stroke(Theme.tertiaryBackground, lineWidth: 4)
            
            Circle()
                .trim(from: 0, to: progress)
                .stroke(Theme.primaryAccent, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.3), value: progress)
            
            Text("\(Int(progress * 100))%")
                .font(.caption2)
                .fontWeight(.semibold)
                .foregroundColor(Theme.primaryText)
        }
    }
}