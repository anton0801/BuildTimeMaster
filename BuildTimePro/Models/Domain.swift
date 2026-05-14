import Foundation

enum StudioEvent {
    case pegsArrived([String: String])
    case trailsArrived([String: String])
    case voltageStarted
    case voltagePassed
    case voltageFailed(BuildTimeError)
    case organicProbeBegun
    case organicProbeFinished
    case stageDiscovered(url: String)
    case stageSealed
    case consentRequested
    case consentGranted
    case consentDeclined
    case clockExpired
}

struct StudioFile {
    static let pocket = "btm_pocket.plist"
    static let pegs = "btm_pegs.plist"
    static let trails = "btm_trails.plist"
    static let stage = "btm_stage.plist"
    static let consent = "btm_consent.plist"
    static let lifecycle = "btm_lifecycle.plist"
}

struct StudioLegacy {
    static let pushURL = "temp_url"
    static let fcm = "fcm_token"
    static let push = "push_token"
    static let stageURLDefaults = "btm_stage_url"
    static let primedDefaults = "btm_primed"
}
