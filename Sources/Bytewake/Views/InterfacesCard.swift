import SwiftUI

struct InterfacesCard: View {
    @ObservedObject var monitor: SpeedMonitor

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("CONNECTIONS").font(.system(size: 10, weight: .bold)).tracking(1.4).foregroundStyle(Theme.textDim)
            if monitor.interfaces.isEmpty {
                Text("No active interfaces").font(.system(size: 12)).foregroundStyle(Theme.textDim)
            }
            ForEach(monitor.interfaces) { i in
                Button { monitor.toggle(i.name) } label: { row(i) }.buttonStyle(.plain)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
    }

    private func row(_ i: InterfaceInfo) -> some View {
        HStack(spacing: 10) {
            Image(systemName: i.kind.symbol)
                .font(.system(size: 12, weight: .semibold))
                .frame(width: 26, height: 26)
                .background(Circle().fill(Color.white.opacity(0.08)))
                .foregroundStyle(i.enabled ? AnyShapeStyle(Theme.down) : AnyShapeStyle(Theme.textDim))
            VStack(alignment: .leading, spacing: 1) {
                Text(i.kind.rawValue).font(.system(size: 12, weight: .semibold, design: .rounded)).foregroundStyle(.white)
                Text(i.name).font(.system(size: 9)).foregroundStyle(Theme.textDim)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 1) {
                Text("↓ " + Format.speedString(i.down)).foregroundStyle(Theme.downA)
                Text("↑ " + Format.speedString(i.up)).foregroundStyle(Theme.upA)
            }
            .font(.system(size: 10, weight: .medium)).monospacedDigit()
            Image(systemName: i.enabled ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 14)).foregroundStyle(i.enabled ? Color.white : Theme.textDim)
        }
        .opacity(i.enabled ? 1 : 0.5)
        .contentShape(Rectangle())
        .help("Click to include or exclude this connection")
    }
}
