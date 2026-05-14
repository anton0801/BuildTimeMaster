import Foundation
import AppsFlyerLib
import FirebaseCore
import FirebaseMessaging
import WebKit
import UIKit
import Combine
import UserNotifications

protocol VoltageProbe {
    func probe() async throws -> Bool
}

protocol AttributionFetch {
    func fetch(deviceID: String) async throws -> [String: Any]
}

protocol StageDiscover {
    func discover(seed: [String: Any]) async throws -> String
}

protocol ConsentBeacon {
    /// Promise-based — возвращает Promise<Bool>, которое подпишется на результат
    func raise() -> Promise<Bool>
    func register()
}

final class SupabaseVoltageProbe: VoltageProbe {
    
    func probe() async throws -> Bool {
        return true
    }
    
}

final class AppsFlyerAttributionFetch: AttributionFetch {
    
    private let session: URLSession
    
    init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 90
        config.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        config.urlCache = nil
        self.session = URLSession(configuration: config)
    }
    
    func fetch(deviceID: String) async throws -> [String: Any] {
        var components = URLComponents(string: "https://gcdsdk.appsflyer.com/install_data/v4.0/id\(StudioConstants.appCode)")
        components?.queryItems = [
            URLQueryItem(name: "devkey", value: StudioConstants.trackerKey),
            URLQueryItem(name: "device_id", value: deviceID)
        ]
        
        guard let url = components?.url else {
            throw BuildTimeError.payloadMalformed(at: "url build", causedBy: nil)
        }
        
        var request = URLRequest(url: url)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        let (data, response) = try await session.data(for: request)
        
        guard let http = response as? HTTPURLResponse,
              (200...299).contains(http.statusCode) else {
            throw BuildTimeError.wireBroken(retries: 0, causedBy: nil)
        }
        
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw BuildTimeError.payloadMalformed(at: "JSON decode", causedBy: nil)
        }
        
        return json
    }
}

final class HTTPStageDiscover: StageDiscover {
    
    private let session: URLSession
    private let backoffPlan: [Double] = [66.0, 132.0, 264.0]
    
    init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 90
        config.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        config.urlCache = nil
        self.session = URLSession(configuration: config)
    }
    
    private var browserAgent: String = WKWebView().value(forKey: "userAgent") as? String ?? ""

    func discover(seed: [String: Any]) async throws -> String {
        guard let endpoint = URL(string: StudioConstants.backendStage) else {
            throw BuildTimeError.payloadMalformed(at: "endpoint URL", causedBy: nil)
        }
        
        var body: [String: Any] = seed
        body["os"] = "iOS"
        body["af_id"] = AppsFlyerLib.shared().getAppsFlyerUID()
        body["bundle_id"] = Bundle.main.bundleIdentifier ?? ""
        body["firebase_project_id"] = FirebaseApp.app()?.options.gcmSenderID
        body["store_id"] = "id\(StudioConstants.appCode)"
        body["push_token"] = UserDefaults.standard.string(forKey: StudioLegacy.push)
            ?? Messaging.messaging().fcmToken
        body["locale"] = Locale.preferredLanguages.first?.prefix(2).uppercased() ?? "EN"
        
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(browserAgent, forHTTPHeaderField: "User-Agent")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        var lastError: Error?
        var attempt = 0
        
        for (idx, backoff) in backoffPlan.enumerated() {
            attempt += 1
            do {
                return try await singleShot(request)
            } catch let err as BuildTimeError {
                if case .stageRefused = err {
                    throw err
                }
                if case .rateLimited(let after, _) = err {
                    try await Task.sleep(nanoseconds: UInt64(after * 1_000_000_000))
                    continue
                }
                lastError = err
                if idx < backoffPlan.count - 1 {
                    try await Task.sleep(nanoseconds: UInt64(backoff * 1_000_000_000))
                }
            } catch {
                lastError = error
                if idx < backoffPlan.count - 1 {
                    try await Task.sleep(nanoseconds: UInt64(backoff * 1_000_000_000))
                }
            }
        }
        
        if let lastError = lastError {
            throw lastError
        }
        throw BuildTimeError.wireBroken(retries: attempt, causedBy: nil)
    }
    
    private func singleShot(_ request: URLRequest) async throws -> String {
        let (data, response) = try await session.data(for: request)
        
        guard let http = response as? HTTPURLResponse else {
            throw BuildTimeError.wireBroken(retries: 0, causedBy: nil)
        }
        
        if http.statusCode == 404 {
            throw BuildTimeError.stageRefused(httpCode: 404, causedBy: nil)
        }
        
        if http.statusCode == 429 {
            let retryAfter = TimeInterval(http.value(forHTTPHeaderField: "Retry-After") ?? "60") ?? 60
            throw BuildTimeError.rateLimited(retryAfter: retryAfter, causedBy: nil)
        }
        
        guard (200...299).contains(http.statusCode) else {
            throw BuildTimeError.wireBroken(retries: 0, causedBy: nil)
        }
        
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw BuildTimeError.payloadMalformed(at: "JSON parse", causedBy: nil)
        }
        
        guard let ok = json["ok"] as? Bool else {
            throw BuildTimeError.payloadMalformed(at: "missing 'ok'", causedBy: nil)
        }
        
        if !ok {
            throw BuildTimeError.stageRefused(httpCode: 200, causedBy: nil)
        }
        
        guard let url = json["url"] as? String else {
            throw BuildTimeError.payloadMalformed(at: "missing 'url'", causedBy: nil)
        }
        
        return url
    }
}

final class NotificationConsentBeacon: ConsentBeacon {
    
    func raise() -> Promise<Bool> {
        let promise = Promise<Bool>()
        
        UNUserNotificationCenter.current().requestAuthorization(
            options: [.alert, .sound, .badge]
        ) { granted, error in
            if let error = error {
            }
            DispatchQueue.main.async {
                promise.resolve(granted)
            }
        }
        
        return promise
    }
    
    func register() {
        DispatchQueue.main.async {
            UIApplication.shared.registerForRemoteNotifications()
        }
    }
}
