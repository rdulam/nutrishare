import SwiftUI
import SwiftData

struct PlanDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    @Bindable var mealPlan: MealPlan
    @State private var selectedDate = Date()
    @State private var searchText = ""
    @State private var showingSummary = false
    @State private var isGeneratingSummary = false
    @State private var showingShareSheet = false
    @State private var pdfURL: URL?
    @State private var isGeneratingPDF = false
    @State private var summaryErrorMessage: String?
    @State private var visibleDays = 1
    @State private var showingAddCustomRecipe = false
    
    private var todaysLogs: [DailyLog] {
        mealPlan.dailyLogs.filter { Calendar.current.isDate($0.date, inSameDayAs: selectedDate) }
            .sorted { $0.mealTime.sortOrder < $1.mealTime.sortOrder }
    }
    
    private var filteredRecipes: [Recipe] {
        if searchText.isEmpty {
            return mealPlan.recipes.sorted { $0.mealTime.sortOrder < $1.mealTime.sortOrder }
        }
        return mealPlan.recipes
            .filter { $0.name.localizedCaseInsensitiveContains(searchText) }
            .sorted { $0.mealTime.sortOrder < $1.mealTime.sortOrder }
    }
    
    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: Theme.largeSpacing) {
                        dateSelector
                        
                        todaysLogSection
                        
                        Divider()
                            .padding(.horizontal, -Theme.spacing)
                        
                        recipeSelectionSection
                        
                        if showingSummary, let summary = mealPlan.summaryText {
                            summarySection(summary)
                                .id("summary")
                        }
                        
                        actionButtons(proxy: proxy)
                    }
                    .padding(Theme.spacing)
                }
            }
            .background(Theme.background)
            .navigationTitle(mealPlan.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .searchable(text: $searchText, prompt: "Search recipes")
            .sheet(isPresented: $showingShareSheet) {
                if let url = pdfURL {
                    ShareSheet(url: url)
                }
            }
            .sheet(isPresented: $showingAddCustomRecipe) {
                AddCustomRecipeView(mealPlan: mealPlan)
            }
            .overlay {
                if isGeneratingPDF {
                    ProcessingOverlay(message: "Generating PDF...")
                }
            }
            .onAppear {
                initializeVisibleDays()
            }
        }
    }
    
    private func initializeVisibleDays() {
        if let endDate = mealPlan.endDate {
            let days = Calendar.current.dateComponents([.day], from: mealPlan.startDate, to: endDate).day ?? 0
            visibleDays = max(1, days + 1)
        } else {
            // For plans without end date, check if there are logged meals to determine visible days
            if !mealPlan.dailyLogs.isEmpty {
                // Find the latest log date
                let latestLogDate = mealPlan.dailyLogs.map { $0.date }.max() ?? mealPlan.startDate
                let days = Calendar.current.dateComponents([.day], from: mealPlan.startDate, to: latestLogDate).day ?? 0
                visibleDays = max(1, days + 2) // Show one day past the latest log
            } else {
                // For new plans, start with just 1 day
                visibleDays = 1
            }
        }
    }
    
    private var dateSelector: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Theme.smallSpacing) {
                    ForEach(0..<planDaysToShow, id: \.self) { dayOffset in
                        let date = Calendar.current.date(byAdding: .day, value: dayOffset, to: mealPlan.startDate)!
                        DateChip(date: date, isSelected: Calendar.current.isDate(date, inSameDayAs: selectedDate)) {
                            selectedDate = date
                        }
                        .id(dayOffset)
                    }
                    
                    if canExtendPlan {
                        AddDayButton {
                            extendPlanByOneDay()
                            // Scroll to the newly added day
                            withAnimation {
                                proxy.scrollTo(visibleDays - 1, anchor: .trailing)
                            }
                        }
                        .id("addButton")
                    }
                }
            }
        }
    }
    
    private var planDaysToShow: Int {
        return visibleDays
    }
    
    private var canExtendPlan: Bool {
        // Always show the add button for flexibility
        return true
    }
    
    private var todaysLogSection: some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            Text("Today's Meals")
                .font(.headline)
                .foregroundColor(Theme.primaryText)
            
            if todaysLogs.isEmpty {
                Text("No meals logged yet")
                    .font(.subheadline)
                    .foregroundColor(Theme.tertiaryText)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Theme.largeSpacing)
                    .subtleCard()
            } else {
                ForEach(todaysLogs) { log in
                    LoggedMealRow(log: log) {
                        deleteLog(log)
                    }
                }
            }
        }
    }
    
    private var recipeSelectionSection: some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            HStack {
                Text("Available Recipes")
                    .font(.headline)
                    .foregroundColor(Theme.primaryText)
                
                Spacer()
                
                Button(action: { showingAddCustomRecipe = true }) {
                    HStack(spacing: 4) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 16, weight: .medium))
                        Text("Add Recipe")
                            .font(.caption)
                            .fontWeight(.medium)
                    }
                    .foregroundColor(Theme.primaryAccent)
                }
            }
            
            if filteredRecipes.isEmpty {
                Text("No recipes found")
                    .font(.subheadline)
                    .foregroundColor(Theme.tertiaryText)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Theme.largeSpacing)
            } else {
                ForEach(filteredRecipes) { recipe in
                    RecipeRow(recipe: recipe) {
                        logMeal(recipe)
                    }
                }
            }
        }
    }
    
    private func summarySection(_ summary: String) -> some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            Text("Week Summary")
                .font(.headline)
                .foregroundColor(Theme.primaryText)
            
            Text(summary)
                .font(.body)
                .foregroundColor(Theme.secondaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
                .subtleCard()
        }
    }
    
    private func actionButtons(proxy: ScrollViewProxy) -> some View {
        VStack(spacing: Theme.spacing) {
            if !showingSummary {
                Button(action: generateSummary) {
                    if isGeneratingSummary {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle())
                    } else {
                        Label("Generate Summary", systemImage: "chart.bar.doc.horizontal")
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(Theme.spacing)
                .background(Theme.primaryAccent)
                .foregroundColor(.white)
                .cornerRadius(Theme.smallCornerRadius)
                .disabled(isGeneratingSummary)
            }
            
            if let errorMessage = summaryErrorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundColor(.red)
                    .padding(.horizontal, Theme.spacing)
                    .multilineTextAlignment(.center)
            }
            
            if mealPlan.summaryText != nil {
                Button(action: exportAndSharePDF) {
                    if isGeneratingPDF {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    } else {
                        Label("Export & Share PDF", systemImage: "square.and.arrow.up")
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(Theme.spacing)
                .background(Theme.success)
                .foregroundColor(.white)
                .cornerRadius(Theme.smallCornerRadius)
                .disabled(isGeneratingPDF)
            }
        }
    }
    
    private func logMeal(_ recipe: Recipe) {
        let log = DailyLog(
            date: selectedDate,
            recipeName: recipe.name,
            mealTime: recipe.mealTime
        )
        log.mealPlan = mealPlan
        mealPlan.dailyLogs.append(log)
        
        // Ensure the plan has an end date that covers this log
        let daysFromStart = Calendar.current.dateComponents([.day], from: mealPlan.startDate, to: selectedDate).day ?? 0
        if mealPlan.endDate == nil || selectedDate > mealPlan.endDate! {
            mealPlan.endDate = selectedDate
            // Update visible days if needed
            visibleDays = max(visibleDays, daysFromStart + 1)
        }
        
        do {
            try modelContext.save()
            print("Logged meal: \(recipe.name) for date: \(selectedDate)")
        } catch {
            print("Failed to save log: \(error)")
        }
    }
    
    private func deleteLog(_ log: DailyLog) {
        modelContext.delete(log)
        do {
            try modelContext.save()
        } catch {
            print("Failed to delete log: \(error)")
        }
    }
    
    private func extendPlanByOneDay() {
        withAnimation(.easeInOut(duration: 0.3)) {
            visibleDays += 1
            
            // Always update the end date to persist the extended duration
            let newEndDate = Calendar.current.date(byAdding: .day, value: visibleDays - 1, to: mealPlan.startDate)!
            
            // Update the plan's end date
            mealPlan.endDate = newEndDate
            
            do {
                try modelContext.save()
                print("Extended plan to \(visibleDays) days, ending on \(newEndDate)")
            } catch {
                print("Failed to extend plan: \(error)")
                // Revert the visible days if save failed
                visibleDays -= 1
            }
        }
    }
    
    private func generateSummary() {
        isGeneratingSummary = true
        showingSummary = false
        summaryErrorMessage = nil
        
        Task {
            do {
                let summary = try await APIService.shared.generateWeeklySummary(
                    originalPlan: mealPlan.originalPlanText,
                    dailyLogs: mealPlan.dailyLogs
                )
                
                await MainActor.run {
                    mealPlan.summaryText = summary
                    try? modelContext.save()
                    isGeneratingSummary = false
                    showingSummary = true
                }
            } catch {
                await MainActor.run {
                    summaryErrorMessage = "Failed to generate summary: \(error.localizedDescription)"
                    isGeneratingSummary = false
                }
            }
        }
    }
    
    private func exportAndSharePDF() {
        isGeneratingPDF = true
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            let pdfGenerator = PDFGenerator()
            if let url = pdfGenerator.generatePDF(for: mealPlan) {
                pdfURL = url
                isGeneratingPDF = false
                showingShareSheet = true
            } else {
                isGeneratingPDF = false
            }
        }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let url: URL
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct DateChip: View {
    let date: Date
    let isSelected: Bool
    let action: () -> Void
    
    private var dayFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return formatter
    }
    
    private var dateFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        return formatter
    }
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text(dayFormatter.string(from: date))
                    .font(.caption)
                    .foregroundColor(isSelected ? .white : Theme.secondaryText)
                
                Text(dateFormatter.string(from: date))
                    .font(.headline)
                    .foregroundColor(isSelected ? .white : Theme.primaryText)
            }
            .frame(width: 60, height: 60)
            .background(isSelected ? Theme.primaryAccent : Theme.tertiaryBackground)
            .cornerRadius(Theme.smallCornerRadius)
        }
    }
}

struct AddDayButton: View {
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: "plus")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(Theme.primaryAccent)
                
                Text("Add")
                    .font(.caption)
                    .foregroundColor(Theme.primaryAccent)
            }
            .frame(width: 60, height: 60)
            .background(Theme.primaryAccent.opacity(0.1))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.smallCornerRadius)
                    .stroke(Theme.primaryAccent.opacity(0.3), style: StrokeStyle(lineWidth: 1, dash: [4, 2]))
            )
            .cornerRadius(Theme.smallCornerRadius)
        }
    }
}

struct LoggedMealRow: View {
    let log: DailyLog
    let onDelete: () -> Void
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(log.recipeName)
                    .font(.subheadline)
                    .foregroundColor(Theme.primaryText)
                
                Text(log.mealTime.rawValue)
                    .font(.caption)
                    .foregroundColor(Theme.secondaryText)
            }
            
            Spacer()
            
            Button(action: onDelete) {
                Image(systemName: "trash")
                    .font(.caption)
                    .foregroundColor(Theme.error)
            }
        }
        .padding(Theme.smallSpacing)
        .background(Theme.tertiaryBackground)
        .cornerRadius(Theme.smallCornerRadius)
    }
}

struct RecipeRow: View {
    let recipe: Recipe
    let onAdd: () -> Void
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(recipe.name)
                    .font(.subheadline)
                    .foregroundColor(Theme.primaryText)
                
                Text(recipe.mealTime.rawValue)
                    .font(.caption)
                    .foregroundColor(Theme.secondaryText)
                
                if !recipe.ingredients.isEmpty {
                    Text(recipe.ingredients)
                        .font(.caption2)
                        .foregroundColor(Theme.tertiaryText)
                        .lineLimit(1)
                }
            }
            
            Spacer()
            
            Button(action: onAdd) {
                Image(systemName: "plus.circle.fill")
                    .font(.title3)
                    .foregroundColor(Theme.primaryAccent)
            }
        }
        .padding(Theme.smallSpacing)
        .background(Theme.tertiaryBackground)
        .cornerRadius(Theme.smallCornerRadius)
    }
}