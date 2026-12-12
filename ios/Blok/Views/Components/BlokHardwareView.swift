import SwiftUI

/// Fiziksel 50x50x15 mm 4 köşeli kanallı + oyma "poff" yazılı bloğun etkileşimli SwiftUI görseli.
struct BlokHardwareView: View {
    let colorway: BlokColorway
    let isLocked: Bool
    let isScanning: Bool
    var size: CGFloat = 192

    @State private var pulse = false

    var body: some View {
        ZStack {
            if isLocked || isScanning {
                RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                    .stroke(
                        isLocked ? Color.blue.opacity(0.45) : Color.white.opacity(0.35),
                        lineWidth: 2.5
                    )
                    .frame(width: size + 24, height: size + 24)
                    .scaleEffect(pulse ? 1.07 : 0.98)
                    .opacity(pulse ? 0.15 : 0.7)
                    .animation(
                        .easeInOut(duration: isScanning ? 0.9 : 2.2).repeatForever(autoreverses: true),
                        value: pulse
                    )
            }

            // Ana kare gövde (50x50 mm, r = 9.5 mm)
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
                                    Color.white.opacity(colorway.isLightSurface ? 0.80 : 0.20),
                                    colorway.edgeColor.opacity(0.92)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.8
                        )
                }
                .overlay {
                    // 4 köşeli ince Brick tarzı kesikli kenar kanalı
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
                                    : Color.white.opacity(0.84)
                            )
                            .shadow(color: .black.opacity(colorway.isLightSurface ? 0.08 : 0.45), radius: 1, y: 1)

                        Image(systemName: isLocked ? "lock.fill" : "wave.3.right")
                            .font(.system(size: size * 0.085, weight: .semibold))
                            .foregroundStyle(
                                colorway.isLightSurface
                                    ? Color.black.opacity(isLocked ? 0.55 : 0.28)
                                    : Color.white.opacity(isLocked ? 0.72 : 0.32)
                            )
                            .contentTransition(.symbolEffect(.replace))
                    }
                }
                .shadow(
                    color: .black.opacity(isLocked ? 0.65 : 0.45),
                    radius: isLocked ? 28 : 18,
                    x: 0,
                    y: isLocked ? 18 : 10
                )
                .scaleEffect(isLocked ? 0.96 : 1.0)
                .animation(.spring(response: 0.42, dampingFraction: 0.72), value: isLocked)
        }
        .onAppear { pulse = true }
    }
}
