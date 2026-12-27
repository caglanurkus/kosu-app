import KosuCore
import SwiftUI

/// Something to celebrate once.
enum Celebration: Hashable {
    case badge(Badge)
    case level(Int)
}

extension View {
    /// Shows waiting celebrations over this screen, one after another.
    func celebrating(_ model: AppModel, isActive: Bool = true) -> some View {
        modifier(CelebrationLayer(model: model, isActive: isActive))
    }
}

private struct CelebrationLayer: ViewModifier {
    let model: AppModel
    let isActive: Bool

    func body(content: Content) -> some View {
        let current = isActive ? model.celebrations.first : nil
        content
            .accessibilityHidden(current != nil)
            .overlay {
                if let current {
                    CelebrationView(model: model, celebration: current)
                        .id(current)
                        .transition(.opacity)
                }
            }
            .animation(.easeOut(duration: 0.3), value: current)
    }
}

private struct CelebrationView: View {
    let model: AppModel
    let celebration: Celebration

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.wornItems) private var worn
    @State private var hasArrived = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text(heading)
                    .font(.title3.bold())
                    .foregroundStyle(tint)
                AnimatedCharacterView(mood: .dancing, stage: model.level.stage)
                    .environment(\.wornItems, shownItems)
                    .frame(maxWidth: 240)
                if case .badge(let badge) = celebration {
                    BadgeMedal(badge: badge)
                        .frame(width: 120)
                        .scaleEffect(hasArrived || reduceMotion ? 1 : 0.2)
                        .rotationEffect(.degrees(hasArrived || reduceMotion ? 0 : -160))
                }
                Text(title)
                    .font(.system(.largeTitle, design: .rounded, weight: .black))
                Text(message)
                    .foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(24)
            .padding(.top, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) { buttons }
        .background {
            Self.night.ignoresSafeArea()
            if !reduceMotion { Confetti(tint: tint).ignoresSafeArea() }
        }
        .environment(\.colorScheme, .dark)
        .accessibilityAddTraits(.isModal)
        .onAppear { withAnimation(.bouncy(duration: 0.8).delay(0.15)) { hasArrived = true } }
        .sensoryFeedback(.success, trigger: hasArrived)
    }

    private static let night = Color(red: 0.06, green: 0.07, blue: 0.10)
    private var tint: Color { CharacterPalette(stage: model.level.stage).accent }

    private var buttons: some View {
        VStack(spacing: 12) {
            Button { model.finishCelebration() } label: {
                Text(model.celebrations.count > 1 ? "Sıradaki" : "Harika!").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(tint)
            .foregroundStyle(.black)
            if model.celebrations.count > 1 {
                Button("Hepsini geç") { model.skipCelebrations() }.tint(.white)
            }
        }
        .controlSize(.large)
        .padding(24)
        .background(Self.night)
    }

    /// A new item is shown on the character even when its place was taken.
    private var shownItems: [ItemSlot: Badge] {
        guard case .badge(let badge) = celebration, let slot = badge.item?.slot else { return worn }
        return worn.merging([slot: badge]) { _, new in new }
    }

    private var heading: String {
        switch celebration {
        case .badge: "Yeni rozet!"
        case .level: "Seviye atladın!"
        }
    }

    private var title: String {
        switch celebration {
        case .badge(let badge): badge.title
        case .level(let number): "Seviye \(number)"
        }
    }

    private var message: String {
        switch celebration {
        case .badge(let badge):
            guard let item = badge.item else { return "Ayağına sağlık, bunu hak ettin." }
            return worn[item.slot] == badge
                ? "Yeni eşya: \(item.name). Karakterin taktı bile!"
                : "Yeni eşya: \(item.name). Rozetlerin ekranından takabilirsin."
        case .level(let number):
            return number == 5 || number == 10 ? "Karakterin yeni bir görünüme kavuştu." : "Karakterin seninle büyüyor."
        }
    }
}

/// Paper falling in a loop.
private struct Confetti: View {
    let tint: Color
    @State private var start = Date.now

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSince(start)
                let colors = [tint, .yellow, .pink, .cyan, .orange]
                for index in 0..<60 {
                    // Spread by the golden ratio, so pieces never line up.
                    let spread = (Double(index) * 0.618).truncatingRemainder(dividingBy: 1)
                    let speed = 0.16 + 0.14 * (Double(index) * 0.377).truncatingRemainder(dividingBy: 1)
                    let fall = time * speed - Double(index) / 60 * 0.9
                    guard fall > 0 else { continue }
                    var piece = context
                    piece.translateBy(
                        x: size.width * spread + 18 * sin(time * 2 + Double(index)),
                        y: (size.height + 40) * fall.truncatingRemainder(dividingBy: 1) - 20
                    )
                    piece.rotate(by: .degrees(time * 120 + Double(index) * 40))
                    piece.opacity = 0.8
                    piece.fill(Path(CGRect(x: -4, y: -6, width: 8, height: 12)), with: .color(colors[index % colors.count]))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
