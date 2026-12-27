import KosuCore
import SwiftUI

/// All badges. Earned ones with an item put it on the character or take it off.
struct BadgesView: View {
    let model: AppModel

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                AnimatedCharacterView(mood: .awake, stage: model.level.stage)
                    .frame(maxWidth: 220)
                Text(hint)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 14, alignment: .top)], spacing: 14) {
                    ForEach(Badge.allCases, id: \.self, content: card)
                }
            }
            .padding(20)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Rozetlerin")
        .sensoryFeedback(.selection, trigger: model.wardrobe)
    }

    private var tint: Color { CharacterPalette(stage: model.level.stage).accent }

    private var hint: String {
        model.earnedBadges.contains { $0.item != nil }
            ? "Kazandığın eşyaya dokun, karakterin taksın ya da çıkarsın."
            : "Bazı rozetler karakterine eşya kazandırır."
    }

    @ViewBuilder
    private func card(_ badge: Badge) -> some View {
        let isEarned = model.earnedBadges.contains(badge)
        if isEarned, let item = badge.item {
            let isWorn = model.wardrobe.worn[item.slot] == badge
            Button { model.toggleItem(of: badge) } label: {
                content(badge, isEarned: true) {
                    Label(item.name, systemImage: isWorn ? "checkmark.circle.fill" : "circle")
                        .font(.footnote.bold())
                        .foregroundStyle(isWorn ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
                }
                .overlay {
                    if isWorn { RoundedRectangle(cornerRadius: 20).strokeBorder(tint, lineWidth: 3) }
                }
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(badge.title), kazanıldı. Eşya: \(item.name)")
            .accessibilityValue(isWorn ? "Takılı" : "Takılı değil")
            .accessibilityAddTraits(.isButton)
        } else {
            content(badge, isEarned: isEarned) {
                if let item = badge.item {
                    Label(item.name, systemImage: "lock.fill")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                "\(badge.title), \(isEarned ? "kazanıldı" : "kilitli"). \(badge.requirement)"
                    + (badge.item.map { ". Eşya: \($0.name)" } ?? "")
            )
        }
    }

    private func content(_ badge: Badge, isEarned: Bool, @ViewBuilder item: () -> some View) -> some View {
        VStack(spacing: 8) {
            BadgeMedal(badge: badge, isEarned: isEarned)
                .frame(width: 84)
            Text(badge.title)
                .font(.headline)
                .foregroundStyle(isEarned ? .primary : .secondary)
            Text(badge.requirement)
                .font(.footnote)
                .foregroundStyle(.secondary)
            item()
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, minHeight: 172, alignment: .top)
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 20))
    }
}
