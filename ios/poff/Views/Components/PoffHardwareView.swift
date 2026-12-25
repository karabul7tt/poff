import SwiftUI

/// Keskin p⏻ff marka logosu (seçili poff temasına göre renklenen güç çizgisiyle).
struct PoffWordmarkView: View {
    var fontSize: CGFloat = 24
    var accentColor: Color = Color(red: 0.145, green: 0.388, blue: 0.922)

    var body: some View {
        HStack(spacing: 0.5) {
            Text("p")
                .font(.system(size: fontSize, weight: .heavy, design: .rounded))
            ZStack {
                Circle()
                    .trim(from: 0.09, to: 0.91)
                    .rotation(.degrees(-90))
                    .stroke(Color.primary, style: StrokeStyle(lineWidth: fontSize * 0.135, lineCap: .round))
                    .frame(width: fontSize * 0.60, height: fontSize * 0.60)
                Capsule()
                    .fill(accentColor)
                    .frame(width: fontSize * 0.125, height: fontSize * 0.30)
                    .offset(y: -fontSize * 0.24)
            }
            .offset(y: fontSize * 0.08)
            Text("ff")
                .font(.system(size: fontSize, weight: .heavy, design: .rounded))
                .tracking(-0.8)
        }
        .accessibilityLabel("poff")
    }
}

/// Fiziksel 50x50 mm 4 köşeli kanallı + oyma "poff" yazılı bloğun SwiftUI görseli.
struct PoffHardwareView: View {
    let colorway: PoffColorway
    let isLocked: Bool
    let isScanning: Bool
    var size: CGFloat = 196

    @State private var pulse = false

    var body: some View {
        ZStack {
            // Seçili poff renginin arka plan atmosfer ışıması
            Circle()
                .fill(
                    RadialGradient(
                        colors: [colorway.auraColor, .clear],
                        center: .center,
                        startRadius: 10,
                        endRadius: size * 0.92
                    )
                )
                .frame(width: size * 1.65, height: size * 1.65)
                .allowsHitTesting(false)

            if isLocked || isScanning {
                RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                    .stroke(
                        colorway.accentColor.opacity(isLocked ? 0.62 : 0.44),
                        lineWidth: 2.5
                    )
                    .frame(width: size + 24, height: size + 24)
                    .scaleEffect(pulse ? 1.07 : 0.98)
                    .opacity(pulse ? 0.14 : 0.78)
                    .animation(
                        .easeInOut(duration: isScanning ? 0.9 : 2.2).repeatForever(autoreverses: true),
                        value: pulse
                    )
            }

            RoundedRectangle(cornerRadius: size * 0.19, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            colorway.bodyColor.opacity(0.96),
                            colorway.bodyColor
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: size, height: size)
                .overlay {
                    RoundedRectangle(cornerRadius: size * 0.19, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(colorway.isLightSurface ? 0.92 : 0.24),
                                    colorway.edgeColor.opacity(0.92)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.8
                        )
                }
                .overlay {
                    let inset = size * 0.15
                    let dashLen = size * 0.42
                    let gapLen = size * 0.14
                    RoundedRectangle(cornerRadius: size * 0.135, style: .continuous)
                        .stroke(
                            colorway.isLightSurface
                                ? Color.black.opacity(0.15)
                                : Color.white.opacity(0.18),
                            style: StrokeStyle(lineWidth: 2.0, lineCap: .round, dash: [dashLen, gapLen], dashPhase: dashLen * 0.5)
                        )
                        .frame(width: size - inset * 2, height: size - inset * 2)
                }
                .overlay {
                    VStack(spacing: 6) {
                        Text("poff")
                            .font(.system(size: size * 0.21, weight: .heavy, design: .rounded))
                            .tracking(-1.0)
                            .foregroundStyle(
                                colorway.isLightSurface
                                    ? Color.black.opacity(0.76)
                                    : Color.white.opacity(0.88)
                            )
                            .shadow(color: .black.opacity(colorway.isLightSurface ? 0.08 : 0.42), radius: 1, y: 1)

                        Image(systemName: isLocked ? "lock.fill" : "wave.3.right")
                            .font(.system(size: size * 0.085, weight: .semibold))
                            .foregroundStyle(
                                colorway.isLightSurface
                                    ? Color.black.opacity(isLocked ? 0.58 : 0.30)
                                    : Color.white.opacity(isLocked ? 0.78 : 0.38)
                            )
                            .contentTransition(.symbolEffect(.replace))
                    }
                }
                .shadow(
                    color: .black.opacity(colorway.isLightSurface ? 0.14 : (isLocked ? 0.48 : 0.34)),
                    radius: isLocked ? 28 : 20,
                    x: 0,
                    y: isLocked ? 16 : 10
                )
                .scaleEffect(isLocked ? 0.96 : 1.0)
                .animation(.spring(response: 0.42, dampingFraction: 0.72), value: isLocked)
        }
        .onAppear { pulse = true }
    }
}
