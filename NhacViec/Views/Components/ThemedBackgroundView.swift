import SwiftUI
import UIKit

struct ThemedBackgroundView: View {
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
                    .opacity(config.overlayDarkness)
                    .ignoresSafeArea()
            } else if config.preset == .classic {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
            } else {
                LinearGradient(
                    colors: config.preset.gradientColors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                if config.enableAmbientEffects && !config.preset.ambientSymbols.isEmpty {
                    AmbientThemeDecoration(symbols: config.preset.ambientSymbols)
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                }

                if config.overlayDarkness > 0 {
                    Color.black
                        .opacity(config.overlayDarkness * 0.45)
                        .ignoresSafeArea()
                }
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
                    .opacity(0.28)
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

struct ThemedCardModifier: ViewModifier {
    let theme: ThemeConfiguration
    var borderColor: Color = .clear
    var borderWidth: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .background(
                Color(.secondarySystemGroupedBackground).opacity(theme.cardOpacity),
                in: RoundedRectangle(cornerRadius: theme.cardCornerRadius, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: theme.cardCornerRadius, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: borderWidth)
            )
    }
}

extension View {
    func themedCard(_ theme: ThemeConfiguration, borderColor: Color = .clear, borderWidth: CGFloat = 0) -> some View {
        modifier(ThemedCardModifier(theme: theme, borderColor: borderColor, borderWidth: borderWidth))
    }
}
