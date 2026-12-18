import SwiftUI
import AppKit

struct ReportView: View {
    @ObservedObject var usage: UsageStore
    @StateObject private var st = ReportState()
    private var month: Date { st.month }
    private var selected: Int? { st.selected }

    private var days: [UsageStore.DayUsage] { usage.dailyUsage(in: month) }
    private var monthTotal: UsageBucket {
        days.reduce(into: UsageBucket()) { $0.rx &+= $1.bucket.rx; $0.tx &+= $1.bucket.tx }
    }
    private var isCurrentMonth: Bool {
        Calendar.current.isDate(month, equalTo: Date(), toGranularity: .month)
    }
    private var title: String {
        let f = DateFormatter(); f.dateFormat = "LLLL yyyy"; return f.string(from: month)
    }

    var body: some View {
        VStack(spacing: 8) {
            monthBar
            totals
            chart
            detail
            Button(action: exportCSV) {
                Label("Export CSV", systemImage: "square.and.arrow.up")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .frame(maxWidth: .infinity).padding(.vertical, 9)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.panel))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.stroke))
                    .foregroundStyle(.white)
            }
            .buttonStyle(.plain)
        }
    }

    private var monthBar: some View {
        HStack {
            navButton("chevron.left", enabled: canGoBack) { shift(-1) }
            Spacer()
            Text(title).font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundStyle(.white)
            Spacer()
            navButton("chevron.right", enabled: !isCurrentMonth) { shift(1) }
        }
    }

    private func navButton(_ icon: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 12, weight: .bold))
                .frame(width: 28, height: 28)
                .background(Circle().fill(Theme.panel))
                .overlay(Circle().stroke(Theme.stroke))
                .foregroundStyle(.white.opacity(enabled ? 1 : 0.25))
        }
        .buttonStyle(.plain).disabled(!enabled)
    }

    private var totals: some View {
        HStack(spacing: 10) {
            tile("TOTAL", Format.total(monthTotal.total), AnyShapeStyle(.white))
            tile("DOWNLOAD", Format.total(monthTotal.rx), AnyShapeStyle(Theme.down))
            tile("UPLOAD", Format.total(monthTotal.tx), AnyShapeStyle(Theme.up))
        }
    }

    private func tile(_ label: String, _ value: String, _ style: AnyShapeStyle) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label).font(.system(size: 9, weight: .bold)).tracking(1.1).foregroundStyle(Theme.textDim)
            Text(value).font(.system(size: 14, weight: .semibold, design: .rounded)).monospacedDigit()
                .foregroundStyle(style).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10).padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.stroke))
    }

    private var chart: some View {
        let peak = max(Double(days.map { $0.bucket.total }.max() ?? 0), 1)
        return HStack(alignment: .bottom, spacing: 3) {
            ForEach(days) { d in
                let h = CGFloat(Double(d.bucket.total) / peak)
                let txShare = d.bucket.total == 0 ? 0 : CGFloat(Double(d.bucket.tx) / Double(d.bucket.total))
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    VStack(spacing: 0) {
                        Rectangle().fill(Theme.up).frame(height: max(h * 72 * txShare, d.bucket.tx > 0 ? 1 : 0))
                        Rectangle().fill(Theme.down).frame(height: max(h * 72 * (1 - txShare), d.bucket.rx > 0 ? 1 : 0))
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 2.5, style: .continuous))
                    .opacity(selected == nil || selected == d.day ? 1 : 0.45)
                    Rectangle().fill(selected == d.day ? Color.white : Color.white.opacity(0.12))
                        .frame(height: 2).padding(.top, 3)
                }
                .frame(maxWidth: .infinity).frame(height: 80)
                .contentShape(Rectangle())
                .onTapGesture { st.selected = d.day }
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.stroke))
    }

    private var detail: some View {
        let d = days.first { $0.day == selected }
        let hours = d.map { usage.hourlyUsage(day: $0.key) } ?? []
        let hp = max(Double(hours.map { $0.total }.max() ?? 0), 1)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(d.map { "\(shortMonth) \($0.day)" } ?? "Tap a day")
                    .font(.system(size: 12, weight: .semibold, design: .rounded)).foregroundStyle(.white)
                Spacer()
                if let b = d?.bucket {
                    Text("↓ \(Format.total(b.rx))").foregroundStyle(Theme.downA)
                    Text("↑ \(Format.total(b.tx))").foregroundStyle(Theme.upA)
                }
            }
            .font(.system(size: 11, weight: .medium)).monospacedDigit()
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(0..<hours.count, id: \.self) { h in
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(Theme.down.opacity(hours[h].total == 0 ? 0.12 : 1))
                        .frame(height: max(CGFloat(Double(hours[h].total) / hp) * 26, 2))
                }
            }
            .frame(height: 28, alignment: .bottom)
            HStack {
                Text("00h"); Spacer(); Text("12h"); Spacer(); Text("23h")
            }
            .font(.system(size: 8, weight: .medium)).foregroundStyle(Theme.textDim)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.stroke))
    }

    private var shortMonth: String {
        let f = DateFormatter(); f.dateFormat = "MMM"; return f.string(from: month)
    }

    private var canGoBack: Bool {
        guard let e = usage.earliestMonth else { return false }
        return month > (Calendar.current.dateInterval(of: .month, for: e)?.start ?? e)
    }

    private func shift(_ by: Int) {
        if let m = Calendar.current.date(byAdding: .month, value: by, to: month) {
            st.month = m
            st.selected = isCurrentMonth ? Calendar.current.component(.day, from: Date()) : nil
        }
    }

    private func exportCSV() {
        let panel = NSSavePanel()
        let f = DateFormatter(); f.dateFormat = "yyyy-MM"
        panel.nameFieldStringValue = "bytewake-\(f.string(from: month)).csv"
        panel.allowedContentTypes = [.commaSeparatedText]
        NSApp.activate(ignoringOtherApps: true)
        if panel.runModal() == .OK, let url = panel.url {
            try? usage.csv(for: month).write(to: url, atomically: true, encoding: .utf8)
        }
    }
}

/// ObservableObject state holders (the @State macro needs full Xcode, so we avoid it).
final class ReportState: ObservableObject {
    @Published var month = (Calendar.current.dateInterval(of: .month, for: Date())?.start ?? Date())
    @Published var selected: Int? = Calendar.current.component(.day, from: Date())
}

final class NavState: ObservableObject {
    @Published var tab = 0
}
