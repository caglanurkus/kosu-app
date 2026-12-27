import KosuCore
import SwiftUI

/// Shows the animation and offers it as a GIF or a video.
struct ShareView: View {
    let run: RunSummary
    let stage: Int

    @Environment(\.dismiss) private var dismiss
    @Environment(\.wornItems) private var worn
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var files: ShareRenderer.Files?
    @State private var hasFailed = false
    @State private var attempt = 0

    private let shape: RouteShape?

    init(run: RunSummary, stage: Int) {
        self.run = run
        self.stage = stage
        shape = RouteShape(points: run.points)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    preview
                    buttons
                    Text("Harita, yer adı ve tarih görünmez. Rotanın yalnızca şekli görünür.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(24)
            }
            .scrollBounceBehavior(.basedOnSize)
            .navigationTitle("Koşunu paylaş")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Kapat") { dismiss() } }
            }
        }
        .environment(\.colorScheme, .dark)
        .preferredColorScheme(.dark)
        .task(id: attempt) { await prepare() }
    }

    private var preview: some View {
        TimelineView(.animation(minimumInterval: ShareCardView.frameDelay, paused: reduceMotion)) { timeline in
            let tick = Int(timeline.date.timeIntervalSinceReferenceDate / ShareCardView.frameDelay)
            let last = ShareCardView.frameCount - 1
            GeometryReader { space in
                ShareCardView(run: run, shape: shape, stage: stage, worn: worn, frame: reduceMotion ? last : tick % ShareCardView.frameCount)
                    .scaleEffect(space.size.width / ShareCardView.side, anchor: .topLeading)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(.rect(cornerRadius: 24))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Koşunun hareketli görseli")
    }

    @ViewBuilder
    private var buttons: some View {
        if let files {
            VStack(spacing: 12) {
                link("GIF paylaş", "photo.stack.fill", files.gif)
                    .buttonStyle(.borderedProminent)
                    .tint(CharacterPalette(stage: stage).accent)
                    .foregroundStyle(.black)
                link("Video paylaş", "video.fill", files.video)
                    .buttonStyle(.bordered)
                    .tint(.white)
                Text("Instagram için videoyu seç.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .controlSize(.large)
        } else if hasFailed {
            VStack(spacing: 12) {
                Text("Görsel hazırlanamadı.")
                Button("Yeniden dene") { attempt += 1 }
                    .buttonStyle(.bordered)
            }
        } else {
            ProgressView("Hazırlanıyor…")
                .frame(minHeight: 120)
        }
    }

    private func link(_ title: String, _ icon: String, _ file: URL) -> some View {
        ShareLink(item: file) {
            Label(title, systemImage: icon).frame(maxWidth: .infinity)
        }
    }

    private func prepare() async {
        hasFailed = false
        do {
            files = try await ShareRenderer.makeFiles(for: run, stage: stage, worn: worn)
        } catch {
            if !Task.isCancelled { hasFailed = true }
        }
    }
}
