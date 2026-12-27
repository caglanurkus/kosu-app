import KosuCore
import SwiftUI

struct HomeView: View {
    let model: AppModel

    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var session: RunSession?
    @State private var shownRun: RunSummary?

    var body: some View {
        NavigationStack {
            home
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        NavigationLink { HistoryView(model: model) } label: {
                            Label("Koşuların", systemImage: "chart.bar.fill")
                        }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        NavigationLink { SettingsView(model: model) } label: {
                            Label("Ayarlar", systemImage: "gearshape.fill")
                        }
                    }
                }
        }
        .celebrating(model, isActive: session == nil && shownRun == nil)
        .fullScreenCover(item: $session, onDismiss: { Task { await model.refresh() } }) { session in
            RunView(model: model, session: session)
        }
        .fullScreenCover(item: $shownRun) { run in
            RunSummaryView(summary: run, saved: true, stage: model.level.stage, isPast: true) { shownRun = nil }
        }
        .alert("Yarım kalan koşun var", isPresented: .constant(model.unfinishedRun != nil && session == nil)) {
            Button("Kaydet") {
                guard let draft = model.takeUnfinishedRun() else { return }
                let recovered = model.makeRunSession()
                Task {
                    await recovered.recover(draft)
                    session = recovered
                }
            }
            // No destructive role: iOS would add a Cancel button, and the next run would replace the draft.
            Button("Sil") { model.discardUnfinishedRun() }
        } message: {
            Text("Uygulama koşu bitmeden kapanmış. Son kayda kadar olan kısmı saklayabilirsin.")
        }
    }

    private var home: some View {
        ScrollView {
            VStack(spacing: 20) {
                levelHeader
                AnimatedCharacterView(mood: model.mood, stage: model.level.stage)
                    .frame(maxWidth: 260)
                if model.motionDenied {
                    permissionCard
                } else {
                    steps
                }
                let cards = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
                cards {
                    if let run = model.lastRun { lastRunCard(run) }
                    badgesCard
                }
            }
            .padding(24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(backdrop)
        .safeAreaInset(edge: .bottom) {
            Button { session = model.makeRunSession() } label: {
                Text("Koşuya başla").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(24)
            .background(backdrop)
        }
    }

    private var tint: Color { CharacterPalette(stage: model.level.stage).accent }

    /// Opaque, so text scrolling under the button stays hidden.
    private var backdrop: some View {
        Color(.systemBackground).overlay(tint.opacity(0.12)).ignoresSafeArea()
    }

    private var levelHeader: some View {
        VStack(spacing: 8) {
            Text("Seviye \(model.level.number)")
                .font(.title.bold())
            ProgressView(value: Double(model.level.stepsIntoLevel), total: Double(model.level.stepsForNext))
                .tint(tint)
                .frame(maxWidth: 180)
                .accessibilityHidden(true)
            Text("Sonraki seviyeye \((model.level.stepsForNext - model.level.stepsIntoLevel).inTurkish) adım")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
        .accessibilityElement(children: .combine)
    }

    private var steps: some View {
        VStack(spacing: 12) {
            VStack(spacing: 0) {
                Text(model.todaySteps.inTurkish)
                    .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text("/ \(model.goal.inTurkish) adım")
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement()
            .accessibilityLabel("Bugün \(model.todaySteps.inTurkish) adım, hedef \(model.goal.inTurkish)")
            ProgressView(value: min(1, Double(model.todaySteps) / Double(model.goal)))
                .scaleEffect(y: 2.5)
                .tint(tint)
                .padding(.vertical, 4)
                .accessibilityHidden(true)
            Text(cheer)
                .multilineTextAlignment(.center)
            if model.readFailed {
                Text("Adımlar şu an okunamadı. Uygulamayı yeniden açınca tekrar denenecek.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private func lastRunCard(_ run: RunSummary) -> some View {
        Button { shownRun = run } label: {
            card("Son koşun", "\(RunFormat.kilometers(run.distanceMeters)) km")
        }
        .buttonStyle(.plain)
    }

    private var badgesCard: some View {
        NavigationLink { BadgesView(model: model) } label: {
            card("Rozetlerin", "\(model.earnedBadges.count) / \(Badge.allCases.count)")
        }
        .buttonStyle(.plain)
    }

    private func card(_ title: String, _ value: String) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text(value).font(.headline)
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right").foregroundStyle(.secondary)
        }
        .padding()
        .background(.background, in: .rect(cornerRadius: 20))
        .contentShape(.rect)
    }

    private var permissionCard: some View {
        VStack(spacing: 12) {
            Text("Adımlarını görebilmem için hareket iznini aç")
                .font(.headline)
                .multilineTextAlignment(.center)
            Button("Ayarlar'ı aç") {
                openURL(URL(string: UIApplication.openSettingsURLString)!)
            }
            .buttonStyle(.bordered)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(.background, in: .rect(cornerRadius: 20))
    }

    private var cheer: String {
        switch model.mood {
        case .sleeping: "Şşş, uyuyor. Biraz yürürsen uyanır."
        case .awake: "Uyandı! Yarı yola az kaldı."
        case .walking: "Güzel gidiyorsun, birlikte yürüyoruz."
        case .dancing: "Hedef tamam! Bu dans senin için."
        case .running: "Koşuyoruz!"
        }
    }
}
