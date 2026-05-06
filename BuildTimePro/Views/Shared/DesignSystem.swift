import SwiftUI

// MARK: - Color Palette
extension Color {
    // Backgrounds
    static let bgPrimary    = Color(hex: "#0F172A")
    static let bgDeep       = Color(hex: "#111827")
    static let bgSoft       = Color(hex: "#1A1F2E")
    static let cardPrimary  = Color(hex: "#1E293B")
    static let cardSecondary = Color(hex: "#263244")
    static let divider      = Color(hex: "#334155")

    // Orange Accent
    static let accentOrange = Color(hex: "#F97316")
    static let accentOrangeSoft = Color(hex: "#FB923C")
    static let accentOrangeLight = Color(hex: "#FDBA74")

    // Blue Accent
    static let accentBlue   = Color(hex: "#3B82F6")
    static let accentBlueSoft = Color(hex: "#60A5FA")

    // Status
    static let statusDone       = Color(hex: "#22C55E")
    static let statusInProgress = Color(hex: "#3B82F6")
    static let statusPlanned    = Color(hex: "#FACC15")
    static let statusDelay      = Color(hex: "#EF4444")

    // Text
    static let textPrimary   = Color(hex: "#F8FAFC")
    static let textSecondary = Color(hex: "#CBD5E1")
    static let textInactive  = Color(hex: "#64748B")

    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }
        self.init(.sRGB, red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255, opacity: Double(a) / 255)
    }
}

// MARK: - Typography
extension Font {
    static func display(_ size: CGFloat) -> Font {
        .system(size: size, weight: .bold, design: .rounded)
    }
    static func heading(_ size: CGFloat) -> Font {
        .system(size: size, weight: .semibold, design: .rounded)
    }
    static func body(_ size: CGFloat) -> Font {
        .system(size: size, weight: .regular, design: .rounded)
    }
    static func caption(_ size: CGFloat) -> Font {
        .system(size: size, weight: .medium, design: .rounded)
    }
    static func mono(_ size: CGFloat) -> Font {
        .system(size: size, weight: .medium, design: .monospaced)
    }
}

// MARK: - Gradients
extension LinearGradient {
    static let orangeGlow = LinearGradient(colors: [Color.accentOrange, Color.accentOrangeSoft], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let blueGlow = LinearGradient(colors: [Color.accentBlue, Color.accentBlueSoft], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let cardGradient = LinearGradient(colors: [Color.cardPrimary, Color.cardSecondary], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let bgGradient = LinearGradient(colors: [Color.bgPrimary, Color.bgDeep], startPoint: .top, endPoint: .bottom)
}
