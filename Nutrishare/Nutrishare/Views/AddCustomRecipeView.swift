import SwiftUI
import SwiftData

struct AddCustomRecipeView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    @Bindable var mealPlan: MealPlan
    
    @State private var recipeName = ""
    @State private var selectedMealTime: MealTime = .breakfast
    @State private var recipeDetails = ""
    @State private var isSaving = false
    
    private var isFormValid: Bool {
        !recipeName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.largeSpacing) {
                    recipeNameSection
                    mealTimeSection
                    detailsSection
                }
                .padding(Theme.spacing)
            }
            .background(Theme.background)
            .navigationTitle("Add Custom Recipe")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        saveRecipe()
                    }
                    .disabled(!isFormValid || isSaving)
                }
            }
            .overlay {
                if isSaving {
                    ProcessingOverlay(message: "Adding recipe...")
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
    
    private var recipeNameSection: some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            Text("Recipe Name")
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(Theme.primaryText)
            
            TextField("Enter recipe name", text: $recipeName)
                .font(.body)
                .padding(Theme.spacing)
                .background(Theme.secondaryBackground)
                .cornerRadius(Theme.cornerRadius)
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.cornerRadius)
                        .stroke(Theme.tertiaryText.opacity(0.2), lineWidth: 1)
                )
        }
    }
    
    private var mealTimeSection: some View {
        VStack(alignment: .leading, spacing: Theme.spacing) {
            Text("Meal Time")
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(Theme.primaryText)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: Theme.smallSpacing) {
                ForEach(MealTime.allCases, id: \.self) { mealTime in
                    MealTimeOption(
                        mealTime: mealTime,
                        isSelected: selectedMealTime == mealTime
                    ) {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedMealTime = mealTime
                        }
                    }
                }
            }
        }
    }
    
    private var detailsSection: some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            Text("Details (Optional)")
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(Theme.primaryText)
            
            TextField("Add ingredients, instructions, or notes...", text: $recipeDetails, axis: .vertical)
                .font(.body)
                .padding(Theme.spacing)
                .background(Theme.secondaryBackground)
                .cornerRadius(Theme.cornerRadius)
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.cornerRadius)
                        .stroke(Theme.tertiaryText.opacity(0.2), lineWidth: 1)
                )
                .lineLimit(4...8)
        }
    }
    
    private func saveRecipe() {
        guard isFormValid else { return }
        
        isSaving = true
        
        let recipe = Recipe(
            name: recipeName.trimmingCharacters(in: .whitespacesAndNewlines),
            ingredients: recipeDetails.trimmingCharacters(in: .whitespacesAndNewlines),
            instructions: nil,
            mealTime: selectedMealTime
        )
        
        recipe.mealPlan = mealPlan
        mealPlan.recipes.append(recipe)
        
        do {
            try modelContext.save()
            dismiss()
        } catch {
            print("Failed to save custom recipe: \(error)")
            isSaving = false
        }
    }
}

struct MealTimeOption: View {
    let mealTime: MealTime
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(isSelected ? Theme.primaryAccent : Theme.tertiaryText)
                
                Text(mealTime.rawValue)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(isSelected ? Theme.primaryAccent : Theme.primaryText)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 80)
            .background(isSelected ? Theme.primaryAccent.opacity(0.1) : Theme.secondaryBackground)
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cornerRadius)
                    .stroke(
                        isSelected ? Theme.primaryAccent : Theme.tertiaryText.opacity(0.2),
                        lineWidth: isSelected ? 2 : 1
                    )
            )
            .cornerRadius(Theme.cornerRadius)
        }
        .buttonStyle(PlainButtonStyle())
    }
}