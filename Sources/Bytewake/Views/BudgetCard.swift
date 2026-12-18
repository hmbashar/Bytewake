import SwiftUI

struct BudgetCard: View {
    @ObservedObject var budget: BudgetStore

    private var color: LinearGradient {
        budget.fraction >= 1 ? LinearGradient(colors: [Theme.upB, Color.red], startPoint: .top, endPoint: .bottom)
        : budget.fraction >= 0.8 ? LinearGradient(colors: [Theme.upA, Theme.upB], startPoint: .top, endPoint: .bottom)
        : LinearGradient(colors: [Theme.downA, Theme.downB], startPoint: .top, endPoint: .bottom)
    }

    var body: some View {
        HStack(spacing: 14) {
            ring
            VStack(alignment: .leading, spacing: 4) {
                Text("MONTHLY CAP").font(.system(size: 10, weight: .bold)).tracking(1.4).foregroundStyle(Theme.textDim)
                if budget.capGB > 0 {
                    Text("\(Format.total(budget.used)) of \(budget.capGB) GB")
                        .font(.system(size: 13, weight: .semibold, design: .rounded)).monospacedDigit().foregroundStyle(.white)
                    let left = budget.capBytes > budget.used ? budget.capBytes - budget.used : 0
                    Text("\(Format.total(left)) left")
                        .font(.system(size: 11)).foregroundStyle(Theme.textDim)
                } else {
                    Text("No cap set").font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundStyle(.white)
                    Text("Use + to set one").font(.system(size: 11)).foregroundStyle(Theme.textDim)
                }
            }
            Spacer()
            HStack(spacing: 6) {
                stepButton("minus") { budget.adjust(by: -10) }
                stepButton("plus") { budget.adjust(by: 10) }
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
    }

    private var ring: some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.1), lineWidth: 7)
            Circle().trim(from: 0, to: min(budget.fraction, 1))
                .stroke(color, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.5), value: budget.fraction)
            Text(budget.capGB > 0 ? "\(Int(budget.fraction * 100))%" : "—")
                .font(.system(size: 13, weight: .bold, design: .rounded)).monospacedDigit().foregroundStyle(.white)
        }
        .frame(width: 58, height: 58)
    }

    private func stepButton(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 11, weight: .bold))
                .frame(width: 26, height: 26)
                .background(Circle().fill(Color.white.opacity(0.08)))
                .overlay(Circle().stroke(Theme.stroke))
                .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
        .help("Change cap by 10 GB")
    }
}
