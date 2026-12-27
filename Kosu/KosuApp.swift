import KosuCore
import SwiftUI

@main
struct KosuApp: App {
    var body: some Scene {
        WindowGroup {
            StartView()
        }
    }
}

/// Placeholder until the home screen exists.
private struct StartView: View {
    private let level = Level(totalSteps: 0)

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "figure.run")
                .font(.system(size: 72))
                .accessibilityHidden(true)
            Text("Seviye \(level.number)")
                .font(.title.bold())
            Text("Karakterin yakında burada olacak.")
                .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
        .padding()
    }
}
