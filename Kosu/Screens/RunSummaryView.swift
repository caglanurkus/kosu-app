import KosuCore
import SwiftUI

struct RunSummaryView: View {
    let summary: RunSummary
    let saved: Bool
    let stage: Int
    /// True when opened later, from the history.
    var isPast = false
    let onDone: () -> Void

    @State private var isFlying = false
    @State private var isSharing = false

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                AnimatedCharacterView(mood: saved ? .dancing : .awake, stage: stage)
                    .frame(maxWidth: 220)
                Text(title)
                    .font(isPast ? .title2.bold() : .largeTitle.bold())
                if let message {
                    Text(message)
                        .foregroundStyle(.secondary)
                }
                VStack(spacing: 0) {
                    Text(RunFormat.kilometers(summary.distanceMeters))
                        .font(.system(size: 72, weight: .black, design: .rounded))
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                    Text(summary.isEstimated ? "kilometre (tahmini)" : "kilometre")
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
                HStack {
                    metric(RunFormat.duration(summary.duration), "süre")
                    metric(RunFormat.pace(summary.paceSecondsPerKm), "ort. tempo /km")
                }
                if let path = FlyoverPath(points: summary.points) {
                    Button { isFlying = true } label: {
                        Label("3D turu izle", systemImage: "mountain.2.fill").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .tint(.white)
                    .fullScreenCover(isPresented: $isFlying) { FlyoverView(path: path, stage: stage) }
                }
                if saved {
                    Button { isSharing = true } label: {
                        Label("Koşunu paylaş", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .tint(.white)
                    .sheet(isPresented: $isSharing) { ShareView(run: summary, stage: stage) }
                }
                if saved { RunDetailsView(run: summary, accent: CharacterPalette(stage: stage).accent) }
            }
            .multilineTextAlignment(.center)
            .padding(24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Color(red: 0.06, green: 0.07, blue: 0.10).ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .safeAreaInset(edge: .bottom) {
            Button(action: onDone) {
                Text("Tamam").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(CharacterPalette(stage: stage).accent)
            .foregroundStyle(.black)
            .padding(24)
            .background(Color(red: 0.06, green: 0.07, blue: 0.10))
        }
    }

    private var title: String {
        if isPast { return RunFormat.date(summary.startedAt) }
        if saved { return "Ayağına sağlık!" }
        return summary.isSaveable ? "Koşu kaydedilemedi" : "Bu koşu kaydetmek için çok kısa"
    }

    private var message: String? {
        if saved { return nil }
        return summary.isSaveable
            ? "Uygulamayı yeniden açınca tekrar deneyebilirsin."
            : "En az 200 metre ve 1 dakika koşman gerekiyor."
    }

    private func metric(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text(label)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}
