import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: AppSettings

    var body: some View {
        VStack(spacing: 8) {
            card("UNITS") {
                segmented(["Bytes (MB/s)", "Bits (Mb/s)"], selected: settings.useBits ? 1 : 0) { settings.useBits = $0 == 1 }
                label("Speed unit")
                segmented(["Auto", "K", "M", "G"], selected: [-1, 1, 2, 3].firstIndex(of: settings.speedScale) ?? 0) {
                    settings.speedScale = [-1, 1, 2, 3][$0]
                }
                label("Usage unit")
                segmented(["Auto", "MB", "GB", "TB"], selected: [-1, 2, 3, 4].firstIndex(of: settings.usageScale) ?? 0) {
                    settings.usageScale = [-1, 2, 3, 4][$0]
                }
                label("Size base")
                segmented(["1000 (KB)", "1024 (KiB)"], selected: settings.base1024 ? 1 : 0) { settings.base1024 = $0 == 1 }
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
            about
        }
    }

    private var about: some View {
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.4"
        return VStack(spacing: 3) {
            Text("Bytewake \(v)").font(.system(size: 12, weight: .semibold, design: .rounded)).foregroundStyle(.white)
            Text("Designed & developed by Md Abul Bashar").font(.system(size: 10)).foregroundStyle(Theme.textDim)
            Link("github.com/hmbashar/Bytewake", destination: URL(string: "https://github.com/hmbashar/Bytewake")!)
                .font(.system(size: 10, weight: .medium)).foregroundStyle(Theme.downA)
            Text("© 2026 Md Abul Bashar. All rights reserved.").font(.system(size: 9)).foregroundStyle(Theme.textDim)
            Text("Your data stays on your Mac.").font(.system(size: 9)).foregroundStyle(Theme.textDim)
        }
        .frame(maxWidth: .infinity)
    }

    private func label(_ t: String) -> some View {
        Text(t).font(.system(size: 10, weight: .medium)).foregroundStyle(Theme.textDim)
    }

    private func card<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.system(size: 10, weight: .bold)).tracking(1.4).foregroundStyle(Theme.textDim)
            content()
        }
        .padding(10)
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
