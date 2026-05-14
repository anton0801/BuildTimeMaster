import Foundation
import Combine
import AppsFlyerLib

@MainActor
final class StudioChoreography {
    
    let log: EventLog
    
    private let pegsSubject = PassthroughSubject<[String: String], Never>()
    private let pegsReadySubject = PassthroughSubject<Void, Never>()
    private let voltageVerdictSubject = PassthroughSubject<Bool, Never>()
    private let organicCheckSubject = PassthroughSubject<Void, Never>()
    private let organicDoneSubject = PassthroughSubject<Void, Never>()
    private let stageReadySubject = PassthroughSubject<String, Never>()
    private let errorSubject = PassthroughSubject<BuildTimeError, Never>()
    
    private let outcomeSubject = PassthroughSubject<StudioOutcome, Never>()
    var outcomePublisher: AnyPublisher<StudioOutcome, Never> {
        outcomeSubject.eraseToAnyPublisher()
    }
    
    private var sequenceCompleted: Bool = false
    
    private let factories: StudioFactories
    private var vault: StudioVault { factories.vault.produce() }
    private var voltage: VoltageProbe { factories.voltage.produce() }
    private var attribution: AttributionFetch { factories.attribution.produce() }
    private var stage: StageDiscover { factories.stage.produce() }
    private var consent: ConsentBeacon { factories.consent.produce() }
    
    private var cancellables = Set<AnyCancellable>()
    
    init(factories: StudioFactories = .live) {
        self.factories = factories
        self.log = EventLog()
        
        wireChoreography()
    }
    
    private func wireChoreography() {
        pegsSubject
            .sink { [weak self] data in
                Task { @MainActor [weak self] in
                    self?.onPegsArrived(data)
                }
            }
            .store(in: &cancellables)
        
        pegsReadySubject
            .sink { [weak self] _ in
                Task { @MainActor [weak self] in
                    await self?.onPegsReady()
                }
            }
            .store(in: &cancellables)
        
        voltageVerdictSubject
            .sink { [weak self] valid in
                Task { @MainActor [weak self] in
                    await self?.onVoltageVerdict(valid)
                }
            }
            .store(in: &cancellables)
        
        organicCheckSubject
            .sink { [weak self] _ in
                Task { @MainActor [weak self] in
                    await self?.onOrganicCheck()
                }
            }
            .store(in: &cancellables)
        
        organicDoneSubject
            .sink { [weak self] _ in
                Task { @MainActor [weak self] in
                    await self?.onOrganicDone()
                }
            }
            .store(in: &cancellables)
        
        stageReadySubject
            .sink { [weak self] url in
                Task { @MainActor [weak self] in
                    self?.onStageReady(url: url)
                }
            }
            .store(in: &cancellables)
        
        errorSubject
            .sink { [weak self] err in
                Task { @MainActor [weak self] in
                    self?.onError(err)
                }
            }
            .store(in: &cancellables)
    }
    
    func powerUp() {
        let pocket = vault.unpack()
        log.bootstrap(from: pocket)
    }
    
    func feedPegs(_ raw: [String: Any]) {
        let mapped = raw.mapValues { "\($0)" }
        log.append(.pegsArrived(mapped))
        vault.stashPegs(mapped)
        guard !sequenceCompleted else { return }
        pegsSubject.send(mapped)
    }
    
    func feedTrails(_ raw: [String: Any]) {
        let mapped = raw.mapValues { "\($0)" }
        log.append(.trailsArrived(mapped))
        vault.stashTrails(mapped)
    }
    
    @MainActor
    private func onPegsArrived(_ data: [String: String]) {
        guard !sequenceCompleted else { return }
        
        if let tempURL = UserDefaults.standard.string(forKey: StudioLegacy.pushURL),
           !tempURL.isEmpty {
            stageReadySubject.send(tempURL)
            return
        }
        
        pegsReadySubject.send(())
    }
    
    @MainActor
    private func onPegsReady() async {
        guard !sequenceCompleted else { return }
        
        log.append(.voltageStarted)
        
        do {
            let valid = try await voltage.probe()
            log.append(.voltagePassed)
            voltageVerdictSubject.send(valid)
        } catch let err as BuildTimeError {
            log.append(.voltageFailed(err))
            errorSubject.send(err)
        } catch {
            let wrapped = BuildTimeError.wrappedSystem(label: "voltage", original: error)
            errorSubject.send(wrapped)
        }
    }
    
    @MainActor
    private func onVoltageVerdict(_ valid: Bool) async {
        guard !sequenceCompleted else { return }
        
        guard valid else {
            errorSubject.send(.voltageFailed(reason: "verdict=false", causedBy: nil))
            return
        }
        
        organicCheckSubject.send(())
    }
    
    @MainActor
    private func onOrganicCheck() async {
        guard !sequenceCompleted else { return }
        
        let snap = log.projection
        
        let shouldRefetch = snap.organicLane && snap.unbroken && !snap.organicVisited
        
        guard shouldRefetch else {
            organicDoneSubject.send(())
            return
        }
        
        log.append(.organicProbeBegun)
        
        try? await Task.sleep(nanoseconds: 5_000_000_000)
        
        guard !sequenceCompleted else { return }
        guard !log.projection.sealed else {
            return
        }
        
        let deviceID = AppsFlyerLib.shared().getAppsFlyerUID()
        
        do {
            var fetched = try await attribution.fetch(deviceID: deviceID)
            
            for (k, v) in log.projection.trails {
                if fetched[k] == nil {
                    fetched[k] = v
                }
            }
            
            let mapped = fetched.mapValues { "\($0)" }
            log.append(.pegsArrived(mapped))
            vault.stashPegs(mapped)
        } catch {
        }
        
        log.append(.organicProbeFinished)
        organicDoneSubject.send(())
    }
    
    @MainActor
    private func onOrganicDone() async {
        guard !sequenceCompleted else { return }
        
        let seed = log.projection.pegs.mapValues { $0 as Any }
        
        do {
            let url = try await stage.discover(seed: seed)
            stageReadySubject.send(url)
        } catch let err as BuildTimeError {
            errorSubject.send(err)
        } catch {
            let wrapped = BuildTimeError.wrappedSystem(label: "stage discovery", original: error)
            errorSubject.send(wrapped)
        }
    }
    
    @MainActor
    private func onStageReady(url: String) {
        guard !sequenceCompleted else { return }
        
        let needsConsent = log.projection.consentRipe
        
        log.append(.stageDiscovered(url: url))
        log.append(.stageSealed)
        
        vault.stashStage(url: url, mode: "Active")
        vault.markPrimed()
        UserDefaults.standard.removeObject(forKey: StudioLegacy.pushURL)
        
        sequenceCompleted = true
        
        let outcome: StudioOutcome = needsConsent ? .requestConsent : .openStage
        outcomeSubject.send(outcome)
    }
    
    @MainActor
    private func onError(_ err: BuildTimeError) {
        guard !sequenceCompleted else { return }
        
        sequenceCompleted = true
        outcomeSubject.send(.fallbackLobby)
    }
    
    func acceptConsent(callback: @escaping () -> Void) {
        let priorLit = log.projection.consentLit
        let priorMuted = log.projection.consentMuted
        
        log.append(.consentRequested)
        
        let promise = consent.raise()
        promise.then { [weak self] granted in
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                
                if granted {
                    self.log.append(.consentGranted)
                    self.consent.register()
                } else {
                    self.log.append(.consentDeclined)
                }
                
                _ = priorLit
                _ = priorMuted
                
                self.vault.stashConsent(
                    lit: self.log.projection.consentLit,
                    muted: self.log.projection.consentMuted,
                    at: self.log.projection.consentRecordedAt
                )
                
                callback()
                
                self.outcomeSubject.send(.openStage)
            }
        }
    }
    
    func deferConsent() {
        let now = Date()
        let lit = log.projection.consentLit
        let muted = log.projection.consentMuted
        
        vault.stashConsent(lit: lit, muted: muted, at: now)
        outcomeSubject.send(.openStage)
    }
    
    func reportClockExpired() -> Bool {
        guard !sequenceCompleted else {
            return false
        }
        log.append(.clockExpired)
        sequenceCompleted = true
        return true
    }
}
