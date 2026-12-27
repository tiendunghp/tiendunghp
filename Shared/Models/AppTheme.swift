import Foundation
import SwiftUI

enum AppAppearanceMode: String, Codable, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return "Theo máy"
        case .light: return "Sáng"
        case .dark: return "Tối"
        }
    }

    var iconName: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.stars.fill"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

enum GlassMaterialStyle: String, Codable, CaseIterable, Identifiable {
    case crystal
    case liquid
    case frosted
    case deep

    var id: String { rawValue }

    var title: String {
        switch self {
        case .crystal: return "Pha lê trong"
        case .liquid: return "Kính lỏng iOS 27"
        case .frosted: return "Kính mờ dịu"
        case .deep: return "Kính sâu"
        }
    }

    var material: Material {
        switch self {
        case .crystal: return .ultraThinMaterial
        case .liquid: return .thinMaterial
        case .frosted: return .regularMaterial
        case .deep: return .thickMaterial
        }
    }
}

enum AppThemePreset: String, Codable, CaseIterable, Identifiable {
    case classic
    case noel
    case tet2027
    case spring
    case valentine
    case womensDay
    case summerBeach
    case mountainForest
    case cloudSea

    var id: String { rawValue }

    var title: String {
        switch self {
        case .classic: return "Mặc định tinh tế"
        case .noel: return "Giáng sinh Noel"
        case .tet2027: return "Tết 2027 (Đinh Mùi)"
        case .spring: return "Mùa Xuân"
        case .valentine: return "Tình yêu 14/2"
        case .womensDay: return "Phụ nữ 8/3"
        case .summerBeach: return "Mùa Hè biển"
        case .mountainForest: return "Rừng núi"
        case .cloudSea: return "Biển mây"
        }
    }

    var subtitle: String {
        switch self {
        case .classic: return "Gọn gàng, tối giản, hợp Kính lỏng"
        case .noel: return "Ấm áp đỏ thông, tuyết rơi nhẹ"
        case .tet2027: return "Đỏ son may mắn, hoa mai vàng rực"
        case .spring: return "Xanh chồi non, hoa đào dịu mắt"
        case .valentine: return "Hồng lãng mạn, trái tim bay nhẹ"
        case .womensDay: return "Tím hoa hồng thanh lịch, tươi sáng"
        case .summerBeach: return "Xanh ngọc đại dương, nắng vàng"
        case .mountainForest: return "Xanh thông bình yên, tập trung sâu"
        case .cloudSea: return "Hoàng hôn tím mộng mơ, mây bồng bềnh"
        }
    }

    var iconEmoji: String {
        switch self {
        case .classic: return "✨"
        case .noel: return "🎄"
        case .tet2027: return "🧧"
        case .spring: return "🌸"
        case .valentine: return "💝"
        case .womensDay: return "🌷"
        case .summerBeach: return "🏖️"
        case .mountainForest: return "🏔️"
        case .cloudSea: return "☁️"
        }
    }

    var accentColor: Color {
        switch self {
        case .classic: return Color(red: 0.31, green: 0.27, blue: 0.90)
        case .noel: return Color(red: 0.85, green: 0.16, blue: 0.22)
        case .tet2027: return Color(red: 0.88, green: 0.14, blue: 0.18)
        case .spring: return Color(red: 0.12, green: 0.64, blue: 0.44)
        case .valentine: return Color(red: 0.90, green: 0.22, blue: 0.48)
        case .womensDay: return Color(red: 0.66, green: 0.26, blue: 0.78)
        case .summerBeach: return Color(red: 0.02, green: 0.58, blue: 0.78)
        case .mountainForest: return Color(red: 0.16, green: 0.54, blue: 0.38)
        case .cloudSea: return Color(red: 0.52, green: 0.36, blue: 0.88)
        }
    }

    /// Light-mode gradient colors (used by previews and light appearance).
    var gradientColors: [Color] {
        gradientColors(for: .light)
    }

    /// Adaptive gradient colors supporting both Light Mode and Dark Mode seamlessly.
    func gradientColors(for colorScheme: ColorScheme) -> [Color] {
        if colorScheme == .dark {
            switch self {
            case .classic:
                return [Color(red: 0.05, green: 0.07, blue: 0.14), Color(red: 0.09, green: 0.11, blue: 0.20), Color(red: 0.06, green: 0.08, blue: 0.14)]
            case .noel:
                return [Color(red: 0.04, green: 0.14, blue: 0.11), Color(red: 0.26, green: 0.05, blue: 0.09), Color(red: 0.06, green: 0.10, blue: 0.16)]
            case .tet2027:
                return [Color(red: 0.36, green: 0.04, blue: 0.07), Color(red: 0.48, green: 0.10, blue: 0.08), Color(red: 0.42, green: 0.26, blue: 0.05)]
            case .spring:
                return [Color(red: 0.06, green: 0.18, blue: 0.14), Color(red: 0.22, green: 0.10, blue: 0.16), Color(red: 0.08, green: 0.16, blue: 0.12)]
            case .valentine:
                return [Color(red: 0.22, green: 0.06, blue: 0.14), Color(red: 0.34, green: 0.08, blue: 0.20), Color(red: 0.14, green: 0.05, blue: 0.12)]
            case .womensDay:
                return [Color(red: 0.16, green: 0.08, blue: 0.24), Color(red: 0.28, green: 0.10, blue: 0.24), Color(red: 0.12, green: 0.09, blue: 0.22)]
            case .summerBeach:
                return [Color(red: 0.03, green: 0.22, blue: 0.36), Color(red: 0.05, green: 0.34, blue: 0.42), Color(red: 0.18, green: 0.24, blue: 0.30)]
            case .mountainForest:
                return [Color(red: 0.04, green: 0.13, blue: 0.10), Color(red: 0.08, green: 0.20, blue: 0.16), Color(red: 0.06, green: 0.16, blue: 0.13)]
            case .cloudSea:
                return [Color(red: 0.10, green: 0.11, blue: 0.28), Color(red: 0.28, green: 0.16, blue: 0.36), Color(red: 0.18, green: 0.14, blue: 0.28)]
            }
        }

        switch self {
        case .classic:
            return [Color(red: 0.93, green: 0.95, blue: 1.00), Color(red: 0.95, green: 0.96, blue: 0.99), Color(red: 0.92, green: 0.96, blue: 0.98)]
        case .noel:
            return [Color(red: 0.08, green: 0.24, blue: 0.18), Color(red: 0.44, green: 0.09, blue: 0.14), Color(red: 0.10, green: 0.16, blue: 0.22)]
        case .tet2027:
            return [Color(red: 0.68, green: 0.07, blue: 0.11), Color(red: 0.86, green: 0.20, blue: 0.12), Color(red: 0.96, green: 0.72, blue: 0.18)]
        case .spring:
            return [Color(red: 0.92, green: 0.98, blue: 0.94), Color(red: 1.00, green: 0.92, blue: 0.95), Color(red: 0.95, green: 0.98, blue: 0.88)]
        case .valentine:
            return [Color(red: 0.99, green: 0.86, blue: 0.91), Color(red: 0.96, green: 0.72, blue: 0.82), Color(red: 0.99, green: 0.92, blue: 0.95)]
        case .womensDay:
            return [Color(red: 0.95, green: 0.89, blue: 0.99), Color(red: 0.99, green: 0.87, blue: 0.93), Color(red: 0.92, green: 0.90, blue: 0.99)]
        case .summerBeach:
            return [Color(red: 0.05, green: 0.52, blue: 0.78), Color(red: 0.16, green: 0.74, blue: 0.82), Color(red: 0.98, green: 0.89, blue: 0.68)]
        case .mountainForest:
            return [Color(red: 0.09, green: 0.24, blue: 0.19), Color(red: 0.16, green: 0.36, blue: 0.28), Color(red: 0.28, green: 0.48, blue: 0.38)]
        case .cloudSea:
            return [Color(red: 0.22, green: 0.24, blue: 0.54), Color(red: 0.66, green: 0.45, blue: 0.70), Color(red: 0.97, green: 0.75, blue: 0.68)]
        }
    }

    var prefersLightForegroundOnBackground: Bool {
        switch self {
        case .noel, .tet2027, .summerBeach, .mountainForest, .cloudSea:
            return true
        case .classic, .spring, .valentine, .womensDay:
            return false
        }
    }

    var ambientSymbols: [String] {
        switch self {
        case .classic: return []
        case .noel: return ["❄️", "✨", "🎄", "⭐"]
        case .tet2027: return ["🌼", "🧧", "🌸", "✨"]
        case .spring: return ["🌸", "🍃", "🌷", "✨"]
        case .valentine: return ["💖", "💕", "🌹", "✨"]
        case .womensDay: return ["🌷", "💐", "🌺", "✨"]
        case .summerBeach: return ["☀️", "🌊", "🐚", "🌴"]
        case .mountainForest: return ["🌲", "🍃", "⛰️", "✨"]
        case .cloudSea: return ["☁️", "🌤️", "✨", "🕊️"]
        }
    }
}

struct ThemeConfiguration: Codable, Equatable {
    var preset: AppThemePreset = .classic
    var appearanceMode: AppAppearanceMode = .system
    var useCustomPhotoBackground: Bool = false
    var backgroundBlur: Double = 2.0
    var overlayDarkness: Double = 0.22
    var cardOpacity: Double = 0.90
    var cardCornerRadius: Double = 20.0
    var enableAmbientEffects: Bool = true
    var compactDensity: Bool = false

    // iOS 27 Liquid Glass configuration
    var enableLiquidGlass: Bool = true
    var glassStyle: GlassMaterialStyle = .liquid
    var glassTintStrength: Double = 0.22
    var glassHighlightIntensity: Double = 0.75
    var glassShadowDepth: Double = 0.45

    enum CodingKeys: String, CodingKey {
        case preset, appearanceMode, useCustomPhotoBackground, backgroundBlur
        case overlayDarkness, cardOpacity, cardCornerRadius, enableAmbientEffects, compactDensity
        case enableLiquidGlass, glassStyle, glassTintStrength, glassHighlightIntensity, glassShadowDepth
    }

    init(
        preset: AppThemePreset = .classic,
        appearanceMode: AppAppearanceMode = .system,
        useCustomPhotoBackground: Bool = false,
        backgroundBlur: Double = 2.0,
        overlayDarkness: Double = 0.22,
        cardOpacity: Double = 0.90,
        cardCornerRadius: Double = 20.0,
        enableAmbientEffects: Bool = true,
        compactDensity: Bool = false,
        enableLiquidGlass: Bool = true,
        glassStyle: GlassMaterialStyle = .liquid,
        glassTintStrength: Double = 0.22,
        glassHighlightIntensity: Double = 0.75,
        glassShadowDepth: Double = 0.45
    ) {
        self.preset = preset
        self.appearanceMode = appearanceMode
        self.useCustomPhotoBackground = useCustomPhotoBackground
        self.backgroundBlur = backgroundBlur
        self.overlayDarkness = overlayDarkness
        self.cardOpacity = cardOpacity
        self.cardCornerRadius = cardCornerRadius
        self.enableAmbientEffects = enableAmbientEffects
        self.compactDensity = compactDensity
        self.enableLiquidGlass = enableLiquidGlass
        self.glassStyle = glassStyle
        self.glassTintStrength = glassTintStrength
        self.glassHighlightIntensity = glassHighlightIntensity
        self.glassShadowDepth = glassShadowDepth
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        preset = try c.decodeIfPresent(AppThemePreset.self, forKey: .preset) ?? .classic
        appearanceMode = try c.decodeIfPresent(AppAppearanceMode.self, forKey: .appearanceMode) ?? .system
        useCustomPhotoBackground = try c.decodeIfPresent(Bool.self, forKey: .useCustomPhotoBackground) ?? false
        backgroundBlur = try c.decodeIfPresent(Double.self, forKey: .backgroundBlur) ?? 2.0
        overlayDarkness = try c.decodeIfPresent(Double.self, forKey: .overlayDarkness) ?? 0.22
        cardOpacity = try c.decodeIfPresent(Double.self, forKey: .cardOpacity) ?? 0.90
        cardCornerRadius = try c.decodeIfPresent(Double.self, forKey: .cardCornerRadius) ?? 20.0
        enableAmbientEffects = try c.decodeIfPresent(Bool.self, forKey: .enableAmbientEffects) ?? true
        compactDensity = try c.decodeIfPresent(Bool.self, forKey: .compactDensity) ?? false
        enableLiquidGlass = try c.decodeIfPresent(Bool.self, forKey: .enableLiquidGlass) ?? true
        glassStyle = try c.decodeIfPresent(GlassMaterialStyle.self, forKey: .glassStyle) ?? .liquid
        glassTintStrength = try c.decodeIfPresent(Double.self, forKey: .glassTintStrength) ?? 0.22
        glassHighlightIntensity = try c.decodeIfPresent(Double.self, forKey: .glassHighlightIntensity) ?? 0.75
        glassShadowDepth = try c.decodeIfPresent(Double.self, forKey: .glassShadowDepth) ?? 0.45
    }

    var usesLightHeaderText: Bool {
        if appearanceMode == .dark { return true }
        if useCustomPhotoBackground {
            return overlayDarkness >= 0.22
        }
        return preset.prefersLightForegroundOnBackground
    }

    func usesLightHeaderText(for colorScheme: ColorScheme) -> Bool {
        if colorScheme == .dark { return true }
        if useCustomPhotoBackground {
            return overlayDarkness >= 0.22
        }
        return preset.prefersLightForegroundOnBackground
    }
}
