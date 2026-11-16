import SwiftUI

/// Also compiled by tools/export_icon.swift to render the actual catalog artwork.
struct ShopListLogo: View {
    var ink: Color = Color("ThemePrimary")
    var face: Color = Color("ThemeBackground")

    var body: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)
            ZStack {
                Image(systemName: "basket.fill")
                    .resizable().scaledToFit()
                    .frame(width: side * 0.88, height: side * 0.88)
                    .foregroundStyle(ink)
                RoundedRectangle(cornerRadius: side * 0.08)
                    .fill(ink).frame(width: side * 0.36, height: side * 0.24)
                    .offset(y: side * 0.20)
                HStack(spacing: side * 0.17) {
                    Circle().frame(width: side * 0.035, height: side * 0.035)
                    Circle().frame(width: side * 0.035, height: side * 0.035)
                }
                .foregroundStyle(face).offset(y: side * 0.16)
                Smile().stroke(face, style: StrokeStyle(lineWidth: side * 0.025, lineCap: .round))
                    .frame(width: side * 0.16, height: side * 0.065).offset(y: side * 0.27)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private struct Smile: Shape {
        func path(in rect: CGRect) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY), control: CGPoint(x: rect.midX, y: rect.maxY * 1.8))
            return path
        }
    }
}
