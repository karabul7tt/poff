import SwiftUI

/// Keskin p⏻ff marka logosu (mavi güç çizgili).
struct PoffWordmarkView: View {
    var fontSize: CGFloat = 24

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
                    .fill(Color(red: 0.145, green: 0.388, blue: 0.922))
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

/// Fiziksel 50x50x15 mm 4 köşeli kanallı + oyma "poff" yazılı bloğun etkileşimli SwiftUI görseli.
struct PoffHardwareView: View {
    let colorway: PoffColorway
    let isLocked: Bool
    let isScanning: Bool
    var size: CGFloat = 192

    @State private var pulse = false

    var body: some View {
        ZStack {
            if isLocked || isScanning {
                RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                    .stroke(
                        Color(red: 0.145, green: 0.388, blue: 0.922).opacity(isLocked ? 0.55 : 0.40),
                        lineWidth: 2.5
                    )
                    .frame(width: size + 24, height: size + 24)
                    .scaleEffect(pulse ? 1.07 : 0.98)
                    .opacity(pulse ? 0.14 : 0.72)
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
                                    Color.white.opacity(colorway.isLightSurface ? 0.85 : 0.22),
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
                                ? Color.black.opacity(0.16)
                                : Color.white.opacity(0.16),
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
                                    ? Color.black.opacity(0.72)
                                    : Color.white.opacity(0.86)
                            )
                            .shadow(color: .black.opacity(colorway.isLightSurface ? 0.08 : 0.45), radius: 1, y: 1)

                        Image(systemName: isLocked ? "lock.fill" : "wave.3.right")
                            .font(.system(size: size * 0.085, weight: .semibold))
                            .foregroundStyle(
                                colorway.isLightSurface
                                    ? Color.black.opacity(isLocked ? 0.55 : 0.28)
                                    : Color.white.opacity(isLocked ? 0.72 : 0.34)
                            )
                            .contentTransition(.symbolEffect(.replace))
                    }
                }
                .shadow(
                    color: .black.opacity(isLocked ? 0.42 : 0.28),
                    radius: isLocked ? 28 : 18,
                    x: 0,
                    y: isLocked ? 16 : 10
                )
                .scaleEffect(isLocked ? 0.96 : 1.0)
                .animation(.spring(response: 0.42, dampingFraction: 0.72), value: isLocked)
        }
        .onAppear { pulse = true }
    }
}
