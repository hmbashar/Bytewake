import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: AppSettings

    var body: some View {
        VStack(spacing: 14) {
            card("SPEED UNITS") {
                segmented(["Bytes (MB/s)", "Bits (Mb/s)"], selected: settings.useBits ? 1 : 0) { settings.useBits = $0 == 1 }
            }
            card("MENU BAR") {
                segmented(MenuBarStyle.allCases.map(\.rawValue),
                          selected: MenuBarStyle.allCases.firstIndex(of: settings.style) ?? 0) {
                    settings.style = MenuBarStyle.allCases[$0]
                }
                Text(settings.menuBarText(down: 1_250_000, up: 84_000))
                    .font(.system(size: 12, weight: .medium, design: .rounded)).monospacedDigit()
                    .foregroundStyle(Theme.textDim)
            }
            card("GENERAL") {
                Toggle(isOn: $settings.launchAtLogin) {
                    Text("Launch at login").font(.system(size: 13, weight: .medium, design: .rounded)).foregroundStyle(.white)
                }
                .toggleStyle(.switch)
            }
            Text("Bytewake 0.2 · data stays on your Mac")
                .font(.system(size: 10)).foregroundStyle(Theme.textDim)
        }
    }

    private func card<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.system(size: 10, weight: .bold)).tracking(1.4).foregroundStyle(Theme.textDim)
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
    }

    private func segmented(_ names: [String], selected: Int, pick: @escaping (Int) -> Void) -> some View {
        HStack(spacing: 4) {
            ForEach(Array(names.enumerated()), id: \.offset) { i, n in
                Button { pick(i) } label: {
                    Text(n).font(.system(size: 11, weight: .semibold, design: .rounded))
                        .frame(maxWidth: .infinity).padding(.vertical, 7)
                        .background(RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(selected == i ? AnyShapeStyle(Theme.down) : AnyShapeStyle(Color.white.opacity(0.06))))
                        .foregroundStyle(selected == i ? Color.black.opacity(0.85) : Theme.textDim)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
