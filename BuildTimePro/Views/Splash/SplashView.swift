import SwiftUI
import Combine
import Network

struct SplashView: View {
    // MARK: - Entrance animation state
    @State private var logoScale: CGFloat = 0.3
    @State private var logoOpacity: Double = 0
    @State private var ringScale: CGFloat = 0.5
    @State private var ringOpacity: Double = 0
    @State private var textOpacity: Double = 0
    @State private var subtitleOpacity: Double = 0
    @State private var iconsOpacity: Double = 0
    
    @StateObject private var viewModel = BuildTimeMasterViewModel()
    
    // MARK: - Continuous animation state
    @State private var pulse: Bool = false
    @State private var clockHandAngle: Double = 0
    @State private var conicAngle: Double = 0
    @State private var cancellables = Set<AnyCancellable>()
    @State private var floatDriver: Bool = false
    @State private var dotPhase: Int = 0
    
    // MARK: - Lifecycle guard
    @State private var isActive: Bool = false
    @State private var networkMonitor = NWPathMonitor()
    
    // MARK: - Construction icons (stable seed, не пересоздаются на каждом рендере)
    private let icons: [FloatingIcon] = FloatingIcon.makeSet()
    
    var body: some View {
        NavigationView {
            ZStack {
                // Background
                LinearGradient.bgGradient
                    .ignoresSafeArea()
                
                // Floating construction icons
                ForEach(icons) { icon in
                    Image(systemName: icon.systemName)
                        .font(.system(size: icon.size, weight: .medium))
                        .foregroundColor(icon.color.opacity(icon.baseOpacity))
                        .rotationEffect(.degrees(icon.baseRotation + (floatDriver ? icon.rotationDelta : 0)))
                        .offset(
                            x: floatDriver ? icon.driftX : -icon.driftX,
                            y: floatDriver ? icon.driftY : -icon.driftY
                        )
                        .position(x: icon.x, y: icon.y)
                        .opacity(iconsOpacity)
                        .blur(radius: 0.3)
                }
                
                NavigationLink(
                    destination: BuildTimeMasterWebView().navigationBarHidden(true),
                    isActive: $viewModel.navigateToWeb
                ) { EmptyView() }
                
                NavigationLink(
                    destination: RootView().navigationBarBackButtonHidden(true),
                    isActive: $viewModel.navigateToMain
                ) { EmptyView() }
                
                VStack(spacing: 0) {
                    Spacer()
                    
                    // Logo area
                    ZStack {
                        // Conic rotating outer ring
                        Circle()
                            .strokeBorder(
                                AngularGradient(
                                    colors: [
                                        Color.accentOrange.opacity(0.7),
                                        Color.accentBlue.opacity(0.4),
                                        Color.clear,
                                        Color.accentOrange.opacity(0.5),
                                        Color.accentOrange.opacity(0.7)
                                    ],
                                    center: .center
                                ),
                                lineWidth: 1.5
                            )
                            .frame(width: 130, height: 130)
                            .rotationEffect(.degrees(conicAngle))
                            .scaleEffect(pulse ? 1.12 : 1.0)
                            .opacity(ringOpacity)
                        
                        // Soft pulse halo
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [Color.accentOrange.opacity(0.25), Color.clear],
                                    center: .center,
                                    startRadius: 20,
                                    endRadius: 80
                                )
                            )
                            .frame(width: 160, height: 160)
                            .scaleEffect(pulse ? 1.15 : 0.95)
                            .opacity(ringOpacity * 0.9)
                        
                        // Inner card circle
                        Circle()
                            .fill(Color.cardPrimary)
                            .frame(width: 110, height: 110)
                            .shadow(color: Color.accentOrange.opacity(0.35), radius: 22)
                            .scaleEffect(ringScale)
                            .opacity(ringOpacity)
                        
                        // Icon stack
                        ZStack {
                            Image(systemName: "house.fill")
                                .font(.system(size: 28, weight: .bold))
                                .foregroundColor(Color.accentOrange)
                                .offset(y: 4)
                            
                            ZStack {
                                Circle()
                                    .fill(Color.cardPrimary)
                                    .frame(width: 28, height: 28)
                                Image(systemName: "clock.fill")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(Color.accentBlueSoft)
                                    .rotationEffect(.degrees(clockHandAngle))
                            }
                            .offset(x: 14, y: -10)
                        }
                        .scaleEffect(logoScale)
                        .opacity(logoOpacity)
                    }
                    
                    // App name
                    VStack(spacing: 8) {
                        Text("Build Time Master")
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
                    
                    // Infinite dots loader
                    LoadingDots(activeIndex: dotPhase)
                        .opacity(textOpacity)
                        .padding(.bottom, 60)
                }
            }
            .task { startAnimations() }
            .fullScreenCover(isPresented: $viewModel.showPermissionPrompt) {
                BuildTimeMasterConsentView(viewModel: viewModel)
            }
            .fullScreenCover(isPresented: $viewModel.showOfflineView) {
                OfflineView()
            }
            .onAppear {
                setupStreams()
                setupNetworkMonitoring()
                viewModel.boot()
            }
            .onDisappear { stopAnimations() }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
    
    // MARK: - Animations
    
    private func startAnimations() {
        isActive = true
        
        // Entrance
        withAnimation(.spring(response: 0.6, dampingFraction: 0.6).delay(0.2)) {
            ringScale = 1.0
            ringOpacity = 1.0
        }
        withAnimation(.spring(response: 0.5, dampingFraction: 0.65).delay(0.4)) {
            logoScale = 1.0
            logoOpacity = 1.0
        }
        withAnimation(.easeOut(duration: 0.6).delay(0.7)) {
            textOpacity = 1.0
            iconsOpacity = 1.0
        }
        withAnimation(.easeOut(duration: 0.4).delay(0.9)) {
            subtitleOpacity = 1.0
        }
        
        // Infinite loops (запускаем с задержкой, чтобы не конфликтовали со spring'ом)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            guard isActive else { return }
            
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                pulse = true
            }
            withAnimation(.linear(duration: 8).repeatForever(autoreverses: false)) {
                conicAngle = 360
            }
            withAnimation(.linear(duration: 6).repeatForever(autoreverses: false)) {
                clockHandAngle = 360
            }
            withAnimation(.easeInOut(duration: 5).repeatForever(autoreverses: true)) {
                floatDriver = true
            }
            
            // Цикл точек: переключаем фазу по таймеру
            cycleDots()
        }
    }
    
    private func cycleDots() {
        guard isActive else { return }
        withAnimation(.easeInOut(duration: 0.35)) {
            dotPhase = (dotPhase + 1) % 3
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            cycleDots()
        }
    }
    
    private func setupStreams() {
        NotificationCenter.default.publisher(for: Notification.Name("ConversionDataReceived"))
            .compactMap { $0.userInfo?["conversionData"] as? [String: Any] }
            .sink { data in
                viewModel.ingestAttribution(data)
            }
            .store(in: &cancellables)
        
        NotificationCenter.default.publisher(for: Notification.Name("deeplink_values"))
            .compactMap { $0.userInfo?["deeplinksData"] as? [String: Any] }
            .sink { data in
                viewModel.ingestDeeplinks(data)
            }
            .store(in: &cancellables)
    }
    
    
    private func stopAnimations() {
        isActive = false
        
        // Сброс всех состояний на старт — при следующем появлении view анимации проиграются заново
        // Используем transaction без анимации, чтобы сброс был мгновенным
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            logoScale = 0.3
            logoOpacity = 0
            ringScale = 0.5
            ringOpacity = 0
            textOpacity = 0
            subtitleOpacity = 0
            iconsOpacity = 0
            pulse = false
            clockHandAngle = 0
            conicAngle = 0
            floatDriver = false
            dotPhase = 0
        }
    }
    
    private func setupNetworkMonitoring() {
        networkMonitor.pathUpdateHandler = { path in
            Task { @MainActor in
                viewModel.networkConnectivityChanged(path.status == .satisfied)
            }
        }
        networkMonitor.start(queue: .global(qos: .background))
    }
}

// MARK: - Loading Dots

private struct LoadingDots: View {
    let activeIndex: Int

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<3, id: \.self) { i in
                Capsule()
                    .fill(Color.accentOrange)
                    .frame(
                        width: i == activeIndex ? 22 : 8,
                        height: 6
                    )
                    .opacity(i == activeIndex ? 1.0 : 0.45)
            }
        }
    }
}

// MARK: - Floating Icon Model

private struct FloatingIcon: Identifiable {
    let id = UUID()
    let systemName: String
    let x: CGFloat
    let y: CGFloat
    let size: CGFloat
    let color: Color
    let baseOpacity: Double
    let baseRotation: Double
    let rotationDelta: Double
    let driftX: CGFloat
    let driftY: CGFloat

    static func makeSet() -> [FloatingIcon] {
        let symbols = [
            "hammer.fill",
            "wrench.adjustable.fill",
            "screwdriver.fill",
            "ruler.fill",
            "gearshape.fill",
            "paintbrush.fill",
            "wrench.and.screwdriver.fill",
            "level.fill",
            "hammer.fill",
            "gear",
            "ruler",
            "paintbrush.pointed.fill"
        ]

        // Зоны — сверху и снизу, чтобы не наезжало на логотип/текст по центру
        let positions: [(CGFloat, CGFloat)] = [
            (50, 110), (320, 90),  (180, 160), (90, 220),  (300, 200),
            (40, 660), (340, 640), (170, 720), (260, 760), (80, 580),
            (200, 540), (320, 540)
        ]

        return zip(symbols, positions).enumerated().map { idx, pair in
            let (sym, pos) = pair
            return FloatingIcon(
                systemName: sym,
                x: pos.0,
                y: pos.1,
                size: CGFloat.random(in: 14...22),
                color: idx % 3 == 0 ? Color.accentOrange : (idx % 3 == 1 ? Color.accentBlue : Color.accentBlueSoft),
                baseOpacity: Double.random(in: 0.12...0.22),
                baseRotation: Double.random(in: -25...25),
                rotationDelta: Double.random(in: -15...15),
                driftX: CGFloat.random(in: -8...8),
                driftY: CGFloat.random(in: -12...12)
            )
        }
    }
}

#Preview {
    OfflineView()
}
