import SwiftUI
import UIKit

struct ThemedBackgroundView: View {
    @Environment(\.colorScheme) private var colorScheme
    let config: ThemeConfiguration
    let customImage: UIImage?

    var body: some View {
        ZStack {
            if config.useCustomPhotoBackground, let customImage {
                GeometryReader { geo in
                    Image(uiImage: customImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                        .blur(radius: config.backgroundBlur)
                }
                .ignoresSafeArea()

                Color.black
                    .opacity(max(config.overlayDarkness, colorScheme == .dark ? 0.34 : 0))
                    .ignoresSafeArea()
            } else {
                LinearGradient(
                    colors: config.preset.gradientColors(for: colorScheme),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                // Luminous atmospheric orbs for authentic iOS 27 Liquid Glass refraction
                if config.enableLiquidGlass {
                    LiquidGlassOrbsBackdrop(accent: config.preset.accentColor, colorScheme: colorScheme)
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                }

                if config.enableAmbientEffects && !config.preset.ambientSymbols.isEmpty {
                    AmbientThemeDecoration(symbols: config.preset.ambientSymbols)
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                }

                if config.preset != .classic && config.overlayDarkness > 0 {
                    Color.black
                        .opacity(config.overlayDarkness * (colorScheme == .dark ? 0.55 : 0.38))
                        .ignoresSafeArea()
                }
            }
        }
    }
}

private struct LiquidGlassOrbsBackdrop: View {
    let accent: Color
    let colorScheme: ColorScheme

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Circle()
                    .fill(accent.opacity(colorScheme == .dark ? 0.24 : 0.16))
                    .frame(width: geo.size.width * 0.85, height: geo.size.width * 0.85)
                    .blur(radius: 65)
                    .offset(x: -geo.size.width * 0.28, y: -geo.size.height * 0.22)

                Circle()
                    .fill(Color.cyan.opacity(colorScheme == .dark ? 0.18 : 0.14))
                    .frame(width: geo.size.width * 0.72, height: geo.size.width * 0.72)
                    .blur(radius: 70)
                    .offset(x: geo.size.width * 0.36, y: geo.size.height * 0.08)

                Circle()
                    .fill(Color.purple.opacity(colorScheme == .dark ? 0.16 : 0.11))
                    .frame(width: geo.size.width * 0.76, height: geo.size.width * 0.76)
                    .blur(radius: 75)
                    .offset(x: -geo.size.width * 0.15, y: geo.size.height * 0.36)
            }
        }
    }
}

private struct AmbientThemeDecoration: View {
    let symbols: [String]
    @State private var drift: Bool = false

    private let positions: [(CGFloat, CGFloat, CGFloat)] = [
        (0.10, 0.08, 22), (0.85, 0.06, 26), (0.28, 0.22, 16),
        (0.74, 0.26, 20), (0.14, 0.48, 18), (0.90, 0.52, 24),
        (0.35, 0.72, 16), (0.78, 0.78, 22), (0.18, 0.88, 20)
    ]

    var body: some View {
        GeometryReader { geo in
            ForEach(0..<positions.count, id: \.self) { idx in
                let pos = positions[idx]
                let symbol = symbols[idx % symbols.count]
                Text(symbol)
                    .font(.system(size: pos.2))
                    .opacity(0.26)
                    .position(
                        x: geo.size.width * pos.0 + (drift ? 8 : -8),
                        y: geo.size.height * pos.1 + (drift ? 12 : -12)
                    )
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 4.5).repeatForever(autoreverses: true)) {
                drift = true
            }
        }
    }
}

/// Applies either classic solid tinted card or authentic iOS 27 Liquid Glass surface with specular rim & inner refraction gloss.
struct ThemedCardModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    let theme: ThemeConfiguration
    var borderColor: Color = .clear
    var borderWidth: CGFloat = 0

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: theme.cardCornerRadius, style: .continuous)

        if theme.enableLiquidGlass {
            let h = theme.glassHighlightIntensity
            let tint = theme.glassTintStrength
            let shadowStrength = theme.glassShadowDepth

            content
                .background {
                    ZStack {
                        shape.fill(theme.glassStyle.material)

                        // Frosted glass tint veil
                        shape.fill(
                            (colorScheme == .dark ? Color.white : Color.white)
                                .opacity(colorScheme == .dark ? tint * 0.28 : tint * 0.85)
                        )

                        // Soft top-left specular inner gloss reflection (iOS 27 Liquid Glass feel)
                        shape.fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity((colorScheme == .dark ? 0.16 : 0.42) * h),
                                    Color.clear,
                                    theme.preset.accentColor.opacity(0.05 * h)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    }
                }
                .overlay {
                    if borderWidth > 0 && borderColor != .clear {
                        shape.strokeBorder(borderColor, lineWidth: borderWidth)
                    } else {
                        // Specular refractive glass rim highlight
                        shape.strokeBorder(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity((colorScheme == .dark ? 0.42 : 0.82) * h),
                                    theme.preset.accentColor.opacity(0.24 * h),
                                    Color.white.opacity((colorScheme == .dark ? 0.14 : 0.34) * h)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.15
                        )
                    }
                }
                .shadow(
                    color: Color.black.opacity((colorScheme == .dark ? 0.36 : 0.11) * shadowStrength),
                    radius: 14 * shadowStrength + 2,
                    x: 0,
                    y: 6 * shadowStrength + 1
                )
        } else {
            content
                .background(
                    Color(.secondarySystemGroupedBackground).opacity(theme.cardOpacity),
                    in: shape
                )
                .overlay(
                    shape.strokeBorder(borderColor, lineWidth: borderWidth)
                )
        }
    }
}

/// Compact Liquid Glass pill modifier for tool chips, buttons, and floating controls.
struct LiquidGlassPillModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    let theme: ThemeConfiguration
    var isActive: Bool = false

    func body(content: Content) -> some View {
        if isActive {
            content
                .background(theme.preset.accentColor, in: Capsule())
                .overlay(
                    Capsule()
                        .strokeBorder(Color.white.opacity(0.35), lineWidth: 1)
                )
        } else if theme.enableLiquidGlass {
            let h = theme.glassHighlightIntensity
            content
                .background(theme.glassStyle.material, in: Capsule())
                .background(
                    Color.white.opacity(colorScheme == .dark ? 0.06 : 0.32),
                    in: Capsule()
                )
                .overlay(
                    Capsule()
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity((colorScheme == .dark ? 0.36 : 0.78) * h),
                                    Color.white.opacity(0.12 * h)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
        } else {
            content
                .background(Color(.secondarySystemGroupedBackground).opacity(theme.cardOpacity), in: Capsule())
        }
    }
}

extension View {
    func themedCard(_ theme: ThemeConfiguration, borderColor: Color = .clear, borderWidth: CGFloat = 0) -> some View {
        modifier(ThemedCardModifier(theme: theme, borderColor: borderColor, borderWidth: borderWidth))
    }

    func liquidGlassPill(_ theme: ThemeConfiguration, isActive: Bool = false) -> some View {
        modifier(LiquidGlassPillModifier(theme: theme, isActive: isActive))
    }
}
