import SwiftUI

struct Theme {
    static let primaryAccent = Color(red: 0.29, green: 0.56, blue: 0.89)
    static let secondaryAccent = Color(red: 0.95, green: 0.77, blue: 0.06)
    
    static let background = Color(UIColor.systemBackground)
    static let secondaryBackground = Color(UIColor.secondarySystemBackground)
    static let tertiaryBackground = Color(UIColor.tertiarySystemBackground)
    
    static let primaryText = Color(UIColor.label)
    static let secondaryText = Color(UIColor.secondaryLabel)
    static let tertiaryText = Color(UIColor.tertiaryLabel)
    
    static let success = Color(red: 0.31, green: 0.68, blue: 0.36)
    static let warning = Color(red: 1.0, green: 0.76, blue: 0.03)
    static let error = Color(red: 0.91, green: 0.26, blue: 0.21)
    
    static let cornerRadius: CGFloat = 16
    static let smallCornerRadius: CGFloat = 8
    
    static let spacing: CGFloat = 16
    static let smallSpacing: CGFloat = 8
    static let largeSpacing: CGFloat = 24
    
    static let cardShadow = Color.black.opacity(0.05)
}

extension View {
    func cardStyle() -> some View {
        self
            .background(Theme.secondaryBackground)
            .cornerRadius(Theme.cornerRadius)
            .shadow(color: Theme.cardShadow, radius: 8, x: 0, y: 2)
    }
    
    func subtleCard() -> some View {
        self
            .padding(Theme.spacing)
            .background(Theme.tertiaryBackground)
            .cornerRadius(Theme.smallCornerRadius)
    }
}