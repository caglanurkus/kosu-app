import KosuCore
import SwiftUI

struct RunSummaryView: View {
    let summary: RunSummary
    let saved: Bool
    let stage: Int
    let onDone: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                AnimatedCharacterView(mood: saved ? .dancing : .awake, stage: stage)
                    .frame(maxWidth: 220)
                Text(title)
                    .font(.largeTitle.bold())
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
            }
            .multilineTextAlignment(.center)
            .padding(24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            Button(action: onDone) {
                Text("Tamam").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(CharacterPalette(stage: stage).body)
            .foregroundStyle(.black)
            .padding(24)
        }
    }

    private var title: String {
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
