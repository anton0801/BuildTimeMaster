import Foundation

struct Factory<T> {
    private let make: () -> T
    
    init(_ make: @escaping () -> T) {
        self.make = make
    }
    
    func produce() -> T {
        make()
    }
    
    func singleton() -> Factory<T> {
        var cached: T?
        return Factory<T> {
            if let value = cached {
                return value
            }
            let value = self.make()
            cached = value
            return value
        }
    }
}

struct StudioFactories {
    
    let vault: Factory<StudioVault>
    let voltage: Factory<VoltageProbe>
    let attribution: Factory<AttributionFetch>
    let stage: Factory<StageDiscover>
    let consent: Factory<ConsentBeacon>
    
    /// Live конфигурация (singletons)
    static let live: StudioFactories = {
        let vaultFactory = Factory<StudioVault> { PlistFileVault() }.singleton()
        let voltageFactory = Factory<VoltageProbe> { SupabaseVoltageProbe() }.singleton()
        let attributionFactory = Factory<AttributionFetch> { AppsFlyerAttributionFetch() }.singleton()
        let stageFactory = Factory<StageDiscover> { HTTPStageDiscover() }.singleton()
        let consentFactory = Factory<ConsentBeacon> { NotificationConsentBeacon() }.singleton()
        
        return StudioFactories(
            vault: vaultFactory,
            voltage: voltageFactory,
            attribution: attributionFactory,
            stage: stageFactory,
            consent: consentFactory
        )
    }()
}
