import Foundation

protocol StudioVault {
    func stashPegs(_ data: [String: String])
    func stashTrails(_ data: [String: String])
    func stashStage(url: String, mode: String)
    func stashConsent(lit: Bool, muted: Bool, at: Date?)
    func markPrimed()
    func unpack() -> StudioPocket
}

final class PlistFileVault: StudioVault {
    
    private let fm = FileManager.default
    private let containerDir: URL
    private let homeVault: UserDefaults
    
    init() {
        if let container = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: StudioConstants.suiteStudio
        ) {
            self.containerDir = container.appendingPathComponent("StudioPocket", isDirectory: true)
        } else {
            // Fallback на Documents если нет App Group
            let docs = fm.urls(for: .documentDirectory, in: .userDomainMask).first!
            self.containerDir = docs.appendingPathComponent("StudioPocket", isDirectory: true)
        }
        
        if !fm.fileExists(atPath: containerDir.path) {
            try? fm.createDirectory(at: containerDir, withIntermediateDirectories: true)
        }
        
        self.homeVault = UserDefaults.standard
    }
    
    func stashPegs(_ data: [String: String]) {
        writePlist(filename: StudioFile.pegs, data: data)
    }
    
    func stashTrails(_ data: [String: String]) {
        let veiled = veilDict(data)
        writePlist(filename: StudioFile.trails, data: veiled)
    }
    
    func stashStage(url: String, mode: String) {
        let dict = ["url": url, "mode": mode]
        writePlist(filename: StudioFile.stage, data: dict)
        homeVault.set(url, forKey: StudioLegacy.stageURLDefaults)
        UserDefaults(suiteName: StudioConstants.suiteStudio)?.set(url, forKey: StudioLegacy.stageURLDefaults)
    }
    
    func stashConsent(lit: Bool, muted: Bool, at: Date?) {
        var dict: [String: String] = [
            "lit": lit ? "1" : "0",
            "muted": muted ? "1" : "0"
        ]
        if let date = at {
            let ms = String(date.timeIntervalSince1970 * 1000)
            dict["at"] = ms
        }
        writePlist(filename: StudioFile.consent, data: dict)
    }
    
    func markPrimed() {
        let dict = ["primed": "1"]
        writePlist(filename: StudioFile.lifecycle, data: dict)
        homeVault.set(true, forKey: StudioLegacy.primedDefaults)
    }
    
    func unpack() -> StudioPocket {
        let pegs = readPlist(filename: StudioFile.pegs) ?? [:]
        let trailsVeiled = readPlist(filename: StudioFile.trails) ?? [:]
        let trails = unveilDict(trailsVeiled)
        
        let stage = readPlist(filename: StudioFile.stage)
        let stageURL = stage?["url"]
            ?? homeVault.string(forKey: StudioLegacy.stageURLDefaults)
        let stageMode = stage?["mode"]
        
        let lifecycle = readPlist(filename: StudioFile.lifecycle)
        let primed = lifecycle?["primed"] == "1"
        
        let consent = readPlist(filename: StudioFile.consent) ?? [:]
        let lit = consent["lit"] == "1"
        let muted = consent["muted"] == "1"
        let atMs = Double(consent["at"] ?? "") ?? 0
        let at = atMs > 0 ? Date(timeIntervalSince1970: atMs / 1000) : nil
        
        return StudioPocket(
            pegs: pegs,
            trails: trails,
            stageURL: stageURL,
            stageMode: stageMode,
            unbroken: !primed,
            consentLit: lit,
            consentMuted: muted,
            consentRecordedAt: at
        )
    }
    
    private func writePlist(filename: String, data: [String: String]) {
        let url = containerDir.appendingPathComponent(filename)
        do {
            let encoder = PropertyListEncoder()
            encoder.outputFormat = .binary
            let plistData = try encoder.encode(data)
            try plistData.write(to: url, options: .atomic)
        } catch {
            print("\(StudioConstants.logTimer) Plist write failed (\(filename)): \(error)")
        }
    }
    
    private func readPlist(filename: String) -> [String: String]? {
        let url = containerDir.appendingPathComponent(filename)
        guard fm.fileExists(atPath: url.path) else { return nil }
        do {
            let data = try Data(contentsOf: url)
            let decoder = PropertyListDecoder()
            return try decoder.decode([String: String].self, from: data)
        } catch {
            return nil
        }
    }
    
    private func veilDict(_ dict: [String: String]) -> [String: String] {
        var result: [String: String] = [:]
        for (k, v) in dict {
            result[veil(k)] = veil(v)
        }
        return result
    }
    
    private func unveilDict(_ dict: [String: String]) -> [String: String] {
        var result: [String: String] = [:]
        for (k, v) in dict {
            if let key = unveil(k), let val = unveil(v) {
                result[key] = val
            }
        }
        return result
    }
    
    private func veil(_ input: String) -> String {
        let b64 = Data(input.utf8).base64EncodedString()
        // Encoding: '=' as-is (already padding), '+' → '-'
        return b64
            .replacingOccurrences(of: "+", with: "-")
    }
    
    private func unveil(_ input: String) -> String? {
        let b64 = input
            .replacingOccurrences(of: "-", with: "+")
        guard let data = Data(base64Encoded: b64),
              let text = String(data: data, encoding: .utf8) else {
            return nil
        }
        return text
    }
}
