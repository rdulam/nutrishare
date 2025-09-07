import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \MealPlan.startDate, order: .reverse) private var mealPlans: [MealPlan]
    @State private var showingAddPlan = false
    @State private var selectedPlan: MealPlan?
    @State private var searchText = ""
    
    var filteredPlans: [MealPlan] {
        if searchText.isEmpty {
            return mealPlans
        }
        return mealPlans.filter { plan in
            plan.name.localizedCaseInsensitiveContains(searchText) ||
            plan.dateRangeString.localizedCaseInsensitiveContains(searchText)
        }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.spacing) {
                    if !searchText.isEmpty && filteredPlans.isEmpty {
                        emptySearchView
                    } else {
                        addPlanButton
                        
                        ForEach(filteredPlans) { plan in
                            PlanWidget(mealPlan: plan)
                                .onTapGesture {
                                    selectedPlan = plan
                                }
                        }
                    }
                }
                .padding(.horizontal, Theme.spacing)
                .padding(.top, Theme.smallSpacing)
            }
            .background(Theme.background)
            .navigationTitle("Nutrishare")
            .searchable(text: $searchText, prompt: "Search meal plans")
            .sheet(isPresented: $showingAddPlan) {
                AddPlanView()
            }
            .sheet(item: $selectedPlan) { plan in
                PlanDetailView(mealPlan: plan)
            }
        }
    }
    
    private var addPlanButton: some View {
        Button(action: { showingAddPlan = true }) {
            VStack(spacing: Theme.smallSpacing) {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 48))
                    .foregroundColor(Theme.primaryAccent)
                
                Text("Add New Meal Plan")
                    .font(.headline)
                    .foregroundColor(Theme.primaryText)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 140)
            .cardStyle()
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private var emptySearchView: some View {
        VStack(spacing: Theme.spacing) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 48))
                .foregroundColor(Theme.tertiaryText)
            
            Text("No meal plans found")
                .font(.headline)
                .foregroundColor(Theme.secondaryText)
            
            Text("Try adjusting your search")
                .font(.subheadline)
                .foregroundColor(Theme.tertiaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
}