import Foundation
import SwiftUI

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
        case .classic: return "Gọn gàng, tối giản, dễ đọc"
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
        case .noel: return Color(red: 0.80, green: 0.14, blue: 0.20)
        case .tet2027: return Color(red: 0.85, green: 0.12, blue: 0.16)
        case .spring: return Color(red: 0.12, green: 0.62, blue: 0.42)
        case .valentine: return Color(red: 0.88, green: 0.20, blue: 0.45)
        case .womensDay: return Color(red: 0.62, green: 0.22, blue: 0.72)
        case .summerBeach: return Color(red: 0.02, green: 0.56, blue: 0.74)
        case .mountainForest: return Color(red: 0.14, green: 0.48, blue: 0.34)
        case .cloudSea: return Color(red: 0.48, green: 0.32, blue: 0.82)
        }
    }

    var gradientColors: [Color] {
        switch self {
        case .classic:
            return [Color(.systemGroupedBackground), Color(.systemGroupedBackground)]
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
    var useCustomPhotoBackground: Bool = false
    var backgroundBlur: Double = 2.0
    var overlayDarkness: Double = 0.22
    var cardOpacity: Double = 0.93
    var cardCornerRadius: Double = 18.0
    var enableAmbientEffects: Bool = true
    var compactDensity: Bool = false

    var usesLightHeaderText: Bool {
        if useCustomPhotoBackground {
            return overlayDarkness >= 0.22
        }
        return preset.prefersLightForegroundOnBackground
    }
}
