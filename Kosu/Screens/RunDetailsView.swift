import Charts
import KosuCore
import SwiftUI

/// Kilometer times and charts of one run. Shows nothing for runs without a route.
struct RunDetailsView: View {
    let run: RunSummary
    let accent: Color

    @State private var splits: [Split] = []
    @State private var profile: [ProfilePoint] = []

    var body: some View {
        VStack(spacing: 16) {
            if !splits.isEmpty { splitTable }
            if !profile.isEmpty {
                card("Tempo") { paceChart }
                card("Yükseklik") { heightChart }
            }
        }
        .task {
            let run = run
            (splits, profile) = await Task.detached { (RunStats.splits(run), RunStats.profile(run)) }.value
        }
    }

    // MARK: Kilometers

    private var splitTable: some View {
        let fastest = splits.map(\.paceSecondsPerKm).min() ?? 1
        return card("Kilometreler") {
            Grid(horizontalSpacing: 12, verticalSpacing: 10) {
                ForEach(splits, id: \.kilometer) { split in
                    GridRow {
                        Text(label(split))
                            .gridColumnAlignment(.leading)
                            .accessibilityLabel(spoken(split))
                        GeometryReader { space in
                            Capsule()
                                .fill(accent.opacity(split.paceSecondsPerKm == fastest ? 1 : 0.5))
                                // The faster, the longer.
                                .frame(width: space.size.width * fastest / split.paceSecondsPerKm)
                        }
                        .frame(height: 10)
                        .accessibilityHidden(true)
                        Text(RunFormat.pace(split.paceSecondsPerKm))
                            .bold()
                            .gridColumnAlignment(.trailing)
                            .accessibilityHidden(true)
                    }
                }
            }
            .monospacedDigit()
        }
    }

    /// The number of a full kilometer, or the length of a shorter last one.
    private func label(_ split: Split) -> String {
        split.meters > 999 ? "\(split.kilometer)" : RunFormat.kilometers(split.meters)
    }

    private func spoken(_ split: Split) -> String {
        let name = split.meters > 999 ? "\(split.kilometer). kilometre" : "Son \(label(split)) kilometre"
        return "\(name), tempo \(RunFormat.pace(split.paceSecondsPerKm))"
    }

    // MARK: Charts

    private var paceChart: some View {
        let paces = profile.map(\.paceSecondsPerKm)
        // At least a minute tall, so small changes do not look dramatic.
        let middle = (paces.min()! + paces.max()!) / 2
        let half = max(30, (paces.max()! - paces.min()!) / 2 * 1.1)
        return Chart(profile, id: \.meters) { point in
            LineMark(x: .value("Kilometre", point.meters / 1_000), y: .value("Tempo", point.paceSecondsPerKm))
                .foregroundStyle(accent)
        }
        // Upside down: faster is higher.
        .chartYScale(domain: [middle + half, middle - half])
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { value in
                AxisGridLine()
                AxisValueLabel { Text(RunFormat.pace(value.as(Double.self))) }
            }
        }
        .chartXAxis { kilometerAxis }
        .chartXScale(domain: 0...(profile.last!.meters / 1_000))
        .frame(height: 160)
    }

    private var heightChart: some View {
        let heights = profile.map(\.altitude)
        let low = heights.min()!
        let high = max(heights.max()!, low + 20)
        return Chart(profile, id: \.meters) { point in
            AreaMark(
                x: .value("Kilometre", point.meters / 1_000),
                yStart: .value("Taban", low - 5), yEnd: .value("Yükseklik", point.altitude)
            )
            .foregroundStyle(accent.opacity(0.35))
            LineMark(x: .value("Kilometre", point.meters / 1_000), y: .value("Yükseklik", point.altitude))
                .foregroundStyle(accent)
        }
        .chartYScale(domain: (low - 5)...(high + 5))
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { value in
                AxisGridLine()
                AxisValueLabel { Text("\(Int(value.as(Double.self) ?? 0)) m") }
            }
        }
        .chartXAxis { kilometerAxis }
        .chartXScale(domain: 0...(profile.last!.meters / 1_000))
        .frame(height: 140)
    }

    private var kilometerAxis: some AxisContent {
        AxisMarks(values: .automatic(desiredCount: 5)) { value in
            AxisGridLine()
            AxisValueLabel {
                Text("\((value.as(Double.self) ?? 0).formatted(.number.locale(Locale(identifier: "tr_TR")))) km")
            }
        }
    }

    private func card(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title).font(.headline)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.white.opacity(0.07), in: .rect(cornerRadius: 20))
    }
}
