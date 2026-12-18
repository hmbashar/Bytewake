import SwiftUI

struct PopoverView: View {
    @ObservedObject var monitor: SpeedMonitor
    @ObservedObject var usage: UsageStore
    @ObservedObject var budget: BudgetStore
    @ObservedObject var settings: AppSettings
    @ObservedObject var apps: AppUsageStore
    @StateObject private var nav = NavState()
    private var tab: Int { nav.tab }

    private var chartMax: Double {
        let m = monitor.history.map { max($0.down, $0.up) }.max() ?? 0
        return max(m * 1.15, 50_000)
    }

    var body: some View {
        VStack(spacing: 8) {
            header
            tabs
            if tab == 0 {
                speedCard(title: "DOWNLOAD", symbol: "arrow.down", value: monitor.down,
                          gradient: Theme.down, tint: Theme.downA, series: monitor.history.map(\.down))
                speedCard(title: "UPLOAD", symbol: "arrow.up", value: monitor.up,
                          gradient: Theme.up, tint: Theme.upA, series: monitor.history.map(\.up))
                stats
                usageCard
                InterfacesCard(monitor: monitor)
                BudgetCard(budget: budget)
            } else if tab == 1 {
                AppsView(store: apps)
            } else if tab == 2 {
                ReportView(usage: usage)
            } else {
                SettingsView(settings: settings)
            }
        }
        .padding(12)
        .frame(width: 340)
        .background(Theme.background)
        .preferredColorScheme(.dark)
    }

    private var tabs: some View {
        HStack(spacing: 4) {
            ForEach(Array(["Live", "Apps", "Report", "Settings"].enumerated()), id: \.offset) { i, name in
                Button { withAnimation(.easeOut(duration: 0.15)) { nav.tab = i } } label: {
                    Text(name).font(.system(size: 12, weight: .semibold, design: .rounded))
                        .frame(maxWidth: .infinity).padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(tab == i ? Color.white.opacity(0.14) : .clear))
                        .foregroundStyle(tab == i ? .white : Theme.textDim)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.panel))
    }

    private var header: some View {
        HStack {
            HStack(spacing: 8) {
                Image(systemName: "waveform.path.ecg")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.down)
                Text("Bytewake")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
            }
            Spacer()
            HStack(spacing: 5) {
                Circle().fill(Color.green).frame(width: 6, height: 6)
                Text("LIVE").font(.system(size: 10, weight: .bold)).tracking(1.2)
                    .foregroundStyle(Theme.textDim)
            }
            Button { NSApp.terminate(nil) } label: {
                Image(systemName: "power").font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.textDim)
            }
            .buttonStyle(.plain)
            .help("Quit Bytewake")
        }
    }

    private func speedCard(title: String, symbol: String, value: Double,
                           gradient: LinearGradient, tint: Color, series: [Double]) -> some View {
        let (num, unit) = Format.speed(value)
        return VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline) {
                Image(systemName: symbol).font(.system(size: 11, weight: .heavy)).foregroundStyle(gradient)
                Text(title).font(.system(size: 10, weight: .bold)).tracking(1.4).foregroundStyle(Theme.textDim)
                Spacer()
            }
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(num)
                    .font(.system(size: 26, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                Text(unit)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.textDim)
            }
            AreaChart(values: series, maxValue: chartMax, gradient: gradient, tint: tint)
                .frame(height: 26)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
    }

    private var usageCard: some View {
        let u = usage.summary
        return VStack(alignment: .leading, spacing: 6) {
            Text("DATA USAGE").font(.system(size: 10, weight: .bold)).tracking(1.4).foregroundStyle(Theme.textDim)
            HStack(spacing: 0) {
                usageColumn("Today", u.today)
                usageColumn("7 days", u.week)
                usageColumn("This month", u.month)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
    }

    private func usageColumn(_ title: String, _ b: UsageBucket) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.system(size: 10, weight: .medium)).foregroundStyle(Theme.textDim)
            Text(Format.total(b.total))
                .font(.system(size: 17, weight: .semibold, design: .rounded)).monospacedDigit()
                .foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.7)
            HStack(spacing: 6) {
                Text("↓ " + Format.total(b.rx)).foregroundStyle(Theme.downA)
                Text("↑ " + Format.total(b.tx)).foregroundStyle(Theme.upA)
            }
            .font(.system(size: 9, weight: .medium)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var stats: some View {
        HStack(spacing: 10) {
            stat("PEAK ↓", Format.speedString(monitor.peakDown))
            stat("PEAK ↑", Format.speedString(monitor.peakUp))
            stat("SESSION", Format.total(monitor.sessionDown + monitor.sessionUp))
        }
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label).font(.system(size: 9, weight: .bold)).tracking(1.1).foregroundStyle(Theme.textDim)
            Text(value).font(.system(size: 12, weight: .semibold, design: .rounded)).monospacedDigit()
                .foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
    }
}
