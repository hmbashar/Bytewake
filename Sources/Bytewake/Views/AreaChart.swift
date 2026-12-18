import SwiftUI

struct AreaChart: View {
    let values: [Double]
    let maxValue: Double
    let gradient: LinearGradient
    let tint: Color

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let pts = points(w: w, h: h)
            ZStack {
                Path { p in
                    guard let first = pts.first else { return }
                    p.move(to: CGPoint(x: first.x, y: h))
                    pts.forEach { p.addLine(to: $0) }
                    p.addLine(to: CGPoint(x: pts.last!.x, y: h))
                    p.closeSubpath()
                }
                .fill(LinearGradient(colors: [tint.opacity(0.35), tint.opacity(0)], startPoint: .top, endPoint: .bottom))

                Path { p in
                    guard let first = pts.first else { return }
                    p.move(to: first)
                    for i in 1..<pts.count {
                        let a = pts[i - 1], b = pts[i]
                        let mid = (a.x + b.x) / 2
                        p.addCurve(to: b, control1: CGPoint(x: mid, y: a.y), control2: CGPoint(x: mid, y: b.y))
                    }
                }
                .stroke(gradient, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                .shadow(color: tint.opacity(0.6), radius: 4)
            }
        }
    }

    private func points(w: CGFloat, h: CGFloat) -> [CGPoint] {
        guard values.count > 1 else { return [] }
        let top = max(maxValue, 1)
        let step = w / CGFloat(values.count - 1)
        return values.enumerated().map { i, v in
            CGPoint(x: CGFloat(i) * step, y: h - CGFloat(min(v / top, 1)) * (h - 4) - 2)
        }
    }
}
