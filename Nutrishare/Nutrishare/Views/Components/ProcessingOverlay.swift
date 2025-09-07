import SwiftUI

struct ProcessingOverlay: View {
    let message: String
    
    init(message: String = "Processing...") {
        self.message = message
    }
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.3)
                .ignoresSafeArea()
            
            VStack(spacing: Theme.spacing) {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle())
                    .scaleEffect(1.5)
                
                Text(message)
                    .font(.headline)
                    .foregroundColor(.white)
            }
            .padding(Theme.largeSpacing)
            .background(Color.black.opacity(0.8))
            .cornerRadius(Theme.cornerRadius)
        }
    }
}