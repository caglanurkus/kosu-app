import KosuCore
import SwiftUI

/// The round picture of a badge. Grey until it is earned.
struct BadgeMedal: View {
    let badge: Badge
    var isEarned = true

    var body: some View {
        GeometryReader { space in
            let size = min(space.size.width, space.size.height)
            ZStack {
                // Totals have a jagged edge, everything else is round.
                if isTotal {
                    Image(systemName: "seal.fill").resizable().foregroundStyle(metal)
                } else {
                    Circle().fill(metal)
                }
                Circle()
                    .strokeBorder(.white.opacity(0.55), lineWidth: size * 0.03)
                    .padding(size * 0.12)
                mark(size)
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.25), radius: 1, y: 1)
            }
            .frame(width: size, height: size)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
        .opacity(isEarned ? 1 : 0.45)
        .accessibilityHidden(true)
    }

    private var isTotal: Bool {
        switch badge {
        case .total10k, .total50k, .total100k, .total250k, .total500k, .total1000k: true
        default: false
        }
    }

    private var metal: LinearGradient {
        let colors: [Color] = if !isEarned {
            [Color(white: 0.72), Color(white: 0.55)]
        } else {
            switch badge.tier {
            case .bronze: [Color(red: 0.90, green: 0.62, blue: 0.40), Color(red: 0.66, green: 0.38, blue: 0.20)]
            case .silver: [Color(red: 0.78, green: 0.83, blue: 0.90), Color(red: 0.48, green: 0.54, blue: 0.64)]
            case .gold: [Color(red: 1.00, green: 0.82, blue: 0.30), Color(red: 0.85, green: 0.56, blue: 0.08)]
            }
        }
        return LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    @ViewBuilder
    private func mark(_ size: Double) -> some View {
        switch badge {
        case .firstRun: symbol("figure.run", size)
        case .run1k: distance("1", size)
        case .run5k: distance("5", size)
        case .run10k, .total10k: distance("10", size)
        case .halfMarathon: distance("21,1", size)
        case .marathon: distance("42,2", size)
        case .total50k: distance("50", size)
        case .total100k: distance("100", size)
        case .total250k: distance("250", size)
        case .total500k: distance("500", size)
        case .total1000k: distance("1.000", size)
        case .streak7: symbol("flame.fill", size)
        case .streak30: symbol("crown.fill", size)
        case .earlyBird: symbol("sunrise.fill", size)
        case .steps20k: symbol("shoeprints.fill", size)
        }
    }

    private func symbol(_ name: String, _ size: Double) -> some View {
        Image(systemName: name).font(.system(size: size * 0.38, weight: .bold))
    }

    private func distance(_ number: String, _ size: Double) -> some View {
        VStack(spacing: -size * 0.03) {
            Text(number).font(.system(size: size * (number.count > 3 ? 0.22 : 0.32), weight: .black, design: .rounded))
            Text("km").font(.system(size: size * 0.14, weight: .bold, design: .rounded))
        }
    }
}
