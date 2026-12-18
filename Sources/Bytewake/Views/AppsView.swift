import SwiftUI

struct AppsView: View {
    @ObservedObject var store: AppUsageStore

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 4) {
                ForEach(AppUsageStore.Range.allCases, id: \.self) { r in
                    Button { store.range = r } label: {
                        Text(r.rawValue).font(.system(size: 11, weight: .semibold, design: .rounded))
                            .frame(maxWidth: .infinity).padding(.vertical, 7)
                            .background(RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(store.range == r ? AnyShapeStyle(Theme.down) : AnyShapeStyle(Color.white.opacity(0.06))))
                            .foregroundStyle(store.range == r ? Color.black.opacity(0.85) : Theme.textDim)
                    }.buttonStyle(.plain)
                }
            }
            VStack(alignment: .leading, spacing: 10) {
                Text("TOP APPS").font(.system(size: 10, weight: .bold)).tracking(1.4).foregroundStyle(Theme.textDim)
                if store.top.isEmpty {
                    Text("Collecting data… apps appear here as they use the network.")
                        .font(.system(size: 12)).foregroundStyle(Theme.textDim)
                }
                let peak = Double(store.top.first?.bucket.total ?? 1)
                ForEach(store.top) { a in row(a, peak: peak) }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.panel))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
        }
    }

    private func row(_ a: AppUsage, peak: Double) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(a.name).font(.system(size: 12, weight: .semibold, design: .rounded)).foregroundStyle(.white).lineLimit(1)
                Spacer()
                Text(Format.total(a.bucket.total)).font(.system(size: 12, weight: .semibold, design: .rounded))
                    .monospacedDigit().foregroundStyle(.white)
            }
            GeometryReader { g in
                let w = g.size.width * CGFloat(Double(a.bucket.total) / max(peak, 1))
                let share = a.bucket.total == 0 ? 0 : CGFloat(Double(a.bucket.rx) / Double(a.bucket.total))
                HStack(spacing: 0) {
                    Rectangle().fill(Theme.down).frame(width: w * share)
                    Rectangle().fill(Theme.up).frame(width: w * (1 - share))
                }
                .frame(height: 4).clipShape(Capsule())
            }.frame(height: 4)
            HStack(spacing: 8) {
                Text("↓ " + Format.total(a.bucket.rx)).foregroundStyle(Theme.downA)
                Text("↑ " + Format.total(a.bucket.tx)).foregroundStyle(Theme.upA)
            }.font(.system(size: 9, weight: .medium)).monospacedDigit()
        }
    }
}
