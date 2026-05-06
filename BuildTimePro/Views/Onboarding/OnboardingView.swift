import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var appState: AppState
    @State private var currentPage = 0
    @State private var dragOffset: CGFloat = 0

    let pages: [OnboardingPage] = [
        OnboardingPage(
            icon: "calendar.badge.clock",
            title: "Plan Repair Timeline",
            subtitle: "Break your renovation into stages, set durations, and build a complete project roadmap.",
            accentColor: .accentOrange,
            bgIcon: "house.and.flag.fill"
        ),
        OnboardingPage(
            icon: "exclamationmark.triangle.fill",
            title: "Track Delays",
            subtitle: "Log delays as they happen, identify root causes, and see how they impact your schedule.",
            accentColor: .statusDelay,
            bgIcon: "clock.badge.exclamationmark"
        ),
        OnboardingPage(
            icon: "checkmark.seal.fill",
            title: "Finish On Time",
            subtitle: "Auto-adjust timelines when delays occur and stay on track to complete your project.",
            accentColor: .statusDone,
            bgIcon: "house.circle.fill"
        )
    ]

    var body: some View {
        ZStack {
            LinearGradient.bgGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                // Skip
                HStack {
                    Spacer()
                    Button("Skip") {
                        withAnimation { appState.hasCompletedOnboarding = true }
                    }
                    .font(.body(15))
                    .foregroundColor(.textInactive)
                    .padding(.horizontal, 24)
                    .padding(.top, 16)
                }

                // Page content
                TabView(selection: $currentPage) {
                    ForEach(0..<pages.count, id: \.self) { i in
                        OnboardingPageView(page: pages[i])
                            .tag(i)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.spring(response: 0.5, dampingFraction: 0.8), value: currentPage)

                // Dots
                HStack(spacing: 8) {
                    ForEach(0..<pages.count, id: \.self) { i in
                        Capsule()
                            .fill(i == currentPage ? Color.accentOrange : Color.divider)
                            .frame(width: i == currentPage ? 24 : 8, height: 8)
                            .animation(.spring(response: 0.4, dampingFraction: 0.7), value: currentPage)
                    }
                }
                .padding(.bottom, 32)

                // Action buttons
                VStack(spacing: 12) {
                    if currentPage < pages.count - 1 {
                        PrimaryButton("Next", icon: "arrow.right") {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                currentPage += 1
                            }
                        }
                    } else {
                        PrimaryButton("Get Started", icon: "arrow.right") {
                            withAnimation { appState.hasCompletedOnboarding = true }
                        }
                    }

                    if currentPage > 0 {
                        Button("Back") {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                currentPage -= 1
                            }
                        }
                        .font(.body(15))
                        .foregroundColor(.textSecondary)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 48)
            }
        }
    }
}

struct OnboardingPage {
    let icon: String
    let title: String
    let subtitle: String
    let accentColor: Color
    let bgIcon: String
}

struct OnboardingPageView: View {
    let page: OnboardingPage
    @State private var appeared = false
    @State private var tapped = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            // Illustration
            ZStack {
                // Background glow
                Circle()
                    .fill(page.accentColor.opacity(0.1))
                    .frame(width: 220, height: 220)
                    .scaleEffect(tapped ? 1.15 : 1.0)

                // Decorative ring
                Circle()
                    .stroke(page.accentColor.opacity(0.2), lineWidth: 1)
                    .frame(width: 190, height: 190)

                // BG icon (faint)
                Image(systemName: page.bgIcon)
                    .font(.system(size: 90))
                    .foregroundColor(page.accentColor.opacity(0.07))

                // Main card
                BTPCard {
                    VStack(spacing: 16) {
                        Image(systemName: page.icon)
                            .font(.system(size: 52, weight: .bold))
                            .foregroundStyle(LinearGradient(colors: [page.accentColor, page.accentColor.opacity(0.6)], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .scaleEffect(tapped ? 0.85 : 1.0)
                            .animation(.spring(response: 0.3, dampingFraction: 0.5), value: tapped)
                    }
                    .frame(width: 120, height: 120)
                }
            }
            .onTapGesture {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { tapped = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { tapped = false }
                }
            }
            .scaleEffect(appeared ? 1 : 0.7)
            .opacity(appeared ? 1 : 0)

            Spacer().frame(height: 48)

            // Text
            VStack(spacing: 16) {
                Text(page.title)
                    .font(.display(28))
                    .foregroundColor(.textPrimary)
                    .multilineTextAlignment(.center)

                Text(page.subtitle)
                    .font(.body(16))
                    .foregroundColor(.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 16)
            }
            .padding(.horizontal, 8)
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 20)

            Spacer()
        }
        .padding(.horizontal, 24)
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.1)) { appeared = true }
        }
        .onDisappear { appeared = false }
    }
}
