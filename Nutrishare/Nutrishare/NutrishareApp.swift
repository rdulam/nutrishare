//
//  NutrishareApp.swift
//  Nutrishare
//
//  Created by Rishab Dulam on 9/6/25.
//

import SwiftUI
import SwiftData

@main
struct NutrishareApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            MealPlan.self,
            Recipe.self,
            DailyLog.self
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            HomeView()
        }
        .modelContainer(sharedModelContainer)
    }
}
