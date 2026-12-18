import SwiftUI

enum Theme {
    static let ink = Color(red: 0.04, green: 0.05, blue: 0.09)
    static let panel = Color.white.opacity(0.055)
    static let stroke = Color.white.opacity(0.09)
    static let textDim = Color.white.opacity(0.52)

    static let downA = Color(red: 0.20, green: 0.92, blue: 0.95)   // cyan
    static let downB = Color(red: 0.55, green: 0.40, blue: 1.00)   // violet
    static let upA   = Color(red: 1.00, green: 0.72, blue: 0.30)   // amber
    static let upB   = Color(red: 1.00, green: 0.30, blue: 0.55)   // rose

    static let down = LinearGradient(colors: [downA, downB], startPoint: .leading, endPoint: .trailing)
    static let up = LinearGradient(colors: [upA, upB], startPoint: .leading, endPoint: .trailing)

    static var background: some View {
        ZStack {
            ink
            RadialGradient(colors: [downB.opacity(0.35), .clear], center: .topLeading, startRadius: 0, endRadius: 260)
            RadialGradient(colors: [upB.opacity(0.22), .clear], center: .bottomTrailing, startRadius: 0, endRadius: 280)
        }
    }
}
