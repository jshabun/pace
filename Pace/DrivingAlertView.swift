import SwiftUI

struct DrivingAlertView: View {
    let title: String
    let subtitle: String
    let distanceText: String?
    let speedLimit: Int?

    @State private var isDismissed = false

    var body: some View {
        if isDismissed {
            EmptyView()
        } else {
            AlertBannerContent(
                title: title,
                subtitle: subtitle,
                distanceText: distanceText,
                speedLimit: speedLimit,
                isDismissed: $isDismissed
            )
        }
    }
}

private struct AlertBannerContent: View {
    let title: String
    let subtitle: String
    let distanceText: String?
    let speedLimit: Int?
    @Binding var isDismissed: Bool

    @State private var pulse = false
    @GestureState private var drag: CGSize = .zero

    var body: some View {
        let horizontalFactor = abs(drag.width) / 160
        let verticalFactor = max(0, -drag.height) / 120
        let fade = min(max(horizontalFactor + verticalFactor, 0), 0.8)

        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.white)
                    .font(.system(size: 14, weight: .bold))
                    .padding(6)
                    .background(Color.red)
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    .scaleEffect(pulse ? 1.08 : 1.0)
                    .animation(.easeInOut(duration: 1).repeatForever(autoreverses: true), value: pulse)

                Text(title)
                    .font(.headline)
                    .bold()
            }

            Text(subtitle)
                .font(.subheadline)

            HStack(spacing: 8) {
                if let distanceText {
                    distanceTile(distanceText)
                }
                if let speedLimit {
                    speedLimitSign(speedLimit)
                }
            }
            .foregroundStyle(.primary)
        }
        .padding()
        .frame(maxWidth: 640, alignment: .leading)
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.red.opacity(0.35), lineWidth: 1)
        )
        .shadow(radius: 10)
        .glassEffect(
            .regular.tint(.red.opacity(0.12)).interactive(),
            in: .rect(cornerRadius: 24)
        )
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(.horizontal)
        .onAppear { pulse = true }
        .onDisappear { pulse = false }
        .offset(x: drag.width, y: min(0, drag.height))
        .opacity(1 - fade)
        .animation(.interactiveSpring(response: 0.35, dampingFraction: 0.86, blendDuration: 0.1), value: drag)
        .gesture(
            DragGesture(minimumDistance: 10, coordinateSpace: .local)
                .updating($drag) { value, state, _ in
                    state = value.translation
                }
                .onEnded { value in
                    let vertical = value.translation.height
                    let horizontal = value.translation.width
                    if vertical < -60 || abs(horizontal) > 120 {
                        withAnimation(.spring()) {
                            isDismissed = true
                        }
                    }
                }
        )
    }

    @ViewBuilder
    private func distanceTile(_ text: String) -> some View {
        let parts = text.split(separator: " ")
        let value = parts.first.map(String.init) ?? text
        let unit = parts.dropFirst().joined(separator: " ").uppercased()

        VStack(spacing: 2) {
            Text("AHEAD")
                .font(.caption2).fontWeight(.semibold)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                Text(unit)
                    .font(.caption2).fontWeight(.semibold)
            }
        }
        .foregroundColor(.black)
        .padding(.vertical, 6)
        .padding(.horizontal, 10)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .stroke(Color.black.opacity(0.85), lineWidth: 1.5)
        )
        .shadow(color: .black.opacity(0.1), radius: 1, x: 0, y: 1)
    }

    @ViewBuilder
    private func speedLimitSign(_ speed: Int) -> some View {
        VStack(spacing: 2) {
            Text("SPEED")
                .font(.caption2).fontWeight(.semibold)
            Text("LIMIT")
                .font(.caption2).fontWeight(.semibold)
            Text("\(speed)")
                .font(.system(size: 26, weight: .heavy, design: .rounded))
                .padding(.top, 2)
        }
        .foregroundColor(.black)
        .padding(.vertical, 6)
        .padding(.horizontal, 10)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .stroke(Color.black.opacity(0.85), lineWidth: 1.5)
        )
        .shadow(color: .black.opacity(0.1), radius: 1, x: 0, y: 1)
    }
}

#Preview {
    DrivingAlertView(
        title: "Speed Camera Corridor Ahead",
        subtitle: "Woodman Ave: Terra Bella St to Nordhoff St",
        distanceText: "600 ft",
        speedLimit: 35
    )
}
