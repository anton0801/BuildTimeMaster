import UIKit
import FirebaseCore
import FirebaseMessaging
import AppTrackingTransparency
import UserNotifications
import AppsFlyerLib

final class AppDelegate: UIResponder, UIApplicationDelegate {
    
    private var strategy: LaunchStrategy!
    private let pegsBraider = PegsBraider()
    private let pushReader = PushReader()
    
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        
        pegsBraider.pegsRelay = { [weak self] data in
            self?.broadcastPegs(data)
        }
        pegsBraider.trailsRelay = { [weak self] data in
            self?.broadcastTrails(data)
        }
        
        strategy = pickStrategy()
        strategy.deploy(host: self)
        
        if let remote = launchOptions?[.remoteNotification] as? [AnyHashable: Any] {
            pushReader.read(remote)
        }

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(onActivation),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
        
        return true
    }
    
    private func pickStrategy() -> LaunchStrategy {
        return ProductionLaunchStrategy()
    }
    
    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        Messaging.messaging().apnsToken = deviceToken
    }
    
    @objc private func onActivation() {
        strategy.kickoffTracking()
    }
    
    private func broadcastPegs(_ data: [AnyHashable: Any]) {
        NotificationCenter.default.post(
            name: .init("ConversionDataReceived"),
            object: nil,
            userInfo: ["conversionData": data]
        )
    }
    
    private func broadcastTrails(_ data: [AnyHashable: Any]) {
        NotificationCenter.default.post(
            name: .init("deeplink_values"),
            object: nil,
            userInfo: ["deeplinksData": data]
        )
    }
}

extension AppDelegate: MessagingDelegate {
    func messaging(
        _ messaging: Messaging,
        didReceiveRegistrationToken fcmToken: String?
    ) {
        messaging.token { token, err in
            guard err == nil, let t = token else { return }
            UserDefaults.standard.set(t, forKey: StudioLegacy.fcm)
            UserDefaults.standard.set(t, forKey: StudioLegacy.push)
            UserDefaults(suiteName: StudioConstants.suiteStudio)?.set(t, forKey: "shared_fcm")
        }
    }
}

extension AppDelegate: UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        pushReader.read(notification.request.content.userInfo)
        completionHandler([.banner, .sound, .badge])
    }
    
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        pushReader.read(response.notification.request.content.userInfo)
        completionHandler()
    }
    
    func application(
        _ application: UIApplication,
        didReceiveRemoteNotification userInfo: [AnyHashable: Any],
        fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void
    ) {
        pushReader.read(userInfo)
        completionHandler(.newData)
    }
}

extension AppDelegate: AppsFlyerLibDelegate, DeepLinkDelegate {
    func onConversionDataSuccess(_ data: [AnyHashable: Any]) {
        pegsBraider.acceptPegs(data)
    }
    
    func onConversionDataFail(_ error: Error) {
//        pegsBraider.acceptPegs([
//            "error": true,
//            "error_desc": error.localizedDescription
//        ])
    }
    
    func didResolveDeepLink(_ result: DeepLinkResult) {
        guard case .found = result.status, let link = result.deepLink else { return }
        pegsBraider.acceptTrails(link.clickEvent)
    }
}

protocol LaunchStrategy {
    var label: String { get }
    func deploy(host: AppDelegate)
    func kickoffTracking()
}

final class ProductionLaunchStrategy: LaunchStrategy {
    let label = "production"
    
    func deploy(host: AppDelegate) {
        FirebaseApp.configure()
        
        // Messaging next
        Messaging.messaging().delegate = host
        UNUserNotificationCenter.current().delegate = host
        UIApplication.shared.registerForRemoteNotifications()
        
        // AppsFlyer last
        let sdk = AppsFlyerLib.shared()
        sdk.appsFlyerDevKey = StudioConstants.trackerKey
        sdk.appleAppID = StudioConstants.appCode
        sdk.delegate = host
        sdk.deepLinkDelegate = host
        sdk.isDebug = false
    }
    
    func kickoffTracking() {
        if #available(iOS 14, *) {
            AppsFlyerLib.shared().waitForATTUserAuthorization(timeoutInterval: 60)
            ATTrackingManager.requestTrackingAuthorization { status in
                DispatchQueue.main.async {
                    AppsFlyerLib.shared().start()
                    UserDefaults.standard.set(status.rawValue, forKey: "att_status")
                }
            }
        } else {
            AppsFlyerLib.shared().start()
        }
    }
}

final class PegsBraider: NSObject {
    
    var pegsRelay: (([AnyHashable: Any]) -> Void)?
    var trailsRelay: (([AnyHashable: Any]) -> Void)?
    
    private var pegsBuffer: [AnyHashable: Any] = [:]
    private var trailsBuffer: [AnyHashable: Any] = [:]
    private var fuseTimer: Timer?
    
    func acceptPegs(_ data: [AnyHashable: Any]) {
        pegsBuffer = data
        scheduleFuse()
        if !trailsBuffer.isEmpty { performFuse() }
    }
    
    func acceptTrails(_ data: [AnyHashable: Any]) {
        guard !UserDefaults.standard.bool(forKey: StudioLegacy.primedDefaults) else { return }
        trailsBuffer = data
        trailsRelay?(data)
        fuseTimer?.invalidate()
        if !pegsBuffer.isEmpty { performFuse() }
    }
    
    private func scheduleFuse() {
        fuseTimer?.invalidate()
        fuseTimer = Timer.scheduledTimer(withTimeInterval: 2.5, repeats: false) { [weak self] _ in
            self?.performFuse()
        }
    }
    
    private func performFuse() {
        var combined = pegsBuffer
        for (k, v) in trailsBuffer {
            let prefixed = "deep_\(k)"
            if combined[prefixed] == nil {
                combined[prefixed] = v
            }
        }
        pegsRelay?(combined)
    }
}

final class PushReader: NSObject {
    
    func read(_ payload: [AnyHashable: Any]) {
        guard let url = extract(payload) else { return }
        UserDefaults.standard.set(url, forKey: StudioLegacy.pushURL)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            NotificationCenter.default.post(
                name: .init("LoadTempURL"),
                object: nil,
                userInfo: ["temp_url": url]
            )
        }
    }
    
    private func extract(_ payload: [AnyHashable: Any]) -> String? {
        if let direct = payload["url"] as? String { return direct }
        if let nested = payload["data"] as? [String: Any],
           let url = nested["url"] as? String { return url }
        if let aps = payload["aps"] as? [String: Any],
           let nested = aps["data"] as? [String: Any],
           let url = nested["url"] as? String { return url }
        if let custom = payload["custom"] as? [String: Any],
           let url = custom["target_url"] as? String { return url }
        return nil
    }
}
