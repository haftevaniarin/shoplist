import SwiftUI

/// A short, reusable decorative burst. Reduce Motion suppresses all particle travel.
struct ConfettiView: View {
    var trigger: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress: CGFloat = 0
    @State private var active = false
    private let colors = [Theme.primary, Theme.accent, Theme.success, Theme.category(.dairy).ink, Theme.category(.household).ink]

    var body: some View {
        GeometryReader { geometry in
            if active && !reduceMotion {
                ForEach(0..<22, id: \.self) { index in
                    let angle = Double(index) * 2.39996
                    let reach = CGFloat(60 + (index * 17) % 95)
                    RoundedRectangle(cornerRadius: 2)
                        .fill(colors[index % colors.count])
                        .frame(width: index.isMultiple(of: 3) ? 7 : 5, height: 9)
                        .rotationEffect(.degrees(Double(progress) * Double(90 + index * 13)))
                        .position(x: geometry.size.width / 2 + CGFloat(cos(angle)) * reach * progress,
                                  y: 32 + CGFloat(sin(angle)) * reach * progress + 95 * progress * progress)
                        .opacity(Double(1 - progress))
                }
            }
        }
        .frame(height: 190)
        .allowsHitTesting(false).accessibilityHidden(true)
        .task(id: trigger) {
            guard trigger > 0, !reduceMotion else { active = false; return }
            progress = 0
            active = true
            // Allow the start pose to render before emitting the burst.
            await Task.yield()
            withAnimation(.easeOut(duration: 0.32)) { progress = 1 }
            do { try await Task.sleep(for: .milliseconds(340)) } catch { return }
            active = false
        }
    }
}

struct MarketToast: View {
    let message: String
    let symbol: String

    var body: some View {
        Label(message, systemImage: symbol).font(Theme.Typography.heading)
            .foregroundStyle(Theme.successText)
            .padding(Theme.Space.regular)
            .frame(maxWidth: .infinity)
            .background(Theme.success, in: RoundedRectangle(cornerRadius: Theme.Radius.card))
            .shadow(color: .black.opacity(Theme.shadowOpacity), radius: Theme.shadowRadius, y: 3)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(message)
            .accessibilityIdentifier("marketToast")
            .accessibilityAddTraits(.updatesFrequently)
    }
}
