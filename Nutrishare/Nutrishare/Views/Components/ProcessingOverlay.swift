import SwiftUI

struct ProcessingOverlay: View {
    let message: String
    
    @State private var currentTipIndex = 0
    @State private var progress: Double = 0
    @State private var rippleScale: [CGFloat] = [0, 0, 0]
    @State private var breathingScale: CGFloat = 1.0
    @State private var shimmerOffset: CGFloat = -200
    
    private let nutritionTips = [
        "💡 Meal prep saves time and ensures balanced nutrition",
        "🥗 Eating colorful foods provides diverse nutrients", 
        "💧 Proper hydration boosts metabolism and energy",
        "⏰ Regular meal timing helps regulate metabolism",
        "🌱 Plant proteins are excellent for sustained energy"
    ]
    
    private let timer = Timer.publish(every: 4.0, on: .main, in: .common).autoconnect()
    
    init(message: String = "Processing...") {
        self.message = message
    }
    
    var body: some View {
        ZStack {
            // Glass morphism background
            Color.black.opacity(0.2)
                .ignoresSafeArea()
                .background(.ultraThinMaterial)
            
            VStack(spacing: Theme.largeSpacing) {
                // Ripple animation with food emoji
                ZStack {
                    // Ripple effects
                    ForEach(0..<3, id: \.self) { index in
                        Circle()
                            .stroke(
                                LinearGradient(
                                    colors: [Theme.primaryAccent.opacity(0.3), Theme.secondaryAccent.opacity(0.1)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                ),
                                lineWidth: 2
                            )
                            .frame(width: 80 + CGFloat(index * 20), height: 80 + CGFloat(index * 20))
                            .scaleEffect(rippleScale[index])
                            .opacity(1.0 - Double(rippleScale[index]) * 0.7)
                    }
                    
                    // Central breathing food icon
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [Theme.primaryAccent.opacity(0.15), Theme.secondaryAccent.opacity(0.05)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 80, height: 80)
                            .scaleEffect(breathingScale)
                        
                        Text("🍎")
                            .font(.system(size: 32))
                            .scaleEffect(breathingScale)
                    }
                }
                
                // Progress bar with shimmer effect
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.white.opacity(0.1))
                        .frame(height: 6)
                    
                    RoundedRectangle(cornerRadius: 6)
                        .fill(
                            LinearGradient(
                                colors: [Theme.primaryAccent, Theme.secondaryAccent],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(20, progress * 280), height: 6)
                        .overlay(
                            // Shimmer effect
                            Rectangle()
                                .fill(
                                    LinearGradient(
                                        colors: [Color.clear, Color.white.opacity(0.4), Color.clear],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: 30)
                                .offset(x: shimmerOffset)
                                .clipped()
                        )
                }
                .frame(width: 280)
                
                // Educational content
                VStack(spacing: Theme.smallSpacing) {
                    Text("Analyzing Your Nutrition Plan")
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    Text(currentTip)
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.9))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                        .transition(.opacity.combined(with: .slide))
                    
                    Text("This may take up to a minute...")
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.6))
                        .padding(.top, 4)
                }
            }
            .padding(Theme.largeSpacing)
            .background(
                RoundedRectangle(cornerRadius: Theme.cornerRadius)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.cornerRadius)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )
            )
            .padding(.horizontal, 20)
        }
        .onAppear {
            startAnimations()
        }
        .onReceive(timer) { _ in
            withAnimation(.easeInOut(duration: 0.6)) {
                currentTipIndex = (currentTipIndex + 1) % nutritionTips.count
            }
        }
    }
    
    private var currentTip: String {
        nutritionTips[currentTipIndex]
    }
    
    private func startAnimations() {
        // Ripple animation
        withAnimation(.easeOut(duration: 2.0).repeatForever(autoreverses: false)) {
            rippleScale = [1.5, 1.5, 1.5]
        }
        
        // Stagger ripple timing
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            withAnimation(.easeOut(duration: 2.0).repeatForever(autoreverses: false)) {
                rippleScale[1] = 1.5
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            withAnimation(.easeOut(duration: 2.0).repeatForever(autoreverses: false)) {
                rippleScale[2] = 1.5
            }
        }
        
        // Breathing animation
        withAnimation(.easeInOut(duration: 2.5).repeatForever(autoreverses: true)) {
            breathingScale = 1.15
        }
        
        // Progress simulation
        withAnimation(.linear(duration: 48)) {
            progress = 0.95
        }
        
        // Shimmer effect
        withAnimation(.linear(duration: 1.5).repeatForever(autoreverses: false)) {
            shimmerOffset = 320
        }
    }
}