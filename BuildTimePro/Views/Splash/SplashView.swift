import SwiftUI

struct SplashView: View {
    @State private var logoScale: CGFloat = 0.3
    @State private var logoOpacity: Double = 0
    @State private var ringScale: CGFloat = 0.5
    @State private var ringOpacity: Double = 0
    @State private var textOpacity: Double = 0
    @State private var subtitleOpacity: Double = 0
    @State private var particleOpacity: Double = 0
    @State private var pulse: Bool = false

    let particles: [(x: CGFloat, y: CGFloat, size: CGFloat)] = (0..<16).map { _ in
        (.random(in: 40...340), .random(in: 100...700), .random(in: 2...5))
    }

    var body: some View {
        ZStack {
            // Background
            LinearGradient.bgGradient
                .ignoresSafeArea()

            // Particles
            ForEach(0..<particles.count, id: \.self) { i in
                Circle()
                    .fill(i % 2 == 0 ? Color.accentOrange : Color.accentBlue)
                    .frame(width: particles[i].size, height: particles[i].size)
                    .position(x: particles[i].x, y: particles[i].y)
                    .opacity(particleOpacity * Double.random(in: 0.3...0.8))
                    .blur(radius: 1)
            }

            VStack(spacing: 0) {
                Spacer()

                // Logo area
                ZStack {
                    // Outer glow ring
                    Circle()
                        .stroke(
                            LinearGradient(colors: [Color.accentOrange.opacity(0.6), Color.accentBlue.opacity(0.3), Color.clear],
                                          startPoint: .topLeading, endPoint: .bottomTrailing),
                            lineWidth: 1.5
                        )
                        .frame(width: 130, height: 130)
                        .scaleEffect(pulse ? 1.12 : 1.0)
                        .opacity(ringOpacity)

                    // Inner ring
                    Circle()
                        .fill(Color.cardPrimary)
                        .frame(width: 110, height: 110)
                        .shadow(color: Color.accentOrange.opacity(0.3), radius: 20)
                        .scaleEffect(ringScale)
                        .opacity(ringOpacity)

                    // Icon
                    ZStack {
                        Image(systemName: "house.fill")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(Color.accentOrange)
                            .offset(y: 4)
                        Image(systemName: "clock.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(Color.accentBlueSoft)
                            .offset(x: 14, y: -10)
                            .background(Circle().fill(Color.cardPrimary).frame(width: 26, height: 26))
                    }
                    .scaleEffect(logoScale)
                    .opacity(logoOpacity)
                }

                // App name
                VStack(spacing: 8) {
                    Text("Build Time Pro")
                        .font(.display(32))
                        .foregroundColor(.textPrimary)
                        .opacity(textOpacity)

                    Text("Control your repair time")
                        .font(.body(16))
                        .foregroundColor(.textSecondary)
                        .opacity(subtitleOpacity)
                }
                .padding(.top, 28)

                Spacer()

                // Bottom loader
                HStack(spacing: 6) {
                    ForEach(0..<3, id: \.self) { i in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.accentOrange)
                            .frame(width: i == 1 ? 24 : 8, height: 4)
                            .opacity(textOpacity)
                    }
                }
                .padding(.bottom, 60)
            }
        }
        .onAppear { runAnimations() }
    }

    private func runAnimations() {
        withAnimation(.spring(response: 0.6, dampingFraction: 0.6).delay(0.2)) {
            ringScale = 1.0; ringOpacity = 1.0
        }
        withAnimation(.spring(response: 0.5, dampingFraction: 0.65).delay(0.4)) {
            logoScale = 1.0; logoOpacity = 1.0
        }
        withAnimation(.easeOut(duration: 0.5).delay(0.7)) {
            textOpacity = 1.0; particleOpacity = 1.0
        }
        withAnimation(.easeOut(duration: 0.4).delay(0.9)) {
            subtitleOpacity = 1.0
        }
        withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true).delay(1.0)) {
            pulse = true
        }
    }
}
