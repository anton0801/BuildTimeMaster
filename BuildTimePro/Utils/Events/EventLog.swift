import Foundation

struct ProjectedState {
    var pegs: [String: String] = [:]
    var trails: [String: String] = [:]
    var stageURL: String? = nil
    var stageMode: String? = nil
    var unbroken: Bool = true
    var sealed: Bool = false
    var organicVisited: Bool = false
    var consentLit: Bool = false
    var consentMuted: Bool = false
    var consentRecordedAt: Date? = nil
    var clockExpired: Bool = false
    
    var pegsFilled: Bool { !pegs.isEmpty }
    var organicLane: Bool { pegs["af_status"] == "Organic" }
    
    var consentRipe: Bool {
        guard !consentLit && !consentMuted else { return false }
        if let date = consentRecordedAt {
            let elapsed = Date().timeIntervalSince(date) / 86400
            return elapsed >= 3
        }
        return true
    }
    
    static func hydrate(from pocket: StudioPocket) -> ProjectedState {
        ProjectedState(
            pegs: pocket.pegs,
            trails: pocket.trails,
            stageURL: pocket.stageURL,
            stageMode: pocket.stageMode,
            unbroken: pocket.unbroken,
            sealed: false,
            organicVisited: false,
            consentLit: pocket.consentLit,
            consentMuted: pocket.consentMuted,
            consentRecordedAt: pocket.consentRecordedAt,
            clockExpired: false
        )
    }
}

@MainActor
final class EventLog {
    
    private(set) var events: [StudioEvent] = []
    private(set) var projection: ProjectedState = ProjectedState()
    
    func append(_ event: StudioEvent) {
        events.append(event)
        apply(event, into: &projection)
    }
    
    func bootstrap(from pocket: StudioPocket) {
        projection = ProjectedState.hydrate(from: pocket)
    }
        
    private func apply(_ event: StudioEvent, into state: inout ProjectedState) {
        switch event {
        case .pegsArrived(let data):
            state.pegs = data
            
        case .trailsArrived(let data):
            state.trails = data
            
        case .voltageStarted, .voltagePassed:
            break
            
        case .voltageFailed:
            break
            
        case .organicProbeBegun:
            state.organicVisited = true
            
        case .organicProbeFinished:
            break
            
        case .stageDiscovered(let url):
            state.stageURL = url
            state.stageMode = "Active"
            state.unbroken = false
            
        case .stageSealed:
            state.sealed = true
            
        case .consentRequested:
            break
            
        case .consentGranted:
            state.consentLit = true
            state.consentMuted = false
            state.consentRecordedAt = Date()
            
        case .consentDeclined:
            state.consentLit = false
            state.consentMuted = true
            state.consentRecordedAt = Date()
            
        case .clockExpired:
            state.clockExpired = true
        }
    }
}
