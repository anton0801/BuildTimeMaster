import Foundation
import Combine

@MainActor
final class BuildTimeMasterViewModel: ObservableObject {

    @Published var navigateToMain = false {
        didSet {
            if navigateToMain {
                deadlineTask?.cancel()
                uiLocked = true
            }
        }
    }
    
    @Published var navigateToWeb = false {
        didSet {
            if navigateToWeb {
                deadlineTask?.cancel()
                uiLocked = true
            }
        }
    }
    
    @Published var showPermissionPrompt = false
    @Published var showOfflineView = false
    
    private let choreography: StudioChoreography
    private var cancellables = Set<AnyCancellable>()
    private var deadlineTask: Task<Void, Never>?
    
    private var uiLocked: Bool = false
    
    init() {
        self.choreography = StudioChoreography(factories: .live)
        wireUp()
    }
    
    deinit {
        deadlineTask?.cancel()
    }
    
    private func wireUp() {
        choreography.outcomePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] outcome in
                self?.handleOutcome(outcome)
            }
            .store(in: &cancellables)
    }
    
    func boot() {
        choreography.powerUp()
        armDeadline()
    }
    
    func ingestAttribution(_ data: [String: Any]) {
        choreography.feedPegs(data)
    }
    
    func ingestDeeplinks(_ data: [String: Any]) {
        choreography.feedTrails(data)
    }
    
    func acceptConsent() {
        choreography.acceptConsent {
            self.showPermissionPrompt = false
        }
    }
    
    func skipConsent() {
        choreography.deferConsent()
        showPermissionPrompt = false
    }
    
    func networkConnectivityChanged(_ connected: Bool) {
        showOfflineView = !connected
    }
    
    private func handleOutcome(_ outcome: StudioOutcome) {
        guard !uiLocked else {
            return
        }
        
        switch outcome {
        case .keepResting:
            break
        case .requestConsent:
            showPermissionPrompt = true
        case .openStage:
            navigateToWeb = true
        case .fallbackLobby:
            navigateToMain = true
        }
    }
    
    private func armDeadline() {
        deadlineTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 30_000_000_000)
            
            guard let self = self else { return }
            
            let shouldFire = self.choreography.reportClockExpired()
            if shouldFire {
                self.handleOutcome(.fallbackLobby)
            }
        }
    }
}
