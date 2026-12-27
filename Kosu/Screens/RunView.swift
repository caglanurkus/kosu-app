import KosuCore
import SwiftUI

/// The run on screen: countdown, live numbers, then the summary.
struct RunView: View {
    let model: AppModel
    let session: RunSession

    @Environment(\.dismiss) private var dismiss
    @State private var isAskingToFinish = false
    @State private var celebratedKilometer: Int?

    var body: some View {
        Group {
            switch session.phase {
            case .preparing:
                ProgressView()
            case .countdown(let number):
                countdown(number)
            case .active:
                live
            case .finished(let summary, let saved):
                RunSummaryView(summary: summary, saved: saved, stage: stage) { dismiss() }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 0.06, green: 0.07, blue: 0.10).ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .celebrating(model)
        .task { await session.start() }
        // The saved run may bring badges.
        .task(id: isSaved) { if isSaved { await model.refresh() } }
        .interactiveDismissDisabled()
    }

    private var stage: Int { model.level.stage }

    private var isSaved: Bool {
        if case .finished(_, saved: true) = session.phase { true } else { false }
    }

    private var accent: Color { CharacterPalette(stage: stage).accent }

    private func countdown(_ number: Int) -> some View {
        VStack(spacing: 32) {
            Spacer()
            Text("\(number)")
                .font(.system(size: 180, weight: .black, design: .rounded))
                .foregroundStyle(accent)
                .contentTransition(.numericText(countsDown: true))
                .animation(.snappy, value: number)
                .sensoryFeedback(.impact, trigger: number)
            Text("Hazır ol!")
                .font(.title2)
            Spacer()
            Button("Vazgeç") { dismiss() }
                .controlSize(.large)
                .tint(.white)
                .padding(24)
        }
    }

    private var live: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 0) {
                    Text(RunFormat.kilometers(session.tracker.distanceMeters))
                        .font(.system(size: 96, weight: .black, design: .rounded))
                        .monospacedDigit()
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                    Text("kilometre")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)

                TimelineView(.periodic(from: session.tracker.startedAt, by: 1)) { _ in
                    let duration = session.tracker.activeDuration(at: .now)
                    let kilometers = session.tracker.distanceMeters / 1_000
                    HStack {
                        metric(RunFormat.duration(duration), "süre")
                        // Pace jumps around over the first meters.
                        metric(RunFormat.pace(kilometers >= 0.05 ? duration / kilometers : nil), "ort. tempo /km")
                    }
                }

                AnimatedCharacterView(mood: session.tracker.isPaused ? .awake : .running, stage: stage)
                    .frame(maxWidth: 220)
                    .padding(.top, 36)
                    .overlay(alignment: .top) { kilometerBadge }

                if let note {
                    Text(note)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) { controls }
        .onChange(of: session.completedKilometers) { _, kilometer in
            withAnimation(.bouncy) { celebratedKilometer = kilometer }
        }
        .task(id: celebratedKilometer) {
            guard celebratedKilometer != nil else { return }
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            withAnimation { celebratedKilometer = nil }
        }
        .sensoryFeedback(.success, trigger: session.completedKilometers)
        .confirmationDialog("Koşuyu bitirelim mi?", isPresented: $isAskingToFinish, titleVisibility: .visible) {
            Button("Bitir") { Task { await session.finish() } }
            Button("Koşmaya devam", role: .cancel) {}
        }
    }

    @ViewBuilder
    private var kilometerBadge: some View {
        if let celebratedKilometer {
            Text("\(celebratedKilometer). km tamam!")
                .font(.title2.bold())
                .foregroundStyle(.black)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(accent, in: .capsule)
                .transition(.scale.combined(with: .opacity))
        }
    }

    private func metric(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .monospacedDigit()
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text(label)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private var note: String? {
        if session.tracker.isPaused { return "Duraklatıldı. Bu süre sayılmıyor." }
        switch session.access {
        case .denied: return "Konum izni kapalı. Mesafe, koşu bitince adımlarından tahmin edilecek."
        case .approximate: return "Kesin Konum kapalı. Mesafe, koşu bitince adımlarından tahmin edilecek."
        case .precise: return session.tracker.points.isEmpty ? "GPS aranıyor…" : nil
        }
    }

    private var controls: some View {
        HStack(spacing: 16) {
            Button {
                session.tracker.isPaused ? session.resume() : session.pause()
            } label: {
                Label(
                    session.tracker.isPaused ? "Devam" : "Duraklat",
                    systemImage: session.tracker.isPaused ? "play.fill" : "pause.fill"
                )
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(accent)
            .foregroundStyle(.black)

            Button { isAskingToFinish = true } label: {
                Label("Bitir", systemImage: "stop.fill").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(.white)
        }
        .controlSize(.large)
        .disabled(session.isFinishing)
        .padding(24)
        .background(Color(red: 0.06, green: 0.07, blue: 0.10))
    }
}
