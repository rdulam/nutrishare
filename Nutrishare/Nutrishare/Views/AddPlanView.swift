import SwiftUI
import SwiftData
import UniformTypeIdentifiers
import PDFKit

struct AddPlanView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    @State private var planName = ""
    @State private var startDate = Date()
    @State private var endDate: Date?
    @State private var hasEndDate = false
    @State private var pdfText = ""
    @State private var showingFilePicker = false
    @State private var showingPasteOption = false
    @State private var isProcessing = false
    @State private var errorMessage: String?
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.largeSpacing) {
                    planNameSection
                    
                    dateSelector
                    
                    pdfImportSection
                    
                    if !pdfText.isEmpty {
                        extractedTextPreview
                    }
                    
                    if let error = errorMessage {
                        errorView(error)
                    }
                }
                .padding(Theme.spacing)
            }
            .background(Theme.background)
            .navigationTitle("Add New Meal Plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        createPlan()
                    }
                    .disabled(pdfText.isEmpty || isProcessing)
                }
            }
            .fileImporter(
                isPresented: $showingFilePicker,
                allowedContentTypes: [.pdf],
                allowsMultipleSelection: false
            ) { result in
                handleFileImport(result)
            }
            .overlay {
                if isProcessing {
                    ProcessingOverlay(message: "Processing diet plan...")
                }
            }
        }
    }
    
    private var planNameSection: some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            Text("Plan Name")
                .font(.headline)
                .foregroundColor(Theme.primaryText)
            
            TextField("Enter plan name (optional)", text: $planName)
                .padding(Theme.spacing)
                .background(Theme.tertiaryBackground)
                .cornerRadius(Theme.smallCornerRadius)
        }
    }
    
    private var dateSelector: some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            Text("Plan Duration")
                .font(.headline)
                .foregroundColor(Theme.primaryText)
            
            VStack(spacing: Theme.smallSpacing) {
                DatePicker(
                    "Start Date",
                    selection: $startDate,
                    displayedComponents: .date
                )
                .datePickerStyle(.compact)
                
                Toggle("Set end date", isOn: $hasEndDate)
                    .toggleStyle(SwitchToggleStyle())
                
                if hasEndDate {
                    DatePicker(
                        "End Date",
                        selection: Binding(
                            get: { endDate ?? Calendar.current.date(byAdding: .day, value: 7, to: startDate) ?? startDate },
                            set: { endDate = $0 }
                        ),
                        in: startDate...,
                        displayedComponents: .date
                    )
                    .datePickerStyle(.compact)
                }
            }
            .subtleCard()
        }
    }
    
    private var pdfImportSection: some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            Text("Import Diet Plan")
                .font(.headline)
                .foregroundColor(Theme.primaryText)
            
            HStack(spacing: Theme.spacing) {
                Button(action: { showingFilePicker = true }) {
                    Label("Select PDF", systemImage: "doc.fill")
                        .frame(maxWidth: .infinity)
                        .padding(Theme.spacing)
                        .background(Theme.primaryAccent)
                        .foregroundColor(.white)
                        .cornerRadius(Theme.smallCornerRadius)
                }
                
                Button(action: pasteFromClipboard) {
                    Label("Paste", systemImage: "doc.on.clipboard.fill")
                        .frame(maxWidth: .infinity)
                        .padding(Theme.spacing)
                        .background(Theme.secondaryAccent.opacity(0.2))
                        .foregroundColor(Theme.primaryAccent)
                        .cornerRadius(Theme.smallCornerRadius)
                }
            }
        }
    }
    
    private var extractedTextPreview: some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            Text("Extracted Content")
                .font(.headline)
                .foregroundColor(Theme.primaryText)
            
            ScrollView {
                Text(pdfText)
                    .font(.caption)
                    .foregroundColor(Theme.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(height: 150)
            .subtleCard()
        }
    }
    
    private func errorView(_ message: String) -> some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(Theme.error)
            
            Text(message)
                .font(.caption)
                .foregroundColor(Theme.error)
            
            Spacer()
        }
        .padding(Theme.smallSpacing)
        .background(Theme.error.opacity(0.1))
        .cornerRadius(Theme.smallCornerRadius)
    }
    
    private func handleFileImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            extractPDFText(from: url)
        case .failure(let error):
            errorMessage = "Failed to import file: \(error.localizedDescription)"
        }
    }
    
    private func extractPDFText(from url: URL) {
        guard url.startAccessingSecurityScopedResource() else {
            errorMessage = "Could not access PDF file"
            return
        }
        
        defer {
            url.stopAccessingSecurityScopedResource()
        }
        
        guard let document = PDFDocument(url: url) else {
            errorMessage = "Could not read PDF file"
            return
        }
        
        var extractedText = ""
        for pageIndex in 0..<document.pageCount {
            if let page = document.page(at: pageIndex),
               let pageContent = page.string {
                extractedText += pageContent + "\n"
            }
        }
        
        pdfText = extractedText.trimmingCharacters(in: .whitespacesAndNewlines)
        errorMessage = nil
    }
    
    private func pasteFromClipboard() {
        if let pastedString = UIPasteboard.general.string {
            pdfText = pastedString
            errorMessage = nil
        } else {
            errorMessage = "No text found in clipboard"
        }
    }
    
    private func createPlan() {
        isProcessing = true
        
        Task {
            await processPlanData()
        }
    }
    
    @MainActor
    private func processPlanData() async {
        let finalEndDate = hasEndDate ? endDate : nil
        let mealPlan = MealPlan(
            name: planName,
            startDate: startDate,
            endDate: finalEndDate,
            originalPlanText: pdfText
        )
        
        do {
            let recipes = try await APIService.shared.extractRecipes(from: pdfText)
            
            for recipe in recipes {
                recipe.mealPlan = mealPlan
                mealPlan.recipes.append(recipe)
            }
            
            modelContext.insert(mealPlan)
            try modelContext.save()
            
            dismiss()
        } catch {
            errorMessage = "Failed to process diet plan: \(error.localizedDescription)"
            isProcessing = false
        }
    }
}