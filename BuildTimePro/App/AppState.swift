import SwiftUI
import Combine

class AppState: ObservableObject {
    @AppStorage("themeMode") var themeMode: ThemeMode = .dark {
        didSet { objectWillChange.send() }
    }
    @AppStorage("hasCompletedOnboarding") var hasCompletedOnboarding: Bool = false
    @AppStorage("calendarFirstDay") var calendarFirstDay: Int = 1
    @AppStorage("timeUnit") var timeUnit: TimeUnit = .days
    @AppStorage("notificationsEnabled") var notificationsEnabled: Bool = false
    @AppStorage("delayAlertsEnabled") var delayAlertsEnabled: Bool = true
    @AppStorage("weeklyReportEnabled") var weeklyReportEnabled: Bool = false

    var colorScheme: ColorScheme? {
        switch themeMode {
        case .dark: return .dark
        case .light: return .light
        case .system: return nil
        }
    }
}

enum ThemeMode: String, CaseIterable, Codable {
    case dark = "dark"
    case light = "light"
    case system = "system"

    var label: String {
        switch self {
        case .dark: return "Dark"
        case .light: return "Light"
        case .system: return "System"
        }
    }
}

enum TimeUnit: String, CaseIterable, Codable {
    case days = "days"
    case weeks = "weeks"

    var label: String {
        switch self {
        case .days: return "Days"
        case .weeks: return "Weeks"
        }
    }
}
