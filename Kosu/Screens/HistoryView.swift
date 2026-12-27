import Charts
import KosuCore
import SwiftUI

/// Past runs, weekly distance and personal records.
struct HistoryView: View {
    let model: AppModel

    private static let weeksShown = 8

    private struct Week: Identifiable {
        let start: DayKey
        let label: String
        let kilometers: Double
        var id: DayKey { start }
    }

    @State private var runs: [RunSummary]?
    @State private var records: RunRecords?
    @State private var shownRun: RunSummary?
    @State private var runToDelete: RunSummary?
    @State private var loadFailed = false
    @State private var deleteFailed = false

    var body: some View {
        Group {
            if loadFailed {
                ContentUnavailableView(
                    "Koşular okunamadı", systemImage: "exclamationmark.triangle",
                    description: Text("Uygulamayı kapatıp yeniden açmayı dene.")
                )
            } else if let runs {
                if runs.isEmpty { empty } else { list(runs) }
            } else {
                ProgressView()
            }
        }
        .navigationTitle("Koşuların")
        .task { await load() }
        // Worked out again after a delete, away from the main thread.
        .task(id: runs?.count) {
            guard let runs else { return }
            let found = await Task.detached { RunStats.records(runs) }.value
            if !Task.isCancelled { records = found }
        }
        .fullScreenCover(item: $shownRun) { run in
            RunSummaryView(summary: run, saved: true, stage: model.level.stage, isPast: true) { shownRun = nil }
        }
        .alert("Koşu silinemedi", isPresented: $deleteFailed) {}
    }

    private var tint: Color { CharacterPalette(stage: model.level.stage).accent }

    private var empty: some View {
        VStack(spacing: 16) {
            AnimatedCharacterView(mood: .awake, stage: model.level.stage)
                .frame(maxWidth: 200)
            Text("Henüz koşu yok. İlk koşunda karakterin de seninle gelir.")
                .multilineTextAlignment(.center)
        }
        .padding(24)
    }

    private func list(_ runs: [RunSummary]) -> some View {
        List {
            Section("Haftalık kilometre") { weekChart(runs) }
            if let records, records.longest != nil {
                Section("Rekorların") {
                    record("En uzun koşu", records.longest, in: runs) { "\(RunFormat.kilometers($0)) km" }
                    record("En hızlı 1 km", records.fastest1k, in: runs, RunFormat.duration)
                    record("En hızlı 5 km", records.fastest5k, in: runs, RunFormat.duration)
                }
            }
            Section("Bütün koşular") {
                ForEach(runs) { run in
                    row(run)
                        .swipeActions {
                            // No destructive role: the row must stay until the question is answered.
                            Button("Sil") { runToDelete = run }.tint(.red)
                        }
                }
            }
        }
        .alert("Bu koşu silinsin mi?", isPresented: Binding(get: { runToDelete != nil }, set: { if !$0 { runToDelete = nil } }), presenting: runToDelete) { run in
            Button("Sil", role: .destructive) { delete(run) }
            Button("Vazgeç", role: .cancel) {}
        } message: { run in
            Text("\(RunFormat.date(run.startedAt)), \(RunFormat.kilometers(run.distanceMeters)) km. Geri alınamaz.")
        }
    }

    private func row(_ run: RunSummary) -> some View {
        Button { shownRun = run } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(RunFormat.date(run.startedAt))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Text("\(RunFormat.kilometers(run.distanceMeters)) km\(run.isEstimated ? " (tahmini)" : "")")
                        .font(.title3.bold())
                    Text("\(RunFormat.duration(run.duration)) · \(RunFormat.pace(run.paceSecondsPerKm)) /km")
                        .font(.subheadline)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
            }
            .monospacedDigit()
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func record(_ title: String, _ record: RunRecords.Record?, in runs: [RunSummary], _ format: @escaping (Double) -> String) -> some View {
        if let record, let run = runs.first(where: { $0.id == record.runID }) {
            Button { shownRun = run } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                        Text(RunFormat.shortDate(run.startedAt))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(format(record.value)).bold().monospacedDigit()
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
    }

    private func weekChart(_ runs: [RunSummary]) -> some View {
        let weeks = lastWeeks(runs)
        let thisWeek = weeks.last?.kilometers ?? 0
        return VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                Text("\(RunFormat.kilometers(thisWeek * 1_000)) km")
                    .font(.system(.title, design: .rounded, weight: .heavy))
                Text("bu hafta").foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            Chart(weeks) { week in
                BarMark(x: .value("Hafta", week.label), y: .value("Kilometre", week.kilometers))
                    .foregroundStyle(tint.opacity(week.start == weeks.last?.start ? 1 : 0.5))
                    .cornerRadius(4)
                    .accessibilityLabel("\(week.label) haftası")
                    .accessibilityValue("\(RunFormat.kilometers(week.kilometers * 1_000)) kilometre")
            }
            .chartXAxis {
                AxisMarks { _ in AxisValueLabel().font(.caption2) }
            }
            .chartYAxis { AxisMarks(values: .automatic(desiredCount: 3)) }
            .frame(height: 150)
        }
        .padding(.vertical, 6)
    }

    /// The last weeks up to now, also the ones without a run.
    private func lastWeeks(_ runs: [RunSummary]) -> [Week] {
        let calendar = Calendar.current
        let totals = Dictionary(uniqueKeysWithValues: RunStats.weeklyMeters(runs, calendar: calendar).map { ($0.weekStart, $0.meters) })
        let current = RunStats.weekStart(of: .now, calendar: calendar)
        return (0..<Self.weeksShown).reversed().map { back in
            let start = current.adding(days: -7 * back, calendar: calendar)
            return Week(
                start: start, label: RunFormat.shortDate(start.start(in: calendar)),
                kilometers: (totals[start] ?? 0) / 1_000
            )
        }
    }

    private func load() async {
        do { runs = try await model.loadRuns() } catch { loadFailed = true }
    }

    private func delete(_ run: RunSummary) {
        do {
            try model.deleteRun(id: run.id)
            withAnimation { runs?.removeAll { $0.id == run.id } }
        } catch {
            deleteFailed = true
        }
    }
}
